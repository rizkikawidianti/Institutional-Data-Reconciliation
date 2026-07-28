/*
    Latest status for every finding.

    Full history remains available in finding_resolution_log.
*/
CREATE OR REPLACE VIEW vw_latest_finding_resolution AS
WITH ranked_resolution AS (
    SELECT
        frl.*,
        ROW_NUMBER() OVER (
            PARTITION BY
                frl.prem_date,
                frl.finding_id
            ORDER BY
                frl.logged_at DESC
        ) AS rn
    FROM finding_resolution_log frl
)
SELECT
    prem_date,
    finding_id,
    resolution_status,
    confirmed_source,
    action_taken,
    resolution_notes,
    logged_at
FROM ranked_resolution
WHERE rn = 1;


/*
    Monthly reconciliation summary.

    PENDING_CONFIRMATION is treated conservatively as an
    unresolved employee record when calculating the error rate.
*/
CREATE OR REPLACE VIEW vw_monthly_reconciliation_summary AS
WITH all_findings AS (
    SELECT
        prem_date,
        finding_id,
        'EMPLOYEE' AS finding_type
    FROM employee_findings
    UNION ALL
    SELECT
        prem_date,
        finding_id,
        'CITY_RECONCILIATION' AS finding_type
    FROM city_reconciliation_findings
    UNION ALL
    SELECT
        prem_date,
        finding_id,
        'CITY_COMPARISON' AS finding_type
    FROM city_mapping_findings
),
finding_summary AS (
    SELECT
        af.prem_date,
        COUNT(*)
            AS findings_detected,
        SUM(
            CASE
                WHEN lr.resolution_status = 'RESOLVED'
                    THEN 1
                ELSE 0
            END
        ) AS resolved_findings,
        SUM(
            CASE
                WHEN lr.resolution_status = 'NO_CHANGE_REQUIRED'
                    THEN 1
                ELSE 0
            END
        ) AS no_change_required,
        SUM(
            CASE
                WHEN lr.resolution_status = 'PENDING_CONFIRMATION'
                  OR lr.finding_id IS NULL
                    THEN 1
                ELSE 0
            END
        ) AS pending_findings,
        SUM(
            CASE
                WHEN lr.resolution_status = 'UNRESOLVED'
                    THEN 1
                ELSE 0
            END
        ) AS unresolved_findings
    FROM all_findings af
    LEFT JOIN vw_latest_finding_resolution lr
        ON lr.prem_date = af.prem_date
       AND lr.finding_id = af.finding_id
    GROUP BY
        af.prem_date
),
employee_volume AS (
    SELECT
        prem_date,

        COUNT(emp_id)
            AS records_validated
    FROM emp_data
    GROUP BY
        prem_date
),
unresolved_employee_records AS (
    SELECT
        ef.prem_date,
        COUNT(DISTINCT ef.emp_id)
            AS unresolved_employee_records
    FROM employee_findings ef
    LEFT JOIN vw_latest_finding_resolution lr
        ON lr.prem_date = ef.prem_date
       AND lr.finding_id = ef.finding_id
    WHERE lr.finding_id IS NULL
       OR lr.resolution_status IN (
            'UNRESOLVED',
            'PENDING_CONFIRMATION'
       )
    GROUP BY
        ef.prem_date
)
SELECT
    ev.prem_date,
    ev.records_validated,
    COALESCE(
        fs.findings_detected,
        0
    ) AS findings_detected,
    COALESCE(
        fs.resolved_findings,
        0
    ) AS resolved_findings,
    COALESCE(
        fs.no_change_required,
        0
    ) AS no_change_required,
    COALESCE(
        fs.pending_findings,
        0
    ) AS pending_findings,
    COALESCE(
        fs.unresolved_findings,
        0
    ) AS unresolved_findings,
    COALESCE(
        uer.unresolved_employee_records,
        0
    ) AS unresolved_employee_records,
    ROUND(
        100.0
        * COALESCE(
            uer.unresolved_employee_records,
            0
        )
        / NULLIF(
            ev.records_validated,
            0
        ),
        4
    ) AS final_error_rate_pct,
    0.0100
        AS target_error_rate_pct,
    CASE
        WHEN (
            100.0
            * COALESCE(
                uer.unresolved_employee_records,
                0
            )
            / NULLIF(
                ev.records_validated,
                0
            )
        ) < 0.01
            THEN 'YES'
        ELSE 'NO'
    END AS target_met
FROM employee_volume ev
LEFT JOIN finding_summary fs
    ON fs.prem_date = ev.prem_date
LEFT JOIN unresolved_employee_records uer
    ON uer.prem_date = ev.prem_date;


SELECT *
FROM vw_monthly_reconciliation_summary
WHERE prem_date = '2026-08-01';