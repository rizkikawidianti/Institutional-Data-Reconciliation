/* Optional transaction-only test fixture. Run AFTER a completed initial run,
   in the same session, on a disposable database. These artificial rows are
   rolled back; they are not source corrections or resolution evidence.
   This tests coverage of missing IDs/amounts/keys, Finance-only keys and
   conflicting employee rows. Stop on error and explicitly ROLLBACK. */
START TRANSACTION;
INSERT INTO emp_data (prem_date,emp_id,name,city_code,thp,premium)
VALUES ('2026-08-01',NULL,'TEST ONLY','TEST_MISSING',NULL,NULL);
INSERT INTO emp_data (prem_date,emp_id,name,city_code,thp,premium)
SELECT prem_date,emp_id,CONCAT(name,' TEST ONLY'),city_code,thp,premium
FROM emp_data WHERE source_row_id=1;
INSERT INTO finance_data (prem_date,city_code,city_name,total_emp,total_thp,total_premium)
VALUES ('2026-08-01','TEST_MISSING','TEST ONLY',1,NULL,10),
       ('2026-08-01','TEST_FIN_ONLY','TEST ONLY',1,10,1),
       ('2026-08-01',NULL,'TEST ONLY',1,10,1);
/* Run a working copy of 02 with @run_id='fixture-probe',
   @baseline_run_id='fixture-probe', @run_kind='INITIAL', then run 03-05.
   Do not commit. */

/* After 02-05, run these assertions: each must return 1. */
SELECT EXISTS (SELECT 1 FROM employee_findings WHERE run_id='fixture-probe'
 AND rule_code='MISSING_EMPLOYEE_ID' AND emp_id IS NULL) AS missing_id_detected;
SELECT EXISTS (SELECT 1 FROM employee_findings WHERE run_id='fixture-probe'
 AND rule_code='CONFLICTING_EMPLOYEE_RECORD') AS conflicting_id_detected;
SELECT EXISTS (SELECT 1 FROM city_reconciliation_findings WHERE run_id='fixture-probe'
 AND city_code='TEST_MISSING' AND comparison_result='MISSING_VALUES' AND missing_values=1) AS missing_values_detected;
SELECT EXISTS (SELECT 1 FROM city_reconciliation_findings WHERE run_id='fixture-probe'
 AND city_code='TEST_FIN_ONLY' AND comparison_result='FINANCE_ONLY') AS finance_only_detected;
SELECT EXISTS (SELECT 1 FROM city_reconciliation_findings WHERE run_id='fixture-probe'
 AND city_code IS NULL AND comparison_result='MISSING_KEY') AS missing_key_detected;
SELECT EXISTS (SELECT 1 FROM employee_findings WHERE run_id='fixture-probe'
 GROUP BY source_row_id HAVING COUNT(*)>1) AS overlapping_rules_detected;
SELECT s.initial_affected_rows=(SELECT COUNT(DISTINCT f.source_row_id)
 FROM employee_findings f WHERE f.run_id=s.run_id AND f.prem_date=s.prem_date)
 AS affected_rows_deduplicated
FROM vw_monthly_reconciliation_summary s WHERE s.run_id='fixture-probe'
 AND s.prem_date='2026-08-01';
SELECT final_record_unresolved_pct IS NULL AND final_employee_unresolved_pct IS NULL
 AND synthetic_target_met IS NULL AS incomplete_evidence_blocks_final
FROM vw_monthly_reconciliation_summary WHERE run_id='fixture-probe' AND prem_date='2026-08-01';
ROLLBACK;
