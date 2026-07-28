# Institutional Employee Premium Reconciliation and Fraud-Signal Detection

## One-Line Outcome

Reconciled approximately 25,000 monthly employee and premium records across HR, Finance, and internal master datasets while maintaining a post-validation employee-record error rate below 0.01%.

## Context

My company received two separate monthly submissions from a government institution.

The government HR department provided employee-level data showing the employees included in the monthly premium payment. The government Finance department provided aggregated totals showing the number of employees, total THP, and total premium paid for each city.

Although both datasets represented the same monthly activity, the departments maintained and submitted their data independently.

My company also maintained an internal employee master and a city-reference system used for operational reporting. Before official reports could be produced, I was responsible for reconciling the HR and Finance submissions against the internal data.

This portfolio project recreates that workflow using sanitized synthetic data. The records and resolution outcomes are synthetic, while the reconciliation process reflects the work performed in the original operational setting.

## Problem

The monthly HR and Finance submissions did not always reconcile.

At the employee level, the data could contain:

* Duplicate employee records
* Employee IDs absent from the internal master
* THP differences between HR and internal records
* Name differences
* Branch-allocation differences
* Premium dates that preceded the employee’s recorded start date
* Premium amounts outside the expected range

At the city level, the totals calculated from employee-level HR data could differ from the totals submitted by Finance.

The Finance dataset could also contain city descriptions that differed from the internal city reference, even when the primary city code was the same.

These differences did not automatically prove fraud. They could result from legitimate employee updates, outdated internal records, naming variations, cutoff differences, data-entry errors, duplicate billing, or broader process-control problems.

However, unresolved discrepancies could lead to:

* Incorrect premium reporting
* Unsupported financial totals
* Incorrect city allocation
* Billing errors
* Compliance concerns
* Weak audit trails
* Potential fraud signals requiring further review

## My Role

I was responsible for:

* Comparing government HR records with the internal employee master
* Identifying employee-level inconsistencies
* Aggregating HR data by premium period and city
* Reconciling the calculated totals against Finance submissions
* Documenting the affected records and financial differences
* Preparing findings for discussion with internal teams and government departments
* Updating internal data when external information was confirmed as the latest source
* Rerunning the validation after corrections
* Confirming that the final dataset met the required reporting-quality threshold

I did not assume that the internal master was always correct. When HR submitted a legitimate update that had not yet reached the internal system, the master data could be the source requiring correction.

## Method

### 1. Employee-Level Validation

I created a unified employee-findings table that recorded one row for each failed validation rule.

The checks included:

* Duplicate records
* Missing employee IDs
* THP differences
* Employee-name differences
* Branch differences
* Invalid premium and employment-date relationships
* Unusual premium values

Each finding retained:

* Reporting period
* Employee ID
* City code
* HR-submitted value
* Internal-master or calculated comparison value
* Numeric variance where applicable
* Initial severity
* Detection timestamp

The table documented the difference without automatically deciding which source was correct.

### 2. City-Level Reconciliation

I aggregated employee-level HR data by:

```text
premium period + city code
```

For every city, I calculated:

* HR employee total
* HR THP total
* HR premium total

I then compared these values with the Finance totals.

The differences were calculated as:

```text
HR value − Finance value
```

Only cities with at least one mismatch were inserted into the city-level findings table.

The severity classification considered:

* Employee-count difference
* THP difference
* Premium difference

### 3. City-Reference Comparison

I compared the city code and city name submitted by Finance with the internal city reference.

The city code was treated as the primary system identifier. A city-name difference was recorded neutrally because descriptive names could differ due to abbreviations, formatting, or misunderstandings between systems.

The comparison showed:

* Finance city code
* Finance city name
* Internal city code
* Internal city name
* Comparison result

The table was used as evidence for discussion rather than as an automatic correction instruction.

### 4. Resolution Logging

The actual confirmation process occurred outside the database through meetings, emails, document reviews, and revised submissions.

To preserve an audit trail without attempting to model every conversation, I created an append-only resolution log.

The initial status for each finding was:

```text
PENDING_CONFIRMATION
```

New rows were added when meaningful outcomes occurred.

Possible final statuses included:

* `RESOLVED`
* `NO_CHANGE_REQUIRED`
* `UNRESOLVED`

Examples:

* A duplicate record was confirmed and removed.
* HR confirmed that its THP was the latest, so the internal master was updated.
* Finance recalculated city totals after receiving revised employee data.
* A city-name difference was accepted because the code matched and totals were unaffected.
* A record remained unresolved because supporting documentation was not received before the reporting cutoff.

Earlier log rows were not overwritten.

### 5. Latest-Status and Monthly Summary Views

I created a view that returned the latest resolution status for each combination of:

```text
premium period + finding ID
```

A monthly summary view then calculated:

* Records validated
* Findings detected
* Findings resolved
* Findings requiring no change
* Pending findings
* Unresolved findings
* Distinct unresolved employee records
* Final employee-record error rate
* Whether the 0.01% target was met

The error rate used distinct unresolved employee IDs so that one employee triggering multiple validation rules was not counted multiple times.

## Outcome

The workflow surfaced employee-level anomalies, unsupported city totals, and city-reference differences before the data entered official reporting outputs.

After findings were reviewed and the agreed corrections were applied, the validation was rerun.

For a reporting period containing 25,000 employee records, two unresolved employee records represent:

```text
2 ÷ 25,000 × 100 = 0.008%
```

This remains below the required threshold of 0.01%.

The workflow supported:

* Early identification of reporting discrepancies
* More accurate employee and premium data
* Traceable cross-source comparison
* Evidence-based discussion with HR and Finance
* Neutral treatment of conflicting source values
* Verification of corrected data
* Stronger institutional data integrity
* Better visibility into potential billing, compliance, and fraud-related risk signals

## What This Proves

This project demonstrates my ability to:

* Validate large datasets from independently managed sources
* Detect suspicious patterns without overstating them as confirmed fraud
* Reconcile employee-level data with aggregate financial reporting
* Design practical SQL validation controls
* Preserve finding and resolution history
* Work across organizational boundaries
* Translate technical discrepancies into actionable evidence
* Maintain strict reporting-quality standards

## Portfolio Positioning

Suitable target roles include:

* Data Analyst
* Fraud Analyst
* Risk Analyst
* Data Quality Analyst
* Reconciliation Analyst
* Compliance Analyst
* Operations Analyst
* Reporting Analyst

## Recommended Portfolio Visuals

1. **Three-source reconciliation diagram**

```text
Internal Master + HR Data + Finance Data
                  ↓
          Validation Controls
                  ↓
     Findings and Resolution Process
                  ↓
       Final Reporting-Quality Check
```

2. **Findings breakdown**

A bar chart showing findings by validation rule.

3. **City reconciliation snapshot**

A table comparing HR and Finance totals for selected cities.

4. **Resolution-history example**

A timeline showing:

```text
Pending confirmation
→ Confirmation received
→ Correction applied
→ Validation rerun
→ Resolved
```

5. **Final metrics card**

```text
~25,000 records validated
2 unresolved employee records
0.008% final error rate
Target below 0.01% achieved
```

Only display metrics generated by the final synthetic dataset and SQL output.
