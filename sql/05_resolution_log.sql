/*
    Seeds the initial PENDING_CONFIRMATION status.

    This script does not delete existing history.
    It inserts an initial row only when the finding does not
    already have an entry in finding_resolution_log.
*/

INSERT INTO finding_resolution_log (
    prem_date,
    finding_id,
    resolution_status,
    confirmed_source,
    action_taken,
    resolution_notes,
    logged_at
)
SELECT
    af.prem_date,
    af.finding_id,
    'PENDING_CONFIRMATION'
        AS resolution_status,
    NULL
        AS confirmed_source,
    'WAIT_FOR_CONFIRMATION'
        AS action_taken,
    CASE
        WHEN LEFT(af.finding_id, 3) = 'EMP'
            THEN 'Data sent to the government HR office for confirmation'

        WHEN LEFT(af.finding_id, 4) = 'CITY'
            THEN 'Data sent to the government HR and Finance offices for confirmation'

        WHEN LEFT(af.finding_id, 3) = 'MAP'
            THEN 'Data sent to the government Finance office for confirmation'
    END AS resolution_notes,
    CURRENT_TIMESTAMP(6) AS logged_at
FROM (
    SELECT
        prem_date,
        finding_id
    FROM employee_findings
    UNION ALL
    SELECT
        prem_date,
        finding_id
    FROM city_reconciliation_findings
    UNION ALL
    SELECT
        prem_date,
        finding_id
    FROM city_mapping_findings
) af
WHERE NOT EXISTS (
    SELECT 1
    FROM finding_resolution_log frl
    WHERE frl.prem_date = af.prem_date
      AND frl.finding_id = af.finding_id
);

/*
    Example: append a later resolution outcome.

    Do not update or overwrite the PENDING_CONFIRMATION row.
    Add a new row for the same prem_date and finding_id.

INSERT INTO finding_resolution_log (
    prem_date,
    finding_id,
    resolution_status,
    confirmed_source,
    action_taken,
    resolution_notes,
    logged_at
)
VALUES (
    '2026-08-01',
    'EMP-202608-EXAMPLE',
    'RESOLVED',
    'HR',
    'MASTER_DATA_UPDATED',
    'HR confirmed that the submitted THP was the latest value. The internal master was updated.',
    CURRENT_TIMESTAMP(6)
);
*/