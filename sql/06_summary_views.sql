CREATE OR REPLACE VIEW vw_latest_finding_resolution AS
SELECT run_id, finding_id, resolution_status, confirmed_source, action_taken,
       resolution_notes, logged_at
FROM (SELECT l.*, ROW_NUMBER() OVER
      (PARTITION BY run_id, finding_id ORDER BY logged_at DESC) AS rn
      FROM finding_resolution_log l) ranked WHERE rn=1;

/* Baseline rates use the same immutable initial population. Provisional
   unresolved includes pending or missing statuses. Definitive rates and
   target flag are NULL until all employee findings have terminal evidence. */
CREATE OR REPLACE VIEW vw_monthly_reconciliation_summary AS
WITH per_row AS (
 SELECT r.run_id, r.prem_date, r.source_row_id, NULLIF(TRIM(r.emp_id),'') AS emp_id,
   MAX(CASE WHEN f.finding_id IS NOT NULL THEN 1 ELSE 0 END) AS affected,
   MAX(CASE WHEN f.finding_id IS NOT NULL AND
      (l.finding_id IS NULL OR l.resolution_status IN ('UNRESOLVED','PENDING_CONFIRMATION'))
      THEN 1 ELSE 0 END) AS unresolved,
   MAX(CASE WHEN f.finding_id IS NOT NULL AND
      (l.finding_id IS NULL OR l.resolution_status='PENDING_CONFIRMATION'
       OR NULLIF(TRIM(l.action_taken),'') IS NULL
       OR NULLIF(TRIM(l.resolution_notes),'') IS NULL
       OR (l.resolution_status IN ('RESOLVED','NO_CHANGE_REQUIRED')
           AND NULLIF(TRIM(l.confirmed_source),'') IS NULL)) THEN 1 ELSE 0 END) AS incomplete,
   MAX(CASE WHEN f.rule_code='DUPLICATE_RECORD' THEN 1 ELSE 0 END) AS duplicate_row
 FROM run_employee_rows r
 JOIN validation_runs v ON v.run_id=r.run_id AND v.run_kind='INITIAL'
 LEFT JOIN employee_findings f ON f.run_id=r.run_id AND f.source_row_id=r.source_row_id
 LEFT JOIN vw_latest_finding_resolution l ON l.run_id=f.run_id AND l.finding_id=f.finding_id
 GROUP BY r.run_id,r.prem_date,r.source_row_id,NULLIF(TRIM(r.emp_id),'')
), pop AS (
 SELECT run_id,prem_date, COUNT(*) AS records_validated,
   COUNT(DISTINCT emp_id) AS identifiable_employees,
   SUM(emp_id IS NULL) AS missing_employee_id_rows,
   SUM(affected) AS initial_affected_rows,
   COUNT(DISTINCT CASE WHEN affected=1 THEN emp_id END) AS initial_affected_employees,
   SUM(unresolved) AS provisional_unresolved_rows,
   COUNT(DISTINCT CASE WHEN unresolved=1 THEN emp_id END) AS provisional_unresolved_employees,
   SUM(incomplete) AS rows_with_incomplete_evidence,
   SUM(duplicate_row) AS rows_in_exact_duplicate_groups,
   COUNT(DISTINCT CASE WHEN duplicate_row=1 THEN emp_id END) AS employees_in_exact_duplicate_groups
 FROM per_row GROUP BY run_id,prem_date
), dup_groups AS (
 SELECT run_id,prem_date,COUNT(*) AS group_size FROM run_employee_rows
 GROUP BY run_id,prem_date,emp_id,name,city_code,thp,premium HAVING COUNT(*)>1
), dup AS (
 SELECT run_id,prem_date,COUNT(*) AS exact_duplicate_groups,
        SUM(group_size-1) AS excess_duplicate_rows
 FROM dup_groups GROUP BY run_id,prem_date
)
SELECT p.*, COALESCE(d.exact_duplicate_groups,0) AS exact_duplicate_groups,
 COALESCE(d.excess_duplicate_rows,0) AS excess_duplicate_rows,
 CASE WHEN v.completed_at IS NOT NULL THEN ROUND(100.0*p.initial_affected_rows/NULLIF(p.records_validated,0),4) END AS initial_record_affected_pct,
 CASE WHEN v.completed_at IS NOT NULL THEN ROUND(100.0*p.initial_affected_employees/NULLIF(p.identifiable_employees,0),4) END AS initial_employee_affected_pct,
 CASE WHEN v.completed_at IS NOT NULL THEN ROUND(100.0*p.provisional_unresolved_rows/NULLIF(p.records_validated,0),4) END AS provisional_record_unresolved_pct,
 CASE WHEN v.completed_at IS NOT NULL THEN ROUND(100.0*p.provisional_unresolved_employees/NULLIF(p.identifiable_employees,0),4) END AS provisional_employee_unresolved_pct,
 CASE WHEN v.completed_at IS NOT NULL AND p.rows_with_incomplete_evidence=0
      THEN ROUND(100.0*p.provisional_unresolved_rows/NULLIF(p.records_validated,0),4) END AS final_record_unresolved_pct,
 CASE WHEN v.completed_at IS NOT NULL AND p.rows_with_incomplete_evidence=0
      THEN ROUND(100.0*p.provisional_unresolved_employees/NULLIF(p.identifiable_employees,0),4) END AS final_employee_unresolved_pct,
 0.0100 AS synthetic_record_target_pct,
 CASE WHEN v.completed_at IS NULL OR p.rows_with_incomplete_evidence>0 OR p.records_validated=0 THEN NULL
      WHEN 100.0*p.provisional_unresolved_rows/p.records_validated < 0.01 THEN 'YES' ELSE 'NO' END AS synthetic_target_met
FROM pop p JOIN validation_runs v ON v.run_id=p.run_id
LEFT JOIN dup d ON d.run_id=p.run_id AND d.prem_date=p.prem_date;

/* Revalidation is a separate snapshot, not a replacement for baseline history. */
CREATE OR REPLACE VIEW vw_validation_run_findings AS
SELECT v.run_id, v.baseline_run_id, v.run_kind, v.completed_at,
       r.prem_date, COUNT(*) AS employee_findings,
       COUNT(DISTINCT r.source_row_id) AS affected_source_rows,
       COUNT(DISTINCT NULLIF(TRIM(r.emp_id),'')) AS affected_identifiable_employees
FROM validation_runs v JOIN employee_findings r ON r.run_id=v.run_id
GROUP BY v.run_id,v.baseline_run_id,v.run_kind,v.completed_at,r.prem_date;
