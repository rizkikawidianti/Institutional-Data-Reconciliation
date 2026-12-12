/* New isolated MySQL 8 schema only. Historical CSV exports are separate. */
CREATE TABLE validation_runs (
  run_id VARCHAR(64) PRIMARY KEY,
  baseline_run_id VARCHAR(64) NOT NULL,
  run_kind ENUM('INITIAL','REVALIDATION') NOT NULL,
  created_at TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  employee_done BOOLEAN NOT NULL DEFAULT FALSE,
  city_done BOOLEAN NOT NULL DEFAULT FALSE,
  mapping_done BOOLEAN NOT NULL DEFAULT FALSE,
  completed_at TIMESTAMP(6) NULL,
  CHECK ((run_kind = 'INITIAL' AND baseline_run_id = run_id) OR
         (run_kind = 'REVALIDATION' AND baseline_run_id <> run_id)),
  FOREIGN KEY (baseline_run_id) REFERENCES validation_runs(run_id)
);
CREATE TABLE run_employee_rows (
  run_id VARCHAR(64) NOT NULL, source_row_id BIGINT UNSIGNED NOT NULL,
  prem_date DATE NOT NULL, emp_id VARCHAR(100), name VARCHAR(255),
  city_code VARCHAR(50), thp DECIMAL(20,2), premium DECIMAL(20,2),
  PRIMARY KEY (run_id, source_row_id),
  FOREIGN KEY (run_id) REFERENCES validation_runs(run_id)
);
CREATE TABLE employee_findings (
  run_id VARCHAR(64) NOT NULL, finding_id VARCHAR(64) NOT NULL,
  source_row_id BIGINT UNSIGNED NOT NULL, prem_date DATE NOT NULL,
  rule_code VARCHAR(64) NOT NULL, emp_id VARCHAR(100), city_code VARCHAR(50),
  value_in_hr_table VARCHAR(255), value_in_master_table VARCHAR(255),
  variance DECIMAL(20,2), severity VARCHAR(20) NOT NULL,
  detected_at TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  PRIMARY KEY (run_id, finding_id),
  UNIQUE KEY uq_employee_row_rule (run_id, source_row_id, rule_code),
  FOREIGN KEY (run_id, source_row_id) REFERENCES run_employee_rows(run_id, source_row_id)
);
CREATE TABLE city_reconciliation_findings (
  run_id VARCHAR(64) NOT NULL, finding_id VARCHAR(64) NOT NULL,
  prem_date DATE, city_code VARCHAR(50), comparison_result VARCHAR(40) NOT NULL,
  finance_rows BIGINT NOT NULL, missing_key BOOLEAN NOT NULL,
  missing_values BOOLEAN NOT NULL, hr_total_emp BIGINT, fin_total_emp BIGINT,
  total_emp_diff BIGINT, hr_total_thp DECIMAL(20,2), fin_total_thp DECIMAL(20,2),
  total_thp_diff DECIMAL(20,2), hr_total_prem DECIMAL(20,2),
  fin_total_prem DECIMAL(20,2), total_prem_diff DECIMAL(20,2),
  severity VARCHAR(20) NOT NULL,
  detected_at TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  PRIMARY KEY (run_id, finding_id),
  FOREIGN KEY (run_id) REFERENCES validation_runs(run_id)
);
CREATE TABLE city_mapping_findings (
  run_id VARCHAR(64) NOT NULL, finding_id VARCHAR(64) NOT NULL,
  prem_date DATE, fin_city_code VARCHAR(50), master_city_code VARCHAR(50),
  fin_city_name VARCHAR(255), master_city_name VARCHAR(255),
  comparison_result VARCHAR(64) NOT NULL,
  detected_at TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  PRIMARY KEY (run_id, finding_id),
  FOREIGN KEY (run_id) REFERENCES validation_runs(run_id)
);
CREATE TABLE finding_registry (
  run_id VARCHAR(64) NOT NULL, finding_id VARCHAR(64) NOT NULL,
  finding_type ENUM('EMPLOYEE','CITY','MAPPING') NOT NULL, prem_date DATE,
  PRIMARY KEY (run_id, finding_id),
  FOREIGN KEY (run_id) REFERENCES validation_runs(run_id)
);
CREATE TABLE finding_resolution_log (
  run_id VARCHAR(64) NOT NULL, finding_id VARCHAR(64) NOT NULL,
  resolution_status ENUM('PENDING_CONFIRMATION','RESOLVED','NO_CHANGE_REQUIRED','UNRESOLVED') NOT NULL,
  confirmed_source VARCHAR(50), action_taken VARCHAR(100), resolution_notes TEXT,
  logged_at TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  PRIMARY KEY (run_id, finding_id, logged_at),
  FOREIGN KEY (run_id, finding_id) REFERENCES finding_registry(run_id, finding_id)
);
