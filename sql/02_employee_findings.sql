/*
    Generates employee-level findings.

    Run this on the initial synthetic snapshot before inserting
    resolution-history rows.

    The finding ID is deterministic based on the reporting period,
    rule, employee, city, and compared values.
*/

TRUNCATE TABLE employee_findings;

INSERT INTO employee_findings (
    prem_date,
    finding_id,
    rule_code,
    emp_id,
    city_code,
    value_in_hr_table,
    value_in_master_table,
    variance,
    severity,
    detected_at
)
WITH emp_findings AS (
    /* 1. Duplicate employee records */
    SELECT
        'DUPLICATE_RECORD' AS rule_code,
        prem_date,
        emp_id,
        city_code,
        CONCAT(COUNT(*), ' records')
            AS value_in_hr_table,
        '1 record'
            AS value_in_master_table,
        CAST(COUNT(*) - 1 AS DECIMAL(20, 2))
            AS variance,
        'HIGH' AS severity
    FROM emp_data
    GROUP BY
        prem_date,
        emp_id,
        name,
        city_code,
        thp,
        premium
    HAVING COUNT(*) > 1
    UNION ALL
    /* 2. Employee ID does not exist in internal master */
    SELECT
        'MISSING_EMPLOYEE_ID' AS rule_code,
        ed.prem_date,
        ed.emp_id,
        ed.city_code,
        'Not Found in Master Table' AS value_in_hr_table,
        'In Master Table' AS value_in_master_table,
        NULL AS variance,
        'HIGH' AS severity
    FROM emp_data ed
    WHERE NOT EXISTS (
        SELECT 1
        FROM master_emp me
        WHERE me.employee_id = ed.emp_id
    )
   UNION ALL
   /* 3. THP mismatch */
    SELECT
        'THP_MISMATCH' AS rule_code,
        ed.prem_date,
        ed.emp_id,
        ed.city_code,
        CAST(ed.thp AS CHAR)
            AS value_in_hr_table,
        CAST(me.thp AS CHAR)
            AS value_in_master_table,
        CAST(
            ed.thp - me.thp
            AS DECIMAL(20, 2)
        ) AS variance,
        'MEDIUM' AS severity
    FROM emp_data ed
    JOIN master_emp me
        ON me.employee_id = ed.emp_id
    WHERE ed.thp <> me.thp
   UNION ALL
    /* 4. Employee ID and name mismatch */
    SELECT
        'EMPLOYEE_ID_AND_NAME_MISMATCH' AS rule_code,
        ed.prem_date,
        ed.emp_id,
        ed.city_code,
        ed.name AS value_in_hr_table,
        me.name AS value_in_master_table,
        NULL AS variance,
        'LOW' AS severity
    FROM emp_data ed
    JOIN master_emp me
        ON me.employee_id = ed.emp_id
    WHERE ed.name <> me.name
    UNION ALL
    /* 5. Employee and branch mismatch through city code */
    SELECT
        'EMPLOYEE_ID_AND_BRANCH_MISMATCH' AS rule_code,
        ed.prem_date,
        ed.emp_id,
        ed.city_code,
        CONCAT(
            'branch_id: ',
            CAST(cb.branch_code AS CHAR)
        ) AS value_in_hr_table,
        CONCAT(
            'branch_id: ',
            CAST(me.branch_id AS CHAR)
        ) AS value_in_master_table,
        NULL AS variance,
        'MEDIUM' AS severity
    FROM emp_data ed
    JOIN city_branch cb
        ON cb.city_code = ed.city_code
    JOIN master_emp me
        ON me.employee_id = ed.emp_id
    WHERE cb.branch_code <> me.branch_id
    UNION ALL
    /* 6. Premium date before employee start date */
    SELECT
        'PREMIUM_DATE_BEFORE_START_DATE' AS rule_code,
        ed.prem_date,
        ed.emp_id,
        ed.city_code,
        CONCAT(
            'premium_date: ',
            CAST(ed.prem_date AS CHAR)
        ) AS value_in_hr_table,
        CONCAT(
            'start_date: ',
            CAST(me.start_date AS CHAR)
        ) AS value_in_master_table,
        NULL AS variance,
        'HIGH' AS severity
    FROM emp_data ed
    JOIN master_emp me
        ON me.employee_id = ed.emp_id
    WHERE ed.prem_date < me.start_date
    UNION ALL
    /* 7. Unusual premium amount */
    SELECT
        CASE
            WHEN ed.premium < 640000
                THEN 'UNUSUAL_LOW_PREMIUM'
            WHEN ed.premium > 960000
                THEN 'UNUSUAL_HIGH_PREMIUM'
        END AS rule_code,
        ed.prem_date,
        ed.emp_id,
        ed.city_code,
        CAST(ed.premium AS CHAR)
            AS value_in_hr_table,
        CAST(
            ROUND(ed.thp * 0.08, 2)
            AS CHAR
        ) AS value_in_master_table,
        CAST(
            ed.premium - ROUND(ed.thp * 0.08, 2)
            AS DECIMAL(20, 2)
        ) AS variance,
        'HIGH' AS severity
    FROM emp_data ed
    WHERE ed.premium < 640000
       OR ed.premium > 960000
)
SELECT
    ef.prem_date,
    CONCAT(
        'EMP-',
        DATE_FORMAT(ef.prem_date, '%Y%m'),
        '-',
        UPPER(
            LEFT(
                MD5(
                    CONCAT_WS(
                        '|',
                        ef.rule_code,
                        COALESCE(ef.emp_id, ''),
                        COALESCE(ef.city_code, ''),
                        COALESCE(ef.value_in_hr_table, ''),
                        COALESCE(ef.value_in_master_table, '')
                    )
                ),
                12
            )
        )
    ) AS finding_id,
    ef.rule_code,
    ef.emp_id,
    ef.city_code,
    ef.value_in_hr_table,
    ef.value_in_master_table,
    ef.variance,
    ef.severity,
    CURRENT_TIMESTAMP(6) AS detected_at
FROM emp_findings ef;