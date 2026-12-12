# Institutional-Data-Reconciliation

A synthetic SQL case study demonstrating cross-source employee premium reconciliation, anomaly detection, resolution logging, and monthly data-quality control.

## Project Overview

A SQL-based financial data reconciliation case study that recreates a monthly reporting workflow involving employee-level premium submissions, aggregated financial reports and internal employee master data.

The project demonstrates cross-source reconciliation, business-rule validation, discrepancy investigation, resolution tracking and reporting-quality monitoring.

Based on my professional experience in the pension and social insurance sector, the workflow illustrates how analysts can identify inconsistencies, coordinate corrections and maintain traceable reporting processes across independently managed data sources.

Data disclosure: All datasets, identifiers, financial values, findings and resolution outcomes in this repository are synthetic. The business context and analytical methodology are adapted from professional experience.

## Business Objectives

Reconcile employee and financial records across multiple sources.

Identify discrepancies in participant information, premium amounts and city-level financial totals.

Distinguish legitimate data differences from errors requiring investigation.

Maintain a traceable history of findings and resolution decisions.

Produce monthly reconciliation summaries to support operational review and reporting.

> **Data disclosure:** This repository is a sanitized synthetic reconstruction of a real operational workflow. The business context and validation methodology reflect professional experience, while all names, identifiers, values, anomalies, and resolution outcomes shown here are synthetic.

## Business Problem

Three sources were involved in the monthly reporting process:

1. **Internal employee master data** maintained by my company.
2. **Employee-level premium data** submitted by the government HR department.
3. **City-level financial totals** submitted by the government Finance department.

The independently maintained datasets could contain differences such as:

* Duplicate employee records
* Employee IDs not found in the internal master
* THP differences between HR and internal records
* Employee-name differences
* Branch or city-allocation differences
* Premium dates recorded before employee start dates
* Unusual premium values
* City-level employee, THP, and premium total differences
* Descriptive city names that differed from the internal city reference

A detected difference was not automatically treated as fraud or an error. Some findings represented legitimate updates, timing differences, or naming variations. Each finding required confirmation before the appropriate source was updated.

## Project Objective

Build a repeatable SQL workflow that could:

* Detect employee-level anomalies
* Reconcile HR and Finance totals by reporting period and city
* Document city-reference differences neutrally
* Preserve evidence of the initial findings
* Record resolution history without overwriting earlier statuses
* Calculate monthly reconciliation outcomes
* Confirm whether the final employee-record error rate remained below 0.01%

## Dataset Structure

The project uses four synthetic source tables.

### `master_emp`

Internal employee master data.

Key fields include:

* `employee_id`
* `name`
* `branch_id`
* `thp`
* `start_date`

### `emp_data`

Employee-level premium data received from HR.

Key fields include:

* `prem_date`
* `emp_id`
* `name`
* `city_code`
* `thp`
* `premium`

### `finance_data`

Aggregated financial data received from Finance.

Key fields include:

* `prem_date`
* `city_code`
* `city_name`
* `total_emp`
* `total_thp`
* `total_premium`

### `city_branch`

Internal city and branch reference data.

Key fields include:

* `city_code`
* `city_name`
* `branch_code`

## Validation Workflow

```text
Internal master data
        +
Government HR employee data
        ↓
Employee-level validation
        ↓
Employee findings
        ↓
Government Finance totals
        ↓
City-level reconciliation
        ↓
City reconciliation findings
        ↓
City-reference comparison
        ↓
City mapping findings
        ↓
Cross-department confirmation
        ↓
Append-only resolution log
        ↓
Correction and validation rerun
        ↓
Monthly reconciliation summary
```

## Findings Tables

### `employee_findings`

Stores one row for each employee-level validation finding.

Examples:

* `DUPLICATE_RECORD`
* `MISSING_EMPLOYEE_ID`
* `THP_MISMATCH`
* `EMPLOYEE_ID_AND_NAME_MISMATCH`
* `EMPLOYEE_ID_AND_BRANCH_MISMATCH`
* `PREMIUM_DATE_BEFORE_START_DATE`
* `UNUSUAL_LOW_PREMIUM`
* `UNUSUAL_HIGH_PREMIUM`

The table preserves the values submitted by HR and the corresponding values available in the internal master or validation calculation.

### `city_reconciliation_findings`

Stores one row for each city and premium period where one or more HR totals do not match Finance totals.

The comparison includes:

* Total employees
* Total THP
* Total premium

Differences are calculated as:

```text
HR value − Finance value
```

A positive value means HR reported more. A negative value means Finance reported more.

### `city_mapping_findings`

Stores neutral comparisons between city information submitted by Finance and the internal city reference.

The city code is treated as the main system identifier. City-name differences are documented for discussion and are not automatically treated as errors.

## Resolution Process

Findings are discussed with the relevant internal team, government HR department, or government Finance department.

Because those discussions happen through meetings, emails, and revised files, the database does not attempt to reproduce every interaction. Instead, it stores meaningful milestones in an append-only resolution log.

Typical statuses include:

* `PENDING_CONFIRMATION`
* `RESOLVED`
* `NO_CHANGE_REQUIRED`
* `UNRESOLVED`

Examples of possible outcomes:

* HR confirms that its THP value is the latest, so the internal master is updated.
* A duplicate employee row is confirmed and removed.
* Finance recalculates its city totals after receiving corrected employee data.
* A city-name difference is accepted as a harmless naming variation.
* Supporting documentation is not received before the reporting cutoff, so the finding remains unresolved.

## Error-Rate Calculation

The monthly error rate is calculated using distinct unresolved employee records:

```text
Distinct unresolved employee records
÷
Employee records validated
×
100
```

Multiple validation findings for the same employee are counted as one affected employee record.

Example:

```text
2 unresolved employee records
÷
25,000 employee records
×
100
=
0.008%
```

This result is below the target of 0.01%.

The SQL calculates the denominator from the actual employee data for each `prem_date`; it does not hard-code 25,000.

## Repository Structure

```text
institutional-data-reconciliation/
├── README.md
├── data/
│   ├── README.md
│   ├── master_employee_synthetic.csv
│   ├── employee_data_synthetic.csv
│   ├── finance_data_synthetic.csv
│   └── city_branch_synthetic.csv
├── sql/
│   ├── 01_create_tables.sql
│   ├── 02_employee_findings.sql
│   ├── 03_city_reconciliation.sql
│   ├── 04_city_mapping_comparison.sql
│   ├── 05_resolution_log.sql
│   └── 06_summary_views.sql
├── outputs/
│   ├── employee_findings_sample.csv
│   ├── city_reconciliation_findings_sample.csv
│   ├── city_mapping_findings_sample.csv
│   ├── finding_resolution_log_sample.csv
│   └── monthly_reconciliation_summary.csv
└── docs/
    ├── case-study.md
    └── technical-reference.md
```

## Technical Requirements

* MySQL 8.0 or later
* Window-function support
* Source data loaded into:

  * `master_emp`
  * `emp_data`
  * `finance_data`
  * `city_branch`

## Running the Project

Run the SQL files in this order:

```text
01_create_tables.sql
02_employee_findings.sql
03_city_reconciliation.sql
04_city_mapping_comparison.sql
05_resolution_log.sql
06_summary_views.sql
```

After the initial findings are generated:

1. Add confirmation and resolution rows to `finding_resolution_log`.
2. Apply the agreed corrections to the appropriate synthetic source.
3. Rerun the validation.
4. Query the monthly summary.

Example:

```sql
SELECT *
FROM vw_monthly_reconciliation_summary
WHERE prem_date = '2026-08-01';
```

## Final Output

| prem_date  | records_validated | findings_detected | resolved_findings | no_change_required | pending_findings | unresolved_employee_records | final_error_rate_pct | target_met |
| ---------- | ----------------: | ----------------: | ----------------: | -----------------: | ---------------: | --------------------------: | -------------------: | ---------- |
| 2026-08-01 |            25,000 |                82 |                75 |                  5 |                0 |                           2 |               0.0080 | YES        |


## Skills Demonstrated

* SQL data validation
* Exploratory anomaly detection
* Cross-source reconciliation
* Employee and financial data-quality control
* Master-data comparison
* Risk-signal identification
* Stakeholder coordination
* Append-only audit logging
* Monthly reporting controls
* Root-cause analysis
* Large-scale data integrity management

## Important Interpretation

This project detects inconsistencies and potential risk indicators. It does not classify every mismatch as fraud.

A finding may represent:

* A data-entry problem
* An outdated internal record
* A legitimate HR update
* A duplicate submission
* A timing or cutoff difference
* A billing inconsistency
* A process-control weakness
* A pattern requiring further investigation

Confirmed fraud would require a separate authorized investigation.

## Project Outcome

The workflow demonstrates how I:

* Validated large institutional datasets from independently managed sources
* Identified discrepancies before they entered official reporting
* Produced traceable evidence for cross-department discussion
* Coordinated resolution without assuming one source was always correct
* Verified corrected records through validation reruns
* Maintained the final employee-record error rate below the required threshold
