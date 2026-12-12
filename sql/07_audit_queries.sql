/* Run PREFLIGHT before 02. All result sets should be empty, except the
   informational source counts. Do not proceed on failing preflight rows. */
SELECT 'HR period missing' AS issue, COUNT(*) AS rows_affected FROM emp_data
WHERE prem_date IS NULL HAVING COUNT(*)>0
UNION ALL SELECT 'Master employee ID duplicated', COUNT(*) FROM
 (SELECT employee_id FROM master_emp WHERE NULLIF(TRIM(employee_id),'') IS NOT NULL
  GROUP BY employee_id HAVING COUNT(*)>1) x HAVING COUNT(*)>0
UNION ALL SELECT 'City reference code duplicated', COUNT(*) FROM
 (SELECT city_code FROM city_branch WHERE NULLIF(TRIM(city_code),'') IS NOT NULL
  GROUP BY city_code HAVING COUNT(*)>1) y HAVING COUNT(*)>0;
SELECT COUNT(*) AS source_rows, COUNT(DISTINCT source_row_id) AS unique_row_ids,
       SUM(NULLIF(TRIM(emp_id),'') IS NULL) AS missing_employee_ids FROM emp_data;

/* POST-RUN: run after 02-06 in the same session. Export every result set. */
SELECT * FROM validation_runs ORDER BY created_at;
SELECT * FROM vw_monthly_reconciliation_summary ORDER BY run_id,prem_date;
SELECT * FROM vw_validation_run_findings ORDER BY run_id,prem_date;
SELECT run_id,rule_code,COUNT(*) AS findings,COUNT(DISTINCT source_row_id) AS affected_rows
FROM employee_findings GROUP BY run_id,rule_code ORDER BY run_id,rule_code;
SELECT run_id,prem_date,emp_id,name,city_code,thp,premium,COUNT(*) AS group_size,
       COUNT(*)-1 AS excess_rows FROM run_employee_rows
GROUP BY run_id,prem_date,emp_id,name,city_code,thp,premium HAVING COUNT(*)>1;
SELECT run_id,prem_date,emp_id,COUNT(*) AS rows_with_id,
       COUNT(DISTINCT CAST(JSON_ARRAY(name,city_code,thp,premium) AS CHAR)) AS distinct_record_values
FROM run_employee_rows WHERE NULLIF(TRIM(emp_id),'') IS NOT NULL
GROUP BY run_id,prem_date,emp_id HAVING COUNT(DISTINCT CAST(JSON_ARRAY(name,city_code,thp,premium) AS CHAR))>1;
SELECT run_id,source_row_id,COUNT(*) AS findings_on_row FROM employee_findings
GROUP BY run_id,source_row_id HAVING COUNT(*)>1;
SELECT run_id,prem_date,COUNT(*) AS missing_id_rows FROM run_employee_rows
WHERE NULLIF(TRIM(emp_id),'') IS NULL GROUP BY run_id,prem_date;

/* These counts must equal the corresponding summary denominators. */
SELECT s.run_id,s.prem_date,s.records_validated,COUNT(r.source_row_id) AS checked_rows,
       s.identifiable_employees,COUNT(DISTINCT NULLIF(TRIM(r.emp_id),'')) AS checked_employees
FROM vw_monthly_reconciliation_summary s JOIN run_employee_rows r
 ON r.run_id=s.run_id AND r.prem_date=s.prem_date
GROUP BY s.run_id,s.prem_date,s.records_validated,s.identifiable_employees;

/* All registry/history/link inconsistency queries should return zero rows. */
SELECT f.run_id,f.finding_id FROM employee_findings f LEFT JOIN run_employee_rows r
 ON r.run_id=f.run_id AND r.source_row_id=f.source_row_id AND r.prem_date=f.prem_date
WHERE r.source_row_id IS NULL;
SELECT f.run_id,f.finding_id FROM employee_findings f LEFT JOIN finding_registry g
 ON g.run_id=f.run_id AND g.finding_id=f.finding_id WHERE g.finding_id IS NULL;
SELECT f.run_id,f.finding_id FROM city_reconciliation_findings f LEFT JOIN finding_registry g
 ON g.run_id=f.run_id AND g.finding_id=f.finding_id WHERE g.finding_id IS NULL
UNION ALL
SELECT f.run_id,f.finding_id FROM city_mapping_findings f LEFT JOIN finding_registry g
 ON g.run_id=f.run_id AND g.finding_id=f.finding_id WHERE g.finding_id IS NULL;
SELECT g.run_id,g.finding_id FROM finding_registry g
LEFT JOIN employee_findings e ON g.finding_type='EMPLOYEE' AND g.run_id=e.run_id AND g.finding_id=e.finding_id
LEFT JOIN city_reconciliation_findings c ON g.finding_type='CITY' AND g.run_id=c.run_id AND g.finding_id=c.finding_id
LEFT JOIN city_mapping_findings m ON g.finding_type='MAPPING' AND g.run_id=m.run_id AND g.finding_id=m.finding_id
WHERE e.finding_id IS NULL AND c.finding_id IS NULL AND m.finding_id IS NULL;
SELECT g.run_id,g.finding_id FROM finding_registry g LEFT JOIN finding_resolution_log l
 ON l.run_id=g.run_id AND l.finding_id=g.finding_id WHERE l.finding_id IS NULL;
SELECT l.run_id,l.finding_id FROM finding_resolution_log l LEFT JOIN finding_registry g
 ON g.run_id=l.run_id AND g.finding_id=l.finding_id WHERE g.finding_id IS NULL;

SELECT * FROM city_reconciliation_findings ORDER BY run_id,prem_date,city_code;
SELECT run_id,comparison_result,COUNT(*) AS city_keys FROM city_reconciliation_findings
GROUP BY run_id,comparison_result ORDER BY run_id,comparison_result;
SELECT run_id,prem_date,city_code,finance_rows,missing_key,missing_values
FROM city_reconciliation_findings WHERE finance_rows>1 OR missing_key OR missing_values;
/* Must return zero: ambiguous or incomplete keys have no numerical difference. */
SELECT run_id,prem_date,city_code FROM city_reconciliation_findings
WHERE (finance_rows>1 OR missing_key OR missing_values)
 AND (total_emp_diff IS NOT NULL OR total_thp_diff IS NOT NULL OR total_prem_diff IS NOT NULL);
SELECT * FROM city_mapping_findings ORDER BY run_id,prem_date,fin_city_code;
SELECT * FROM vw_latest_finding_resolution ORDER BY run_id,finding_id;
SELECT * FROM employee_findings ORDER BY run_id,prem_date,source_row_id,rule_code;
SELECT * FROM finding_registry ORDER BY run_id,finding_id;
SELECT * FROM finding_resolution_log ORDER BY run_id,finding_id,logged_at;

/* Preservation and source-row continuity after an optional revalidation.
   Added/deleted IDs require review; unchanged IDs with changed values may be
   legitimate corrections. This does not prove provenance after reordering. */
SELECT v.run_id,v.baseline_run_id,v.run_kind,v.completed_at,
 (SELECT COUNT(*) FROM run_employee_rows r WHERE r.run_id=v.run_id) AS snapshotted_rows,
 (SELECT COUNT(*) FROM employee_findings f WHERE f.run_id=v.run_id) AS findings,
 (SELECT COUNT(*) FROM finding_resolution_log l WHERE l.run_id=v.run_id) AS history_rows
FROM validation_runs v ORDER BY v.created_at;
SELECT v.run_id,r.source_row_id,'NOT_IN_BASELINE' AS issue
FROM validation_runs v JOIN run_employee_rows r ON r.run_id=v.run_id
LEFT JOIN run_employee_rows b ON b.run_id=v.baseline_run_id AND b.source_row_id=r.source_row_id
WHERE v.run_kind='REVALIDATION' AND b.source_row_id IS NULL
UNION ALL
SELECT v.run_id,b.source_row_id,'NOT_IN_REVALIDATION'
FROM validation_runs v JOIN run_employee_rows b ON b.run_id=v.baseline_run_id
LEFT JOIN run_employee_rows r ON r.run_id=v.run_id AND r.source_row_id=b.source_row_id
WHERE v.run_kind='REVALIDATION' AND r.source_row_id IS NULL;
