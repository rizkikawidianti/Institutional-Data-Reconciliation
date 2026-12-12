/* Full set of HR and Finance keys. Ambiguous Finance totals are never summed.
   NULL/blank keys are grouped for visibility but never treated as matched. */
INSERT INTO city_reconciliation_findings
 (run_id, finding_id, prem_date, city_code, comparison_result, finance_rows,
  missing_key, missing_values, hr_total_emp, fin_total_emp, total_emp_diff,
  hr_total_thp, fin_total_thp, total_thp_diff, hr_total_prem, fin_total_prem,
  total_prem_diff, severity)
WITH hr AS (
 SELECT prem_date, NULLIF(TRIM(city_code),'') AS city_code,
   COUNT(*) AS hr_rows, COUNT(NULLIF(TRIM(emp_id),'')) AS hr_total_emp,
   SUM(thp) AS hr_total_thp, SUM(premium) AS hr_total_prem,
   SUM(thp IS NULL OR premium IS NULL OR NULLIF(TRIM(emp_id),'') IS NULL) AS missing_rows
 FROM run_employee_rows WHERE run_id=@run_id
 GROUP BY prem_date, NULLIF(TRIM(city_code),'')
), fin AS (
 SELECT prem_date, NULLIF(TRIM(city_code),'') AS city_code, COUNT(*) AS finance_rows,
   CASE WHEN COUNT(*)=1 THEN MAX(total_emp) END AS fin_total_emp,
   CASE WHEN COUNT(*)=1 THEN MAX(total_thp) END AS fin_total_thp,
   CASE WHEN COUNT(*)=1 THEN MAX(total_premium) END AS fin_total_prem,
   SUM(total_emp IS NULL OR total_thp IS NULL OR total_premium IS NULL) AS missing_rows
 FROM finance_data GROUP BY prem_date, NULLIF(TRIM(city_code),'')
), keys_all AS (
 SELECT prem_date, city_code FROM hr UNION SELECT prem_date, city_code FROM fin
), joined AS (
 SELECT k.prem_date, k.city_code, h.hr_rows, COALESCE(f.finance_rows,0) AS finance_rows,
   h.hr_total_emp, f.fin_total_emp, h.hr_total_thp, f.fin_total_thp,
   h.hr_total_prem, f.fin_total_prem,
   (k.prem_date IS NULL OR k.city_code IS NULL) AS missing_key,
   (COALESCE(h.missing_rows,0)>0 OR COALESCE(f.missing_rows,0)>0) AS missing_values
 FROM keys_all k LEFT JOIN hr h ON k.prem_date <=> h.prem_date AND k.city_code <=> h.city_code
 LEFT JOIN fin f ON k.prem_date <=> f.prem_date AND k.city_code <=> f.city_code
), classified AS (
 SELECT j.*, CASE
   WHEN missing_key THEN 'MISSING_KEY'
   WHEN finance_rows > 1 THEN 'DUPLICATE_FINANCE_KEY'
   WHEN hr_rows IS NULL THEN 'FINANCE_ONLY'
   WHEN finance_rows = 0 THEN 'HR_ONLY'
   WHEN missing_values THEN 'MISSING_VALUES'
   WHEN hr_total_emp <> fin_total_emp OR hr_total_thp <> fin_total_thp
     OR hr_total_prem <> fin_total_prem THEN 'NUMERICAL_DIFFERENCE'
   ELSE 'MATCHED' END AS result
 FROM joined j
)
SELECT @run_id, CONCAT('CITY-',UPPER(LEFT(SHA2(CAST(JSON_ARRAY(prem_date,city_code) AS CHAR),256),48))),
 prem_date, city_code, result, finance_rows, missing_key, missing_values,
 hr_total_emp, fin_total_emp,
 CASE WHEN result='NUMERICAL_DIFFERENCE' THEN hr_total_emp-fin_total_emp END,
 hr_total_thp, fin_total_thp,
 CASE WHEN result='NUMERICAL_DIFFERENCE' THEN hr_total_thp-fin_total_thp END,
 hr_total_prem, fin_total_prem,
 CASE WHEN result='NUMERICAL_DIFFERENCE' THEN hr_total_prem-fin_total_prem END,
 CASE WHEN result <> 'NUMERICAL_DIFFERENCE' THEN 'REVIEW'
      WHEN ABS(hr_total_emp-fin_total_emp)>5 OR ABS(hr_total_prem-fin_total_prem)>4800000
        OR ABS(hr_total_thp-fin_total_thp)>60000000 THEN 'CRITICAL'
      WHEN ABS(hr_total_emp-fin_total_emp) BETWEEN 4 AND 5 OR ABS(hr_total_prem-fin_total_prem)>2880000
        OR ABS(hr_total_thp-fin_total_thp)>36000000 THEN 'HIGH'
      WHEN ABS(hr_total_emp-fin_total_emp) BETWEEN 2 AND 3 OR ABS(hr_total_prem-fin_total_prem)>960000
        OR ABS(hr_total_thp-fin_total_thp)>12000000 THEN 'MEDIUM' ELSE 'LOW' END
FROM classified WHERE result <> 'MATCHED';
UPDATE validation_runs SET city_done=TRUE WHERE run_id=@run_id;
