# Institutional Data Reconciliation

**MySQL | Financial Data Analysis | Data Quality | Exception Management**

## Project Overview

A SQL-based financial data reconciliation case study that recreates a monthly institutional reporting workflow involving employee premium submissions, aggregated financial reports and internal employee master data.

Inspired by my professional experience in the pension and social insurance sector, this project demonstrates how independently maintained datasets can be reconciled, validated and monitored through structured SQL workflows.

All source data, identifiers, financial values, findings and resolution outcomes in this project are synthetic.

## Business Problem

Employee-level premium submissions and aggregated financial reports are maintained by separate departments. Differences in employee information, salary values, branch allocations, premium amounts and city-level totals can affect reporting accuracy.

The reconciliation process must identify these discrepancies, distinguish legitimate differences from potential errors, and preserve a traceable record of findings and resolution decisions.

## Business Objectives

- Reconcile employee-level and city-level financial information across multiple sources.
- Identify duplicate records, inconsistent identifiers and business-rule exceptions.
- Measure data quality and identifiable employee impact separately.
- Preserve findings and resolution history across validation runs.
- Produce structured outputs for operational review and reporting.

## Dataset

The project uses four synthetic source datasets:

| Dataset | Purpose |
|---|---|
| Employee master | Internal employee reference data |
| Employee premium data | HR submissions requiring validation |
| Finance data | Aggregated city-level financial totals |
| City reference | City and branch mapping |

The employee premium dataset contains 25,144 source rows. August 2026 is the primary reporting period, with 25,137 records. Seven additional records contain earlier reporting dates.

## Analytical Workflow

1. Load source datasets and assign reproducible source-row identifiers.
2. Create a baseline validation snapshot.
3. Detect employee-level data quality exceptions.
4. Reconcile HR and Finance totals by reporting period and city.
5. Compare submitted city information against internal reference data.
6. Register findings and maintain resolution history.
7. Calculate record-level and employee-level quality indicators.
8. Preserve initial findings during subsequent validation runs.

## Key Results

The current implementation was executed in an isolated MySQL 8.0.45 database using the supplied synthetic datasets.

### August 2026 Validation

| Metric | Result |
|---|---:|
| Source records validated | 25,137 |
| Identifiable employees | 25,129 |
| Affected source rows | 55 |
| Affected identifiable employees | 47 |
| Initial record-level affected rate | 0.2188% |
| Initial employee-level affected rate | 0.1870% |
| Exact duplicate groups | 8 |
| Excess duplicate rows | 8 |

### Reconciliation Findings Across All Periods

| Finding category | Count |
|---|---:|
| Employee-level findings | 62 |
| City-level numerical differences | 23 |
| HR-only city-period keys | 11 |
| Ambiguous Finance keys | 3 |
| City-reference findings | 5 |
| Total findings | 104 |

All current findings remain pending confirmation. The final unresolved rates and synthetic target achievement have not been established.

A finding indicates a condition requiring review. It does not establish a confirmed error, financial loss or fraudulent activity.

## Analytical Decisions

- Record-level metrics measure affected source rows against the original validated population.
- Employee-level metrics measure the impact on distinct identifiable employees.
- Multiple findings affecting the same source row or employee are counted only once in their respective overall rates.
- Exact duplicate groups and excess duplicate rows are measured separately.
- Ambiguous Finance totals are flagged rather than automatically aggregated.
- Missing financial information is not assumed to be zero.
- Initial findings and resolution history remain separate from subsequent validation runs.

## Technical Skills Demonstrated

- MySQL and relational data analysis
- Common table expressions and window functions
- Multi-table joins and conditional aggregation
- Financial data reconciliation
- Data quality validation and exception management
- Metric definition and reporting
- Source-row traceability and resolution tracking
- SQL testing and documentation

## Reproducing the Project

The SQL scripts, source datasets and exported results are included in this repository.

- [Manual execution guide](docs/manual-verification.md)
- [Technical reference](docs/technical-reference.md)
- [Business case study](docs/case-study.md)
- [Current-run outputs](outputs/current-run/)

The current implementation preserves initial findings during revalidation and separates historical outputs from newly generated results.

Source-row identifiers are reproducible when the same ordered CSV is loaded into an empty table. Additional implementation limitations and historical compatibility issues are documented in the technical reference.

## Project Outcome

This project demonstrates how financial reconciliation can support data quality monitoring, discrepancy investigation and operational reporting through transparent business rules and reproducible SQL analysis.

The objective is not simply to produce a low error rate, but to ensure that reported results are supported by consistent definitions and traceable evidence.
