/* Descriptive comparison only; no automatic remapping. */
INSERT INTO city_mapping_findings
 (run_id, finding_id, prem_date, fin_city_code, master_city_code,
  fin_city_name, master_city_name, comparison_result)
WITH comparison AS (
 SELECT DISTINCT f.prem_date, NULLIF(TRIM(f.city_code),'') AS fin_code,
        c.city_code AS master_code, NULLIF(TRIM(f.city_name),'') AS fin_name,
        NULLIF(TRIM(c.city_name),'') AS master_name
 FROM finance_data f LEFT JOIN city_branch c ON c.city_code=f.city_code
), classified AS (
 SELECT *, CASE WHEN fin_code IS NULL THEN 'FINANCE_CITY_CODE_MISSING'
   WHEN master_code IS NULL THEN 'CITY_CODE_NOT_FOUND_IN_MASTER'
   WHEN fin_name IS NULL THEN 'FINANCE_CITY_NAME_MISSING'
   WHEN master_name IS NULL THEN 'MASTER_CITY_NAME_MISSING'
   WHEN UPPER(fin_name) <> UPPER(master_name) THEN 'CITY_NAME_DIFFERENCE'
   ELSE 'MATCHED' END AS result FROM comparison
)
SELECT @run_id, CONCAT('MAP-',UPPER(LEFT(SHA2(CAST(JSON_ARRAY(prem_date,fin_code,
 master_code,fin_name,master_name) AS CHAR),256),48))), prem_date, fin_code,
 master_code, fin_name, master_name, result
FROM classified WHERE result <> 'MATCHED';
UPDATE validation_runs SET mapping_done=TRUE WHERE run_id=@run_id;
