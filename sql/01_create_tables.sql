/*
    Derived tables for the reconciliation workflow.

    Required source tables:
    - master_emp
    - emp_data
    - finance_data
    - city_branch

    Adjust VARCHAR and DECIMAL sizes if your source schema uses
    different limits.
*/

CREATE TABLE IF NOT EXISTS employee_findings (
    prem_date DATE NOT NULL,
    finding_id VARCHAR(64) NOT NULL,
    rule_code VARCHAR(64) NOT NULL,
    emp_id VARCHAR(100),
    city_code VARCHAR(50),
    value_in_hr_table VARCHAR(255),
    value_in_master_table VARCHAR(255),
    variance DECIMAL(20, 2),
    severity VARCHAR(20) NOT NULL,
    detected_at TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    PRIMARY KEY (finding_id),
    INDEX idx_employee_findings_period (prem_date),
    INDEX idx_employee_findings_employee (prem_date, emp_id),
    INDEX idx_employee_findings_rule (rule_code)
);
CREATE TABLE IF NOT EXISTS city_reconciliation_findings (
    finding_id VARCHAR(64) NOT NULL,
    prem_date DATE NOT NULL,
    city_code VARCHAR(50) NOT NULL,
    hr_total_emp BIGINT,
    fin_total_emp BIGINT,
    total_emp_diff BIGINT,
    hr_total_thp DECIMAL(20, 2),
    fin_total_thp DECIMAL(20, 2),
    total_thp_diff DECIMAL(20, 2),
    hr_total_prem DECIMAL(20, 2),
    fin_total_prem DECIMAL(20, 2),
    total_prem_diff DECIMAL(20, 2),
    severity VARCHAR(20) NOT NULL,
    detected_at TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    PRIMARY KEY (finding_id),
    INDEX idx_city_findings_period (prem_date),
    INDEX idx_city_findings_city (prem_date, city_code)
);

CREATE TABLE IF NOT EXISTS city_mapping_findings (
    finding_id VARCHAR(64) NOT NULL,
    prem_date DATE NOT NULL,
    fin_city_code VARCHAR(50),
    master_city_code VARCHAR(50),
    fin_city_name VARCHAR(255),
    master_city_name VARCHAR(255),
    comparison_result VARCHAR(64) NOT NULL,
    detected_at TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    PRIMARY KEY (finding_id),
    INDEX idx_mapping_findings_period (prem_date),
    INDEX idx_mapping_findings_city (prem_date, fin_city_code)
);


/*
    Append-only history table.

    No resolution_id is required because the history is accessed using:
    prem_date + finding_id, ordered by logged_at.
*/
CREATE TABLE IF NOT EXISTS finding_resolution_log (
    prem_date DATE NOT NULL,
    finding_id VARCHAR(64) NOT NULL,
    resolution_status VARCHAR(40) NOT NULL,
    confirmed_source VARCHAR(50),
    action_taken VARCHAR(100),
    resolution_notes TEXT,
    logged_at TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    PRIMARY KEY (prem_date, finding_id, logged_at),
    INDEX idx_resolution_finding (
        prem_date,
        finding_id,
        logged_at
    ),
    INDEX idx_resolution_status (
        prem_date,
        resolution_status
    )
);