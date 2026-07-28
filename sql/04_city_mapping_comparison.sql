/*
    Neutral comparison between the Finance city values
    and the internal city master.

    City code is treated as the primary identifier.
    A name difference is documented for discussion but does
    not automatically mean either side is wrong.
*/

TRUNCATE TABLE city_mapping_findings;

INSERT INTO city_mapping_findings (
    finding_id,
    prem_date,

    fin_city_code,
    master_city_code,

    fin_city_name,
    master_city_name,

    comparison_result,
    detected_at
)
WITH city_comparison AS (
    SELECT DISTINCT
        fd.prem_date,
        fd.city_code
            AS fin_city_code,
        fd.city_name
            AS fin_city_name,
        cb.city_code
            AS master_city_code,
        cb.city_name
            AS master_city_name
    FROM finance_data fd
    LEFT JOIN city_branch cb
        ON cb.city_code = fd.city_code
),
differences AS (
    SELECT
        cc.*,
        CASE
            WHEN cc.master_city_code IS NULL
                THEN 'CITY_CODE_NOT_FOUND_IN_MASTER'
            WHEN cc.fin_city_name IS NULL
                THEN 'FINANCE_CITY_NAME_MISSING'
            ELSE 'CITY_NAME_DIFFERENCE'
        END AS comparison_result
    FROM city_comparison cc
    WHERE cc.master_city_code IS NULL
       OR cc.fin_city_name IS NULL
       OR UPPER(TRIM(cc.fin_city_name))
          <> UPPER(TRIM(cc.master_city_name))
)
SELECT
    CONCAT(
        'MAP-',
        DATE_FORMAT(d.prem_date, '%Y%m'),
        '-',
        UPPER(
            LEFT(
                MD5(
                    CONCAT_WS(
                        '|',
                        COALESCE(d.fin_city_code, ''),
                        COALESCE(d.fin_city_name, ''),
                        COALESCE(d.master_city_code, ''),
                        COALESCE(d.master_city_name, '')
                    )
                ),
                12
            )
        )
    ) AS finding_id,
    d.prem_date,
    d.fin_city_code,
    d.master_city_code,
    d.fin_city_name,
    d.master_city_name,
    d.comparison_result,
    CURRENT_TIMESTAMP(6) AS detected_at
FROM differences d;