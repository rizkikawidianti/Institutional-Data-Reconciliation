/*
    Compares HR employee totals with Finance totals.

    Grain:
    one row per prem_date + city_code.

    Employee-level problems should normally be reviewed first.
    The city reconciliation can then be rerun against the corrected
    employee data.
*/

TRUNCATE TABLE city_reconciliation_findings;

INSERT INTO city_reconciliation_findings (
    finding_id,
    prem_date,
    city_code,
    hr_total_emp,
    fin_total_emp,
    total_emp_diff,
    hr_total_thp,
    fin_total_thp,
    total_thp_diff,
    hr_total_prem,
    fin_total_prem,
    total_prem_diff,
    severity,
    detected_at
)
WITH city_recon AS (
    SELECT
        ed.prem_date,
        ed.city_code,
        COUNT(ed.emp_id)
            AS hr_total_emp,
        SUM(ed.thp)
            AS hr_total_thp,
        ROUND(
            SUM(ed.premium),
            2
        ) AS hr_total_prem
    FROM emp_data ed
    GROUP BY
        ed.prem_date,
        ed.city_code
),
total_differences AS (
    SELECT
        cr.prem_date,
        cr.city_code,
        cr.hr_total_emp,fd.total_emp AS fin_total_emp,
        cr.hr_total_emp - fd.total_emp AS total_emp_diff,
        cr.hr_total_thp, fd.total_thp AS fin_total_thp,
        cr.hr_total_thp - fd.total_thp AS total_thp_diff,
        cr.hr_total_prem,fd.total_premium AS fin_total_prem,
        ROUND(
            cr.hr_total_prem - fd.total_premium,
            2
        ) AS total_prem_diff
    FROM city_recon cr
    JOIN finance_data fd
        ON fd.prem_date = cr.prem_date
       AND fd.city_code = cr.city_code
    WHERE cr.hr_total_emp <> fd.total_emp
       OR cr.hr_total_thp <> fd.total_thp
       OR cr.hr_total_prem <> fd.total_premium
)
SELECT
    CONCAT(
        'CITY-',
        DATE_FORMAT(td.prem_date, '%Y%m'),
        '-',
        td.city_code
    ) AS finding_id,
    td.prem_date,
    td.city_code,
    td.hr_total_emp,
    td.fin_total_emp,
    td.total_emp_diff,
    td.hr_total_thp,
    td.fin_total_thp,
    td.total_thp_diff,
    td.hr_total_prem,
    td.fin_total_prem,
    td.total_prem_diff,
    CASE
        WHEN ABS(td.total_emp_diff) > 5
          OR ABS(td.total_prem_diff) > 4800000
          OR ABS(td.total_thp_diff) > 60000000
            THEN 'CRITICAL'
        WHEN ABS(td.total_emp_diff) BETWEEN 4 AND 5
          OR ABS(td.total_prem_diff) > 2880000
          OR ABS(td.total_thp_diff) > 36000000
            THEN 'HIGH'
        WHEN ABS(td.total_emp_diff) BETWEEN 2 AND 3
          OR ABS(td.total_prem_diff) > 960000
          OR ABS(td.total_thp_diff) > 12000000
            THEN 'MEDIUM'
        ELSE 'LOW'
    END AS severity,
    CURRENT_TIMESTAMP(6) AS detected_at
FROM total_differences td;