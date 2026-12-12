/* Edit these values for each run. INITIAL points to itself; a REVALIDATION
   points to an existing completed INITIAL run. Never reuse a run_id. Execute
   scripts 02-05 in one session without changing the source tables midway. */
SET @run_id = 'initial-01';
SET @baseline_run_id = 'initial-01';
SET @run_kind = 'INITIAL';

/* Preflight first: prem_date must be present; master employee IDs and city
   reference codes must be unique. See 07 and the manual guide. */
INSERT INTO validation_runs (run_id, baseline_run_id, run_kind)
SELECT @run_id, @baseline_run_id, @run_kind
WHERE (@run_kind='INITIAL' AND @baseline_run_id=@run_id)
   OR (@run_kind='REVALIDATION' AND @baseline_run_id<>@run_id AND EXISTS
      (SELECT 1 FROM validation_runs WHERE run_id=@baseline_run_id
       AND run_kind='INITIAL' AND completed_at IS NOT NULL));
INSERT INTO run_employee_rows
  (run_id, source_row_id, prem_date, emp_id, name, city_code, thp, premium)
SELECT @run_id, source_row_id, prem_date, emp_id, name, city_code, thp, premium
FROM emp_data;

/* Each finding is linked to one physical source row. Exact duplicate groups
   produce one finding per involved row, avoiding row-count ambiguity. */
INSERT INTO employee_findings
 (run_id, finding_id, source_row_id, prem_date, rule_code, emp_id, city_code,
  value_in_hr_table, value_in_master_table, variance, severity)
WITH e AS (
 SELECT r.*,
   COUNT(*) OVER (PARTITION BY prem_date, emp_id, name, city_code, thp, premium) AS exact_count,
   COUNT(*) OVER (PARTITION BY prem_date, emp_id) AS id_count
 FROM run_employee_rows r WHERE run_id = @run_id
), findings AS (
 SELECT e.*, 'DUPLICATE_RECORD' AS rule_code, CONCAT(exact_count,' records') AS hr_value,
        '1 record' AS master_value, CAST(exact_count - 1 AS DECIMAL(20,2)) AS variance,
        'HIGH' AS severity FROM e WHERE exact_count > 1
 UNION ALL
 SELECT e.*, 'CONFLICTING_EMPLOYEE_RECORD', CONCAT(id_count,' rows for ID'),
        'consistent employee record', NULL, 'HIGH' FROM e
 WHERE NULLIF(TRIM(emp_id),'') IS NOT NULL AND id_count > exact_count
 UNION ALL
 SELECT e.*, 'MISSING_EMPLOYEE_ID', 'Employee ID missing', 'Employee ID required',
        NULL, 'HIGH' FROM e WHERE NULLIF(TRIM(emp_id),'') IS NULL
 UNION ALL
 SELECT e.*, 'EMPLOYEE_ID_NOT_IN_MASTER', e.emp_id, 'ID in master', NULL, 'HIGH'
 FROM e WHERE NULLIF(TRIM(e.emp_id),'') IS NOT NULL
 AND NOT EXISTS (SELECT 1 FROM master_emp m WHERE m.employee_id = e.emp_id)
 UNION ALL
 SELECT e.*, 'THP_MISMATCH', CAST(e.thp AS CHAR), CAST(m.thp AS CHAR),
        CAST(e.thp-m.thp AS DECIMAL(20,2)), 'MEDIUM'
 FROM e JOIN master_emp m ON m.employee_id=e.emp_id WHERE e.thp <> m.thp
 UNION ALL
 SELECT e.*, 'EMPLOYEE_ID_AND_NAME_MISMATCH', e.name, m.name, NULL, 'LOW'
 FROM e JOIN master_emp m ON m.employee_id=e.emp_id WHERE e.name <> m.name
 UNION ALL
 SELECT e.*, 'EMPLOYEE_ID_AND_BRANCH_MISMATCH', CONCAT('branch_id: ',c.branch_code),
        CONCAT('branch_id: ',m.branch_id), NULL, 'MEDIUM'
 FROM e JOIN master_emp m ON m.employee_id=e.emp_id
 JOIN city_branch c ON c.city_code=e.city_code WHERE c.branch_code <> m.branch_id
 UNION ALL
 SELECT e.*, 'PREMIUM_DATE_BEFORE_START_DATE', CAST(e.prem_date AS CHAR),
        CAST(m.start_date AS CHAR), NULL, 'HIGH'
 FROM e JOIN master_emp m ON m.employee_id=e.emp_id WHERE e.prem_date < m.start_date
 UNION ALL
 SELECT e.*, CASE WHEN e.premium < 640000 THEN 'UNUSUAL_LOW_PREMIUM'
                  ELSE 'UNUSUAL_HIGH_PREMIUM' END,
        CAST(e.premium AS CHAR), CAST(ROUND(e.thp*0.08,2) AS CHAR),
        CAST(e.premium-ROUND(e.thp*0.08,2) AS DECIMAL(20,2)), 'HIGH'
 FROM e WHERE e.premium < 640000 OR e.premium > 960000
)
SELECT @run_id, CONCAT('EMP-',source_row_id,'-',rule_code), source_row_id,
       prem_date, rule_code, emp_id, city_code, hr_value, master_value, variance, severity
FROM findings;
UPDATE validation_runs SET employee_done=TRUE WHERE run_id=@run_id;
