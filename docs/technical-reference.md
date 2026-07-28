# Technical Reference

## 1. Source Tables

### `master_emp`

Internal employee master data.

| Column        | Description                          |
| ------------- | ------------------------------------ |
| `employee_id` | Internal employee identifier         |
| `name`        | Employee name in the internal master |
| `branch_id`   | Internal branch assignment           |
| `thp`         | THP value in the internal master     |
| `start_date`  | Recorded employment start date       |

Additional source fields may include internal product identifiers, contact information, salary grouping, gender, email, and last-update timestamps. Those fields are not required by every validation rule.

### `emp_data`

Employee-level data submitted by the government HR department.

| Column      | Description                          |
| ----------- | ------------------------------------ |
| `prem_date` | Premium reporting period             |
| `emp_id`    | Employee identifier submitted by HR  |
| `name`      | Employee name submitted by HR        |
| `city_code` | Company city code used for reporting |
| `thp`       | THP submitted by HR                  |
| `premium`   | Premium amount submitted by HR       |

### `finance_data`

Aggregated data submitted by the government Finance department.

| Column          | Description                                      |
| --------------- | ------------------------------------------------ |
| `prem_date`     | Premium reporting period                         |
| `city_code`     | Company city code used in the Finance submission |
| `city_name`     | Descriptive city name used by Finance            |
| `total_emp`     | Employee total reported by Finance               |
| `total_thp`     | THP total reported by Finance                    |
| `total_premium` | Premium total reported by Finance                |

### `city_branch`

Internal city and branch reference.

| Column        | Description                                        |
| ------------- | -------------------------------------------------- |
| `city_code`   | Primary city identifier used by the company system |
| `city_name`   | Internal descriptive city name                     |
| `branch_code` | Branch associated with the city code               |

---

# 2. Derived Tables

## `employee_findings`

### Grain

One row represents one employee-level validation finding for one premium period.

### Columns

| Column                  | Description                                          |
| ----------------------- | ---------------------------------------------------- |
| `prem_date`             | Reporting period                                     |
| `finding_id`            | Unique deterministic finding identifier              |
| `rule_code`             | Validation rule that generated the finding           |
| `emp_id`                | Affected employee                                    |
| `city_code`             | City submitted by HR                                 |
| `value_in_hr_table`     | Value or condition found in HR data                  |
| `value_in_master_table` | Comparison value or condition used by the validation |
| `variance`              | Numeric difference where applicable                  |
| `severity`              | Initial review priority                              |
| `detected_at`           | Detection timestamp                                  |

The column names retain source visibility. A mismatch does not automatically mean that the HR value is incorrect or that the internal master value is correct.

For calculated premium checks, `value_in_master_table` contains the comparison value derived from the rule. The repository documentation should make this exception clear.

## Employee Validation Rules

### `DUPLICATE_RECORD`

Detects repeated rows with the same:

* Premium period
* Employee ID
* Name
* City code
* THP
* Premium

One finding is created for each duplicate group.

Default severity: `HIGH`

Possible interpretations:

* Duplicate submission
* Duplicate billing
* Repeated valid charge requiring confirmation

### `MISSING_EMPLOYEE_ID`

Detects an HR employee ID that does not exist in the internal employee master.

Default severity: `HIGH`

Possible interpretations:

* New employee not yet loaded into the master
* Invalid employee identifier
* Outdated internal master
* Unsupported employee record

### `THP_MISMATCH`

Compares HR THP with internal-master THP.

Default severity: `MEDIUM`

Possible interpretations:

* Recent HR update
* Outdated internal master
* HR submission error
* Effective-date difference

### `EMPLOYEE_ID_AND_NAME_MISMATCH`

Detects different names associated with the same employee ID.

Default severity: `LOW`

Possible interpretations:

* Abbreviation
* Formatting difference
* Legal-name update
* Identity mapping issue

### `EMPLOYEE_ID_AND_BRANCH_MISMATCH`

Compares the branch associated with the submitted city code against the employee’s branch in the internal master.

Default severity: `MEDIUM`

Possible interpretations:

* Employee transfer
* Outdated branch assignment
* Incorrect city allocation
* Timing difference

### `PREMIUM_DATE_BEFORE_START_DATE`

Detects a premium period earlier than the start date in the internal employee master.

Default severity: `HIGH`

Possible interpretations:

* Incorrect start date
* Incorrect premium date
* Retroactive premium
* Unsupported pre-employment charge

### `UNUSUAL_LOW_PREMIUM`

Detects premium values below the expected project range.

Default severity: `HIGH`

### `UNUSUAL_HIGH_PREMIUM`

Detects premium values above the expected project range.

Default severity: `HIGH`

For the synthetic project, the initial premium range is:

```text
Minimum: 640,000
Maximum: 960,000
```

The comparison premium is calculated as:

```text
THP × 8%
```

These thresholds are project-specific and are not universal fraud thresholds.

---

## `city_reconciliation_findings`

### Grain

One row represents one city in one premium period where at least one HR total differs from the Finance total.

### Columns

| Column            | Description                                    |
| ----------------- | ---------------------------------------------- |
| `finding_id`      | City-level finding identifier                  |
| `prem_date`       | Reporting period                               |
| `city_code`       | Reconciled city                                |
| `hr_total_emp`    | Count of non-null employee IDs in HR data      |
| `fin_total_emp`   | Employee total reported by Finance             |
| `total_emp_diff`  | HR employee total minus Finance employee total |
| `hr_total_thp`    | THP total calculated from HR data              |
| `fin_total_thp`   | THP total reported by Finance                  |
| `total_thp_diff`  | HR THP total minus Finance THP total           |
| `hr_total_prem`   | Premium total calculated from HR data          |
| `fin_total_prem`  | Premium total reported by Finance              |
| `total_prem_diff` | HR premium total minus Finance premium total   |
| `severity`        | City-level review priority                     |
| `detected_at`     | Detection timestamp                            |

### Difference Direction

```text
HR value − Finance value
```

| Result   | Interpretation               |
| -------- | ---------------------------- |
| Positive | HR reports more than Finance |
| Negative | Finance reports more than HR |
| Zero     | Values reconcile             |

Matched cities are not inserted into the findings table.

### Severity Thresholds

| Severity   | Employee difference | Premium difference |   THP difference |
| ---------- | ------------------: | -----------------: | ---------------: |
| `LOW`      |                 0–1 |      Up to 960,000 | Up to 12,000,000 |
| `MEDIUM`   |                 2–3 |      Above 960,000 | Above 12,000,000 |
| `HIGH`     |                 4–5 |    Above 2,880,000 | Above 36,000,000 |
| `CRITICAL` |         More than 5 |    Above 4,800,000 | Above 60,000,000 |

The highest triggered level becomes the final severity.

These thresholds are designed for the synthetic case study and prioritize investigation. They are not evidence of confirmed fraud.

---

## `city_mapping_findings`

### Grain

One row represents one city-reference difference in one premium period.

### Columns

| Column              | Description                                     |
| ------------------- | ----------------------------------------------- |
| `finding_id`        | City-reference finding identifier               |
| `prem_date`         | Reporting period                                |
| `fin_city_code`     | City code submitted by Finance                  |
| `master_city_code`  | City code in the internal reference             |
| `fin_city_name`     | Descriptive city name submitted by Finance      |
| `master_city_name`  | Descriptive city name in the internal reference |
| `comparison_result` | Neutral description of the difference           |
| `detected_at`       | Detection timestamp                             |

### Comparison Results

| Result                          | Meaning                                                 |
| ------------------------------- | ------------------------------------------------------- |
| `CITY_NAME_DIFFERENCE`          | Code exists, but descriptive names differ               |
| `CITY_CODE_NOT_FOUND_IN_MASTER` | Submitted code does not exist in the internal reference |
| `FINANCE_CITY_NAME_MISSING`     | Finance did not provide a city name                     |

City code is treated as the primary identifier. A descriptive name difference does not automatically require financial recalculation.

---

# 3. Resolution History

## `finding_resolution_log`

### Purpose

Stores meaningful milestones from the confirmation and correction process.

The table is append-only. Existing history rows should not be overwritten.

### Key

```text
prem_date + finding_id + logged_at
```

### Columns

| Column              | Description                         |
| ------------------- | ----------------------------------- |
| `prem_date`         | Reporting period                    |
| `finding_id`        | Original finding identifier         |
| `resolution_status` | Status at the time of the log entry |
| `confirmed_source`  | Source confirmed during review      |
| `action_taken`      | Resulting action                    |
| `resolution_notes`  | Short explanation                   |
| `logged_at`         | Event timestamp                     |

### Resolution Statuses

| Status                 | Meaning                                                              |
| ---------------------- | -------------------------------------------------------------------- |
| `PENDING_CONFIRMATION` | Finding has been shared but not yet confirmed                        |
| `RESOLVED`             | Required correction was applied and verified                         |
| `NO_CHANGE_REQUIRED`   | Difference was reviewed and accepted as valid                        |
| `UNRESOLVED`           | Correct value could not be confirmed or revised data was unavailable |

### Confirmed Sources

Typical values:

* `HR`
* `FINANCE`
* `INTERNAL_MASTER`
* `BOTH`
* `NOT_APPLICABLE`

### Example Actions

* `DUPLICATE_REMOVED`
* `MASTER_DATA_UPDATED`
* `HR_DATA_UPDATED`
* `FINANCE_RECALCULATED`
* `BRANCH_MAPPING_UPDATED`
* `PREMIUM_RECALCULATED`
* `NAME_VARIATION_ACCEPTED`
* `NO_ACTION`
* `SUPPORTING_DOCUMENT_NOT_RECEIVED`

### Example History

| Status                 | Meaning                                              |
| ---------------------- | ---------------------------------------------------- |
| `PENDING_CONFIRMATION` | Finding sent for review                              |
| `RESOLVED`             | Correction applied and validation rerun successfully |

An intermediate confirmation row is optional.

---

# 4. Reporting Views

## `vw_latest_finding_resolution`

Returns the most recent resolution-log row for every:

```text
prem_date + finding_id
```

The full history remains available in `finding_resolution_log`.

## `vw_monthly_reconciliation_summary`

### Grain

One row per premium period.

### Output Columns

| Column                        | Description                                                |
| ----------------------------- | ---------------------------------------------------------- |
| `prem_date`                   | Reporting period                                           |
| `records_validated`           | Number of employee records reviewed                        |
| `findings_detected`           | Findings across all three findings tables                  |
| `resolved_findings`           | Latest status is `RESOLVED`                                |
| `no_change_required`          | Latest status is `NO_CHANGE_REQUIRED`                      |
| `pending_findings`            | Latest status is pending or absent                         |
| `unresolved_findings`         | Latest status is `UNRESOLVED`                              |
| `unresolved_employee_records` | Distinct affected employee IDs still pending or unresolved |
| `final_error_rate_pct`        | Remaining employee-record error rate                       |
| `target_error_rate_pct`       | Required threshold                                         |
| `target_met`                  | Whether the result is below 0.01%                          |

### Error-Rate Formula

```text
Distinct unresolved employee IDs
÷
Employee records validated
×
100
```

Pending employee findings are treated conservatively as unresolved.

City reconciliation and city-reference findings are not included directly in the employee-record numerator because they have a different level of detail.

---

# 5. Finding-ID Conventions

## Employee findings

```text
EMP-YYYYMM-HASH
```

Example:

```text
EMP-202608-A91C2F8D4B10
```

## City reconciliation findings

```text
CITY-YYYYMM-CITYCODE
```

Example:

```text
CITY-202608-CT05
```

## City-reference findings

```text
MAP-YYYYMM-HASH
```

Example:

```text
MAP-202608-22D81A0F93BC
```

IDs use the premium period rather than the processing date.

---

# 6. Recommended Execution Order

```text
01_create_tables.sql
02_employee_findings.sql
03_city_reconciliation.sql
04_city_mapping_comparison.sql
05_resolution_log.sql
06_summary_views.sql
```

After confirmation:

1. Append new resolution-log rows.
2. Apply the agreed corrections to the appropriate synthetic data.
3. Rerun the validation queries.
4. Review the latest-status view.
5. Query the monthly summary.

Example:

```sql
SELECT *
FROM vw_monthly_reconciliation_summary
WHERE prem_date = '2026-08-01';
```

---

# 7. Interpretation Guidelines

A validation finding means:

> The sources differ or a rule was triggered.

It does not necessarily mean:

* HR is wrong
* Finance is wrong
* The internal master is wrong
* Fraud occurred

Final conclusions require confirmation with the relevant parties.

Recommended language:

> The workflow identified anomalies and potential billing, compliance, or fraud-related risk signals requiring further investigation.

Avoid:

> The workflow proved that fraud occurred.
