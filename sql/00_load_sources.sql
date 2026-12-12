/* MySQL 8.0+. Run only in a new isolated schema with LOCAL INFILE enabled
   on both client and server. Replace each <absolute-path> with the CSV path,
   using forward slashes. Keep identifiers as text to preserve leading zeros.
   This creates source tables; it does not import historical findings or logs. */
CREATE TABLE master_emp (
  prod_id VARCHAR(50), id_num VARCHAR(50), employee_id VARCHAR(100),
  name VARCHAR(255), branch_id VARCHAR(50), dob DATE, phone_number VARCHAR(50),
  start_date DATE, gender VARCHAR(20), group_sal VARCHAR(50),
  thp DECIMAL(20,2), email VARCHAR(255), last_update DATETIME(6)
);
CREATE TABLE emp_data (
  source_row_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  prem_date DATE, emp_id VARCHAR(100), name VARCHAR(255), city_code VARCHAR(50),
  thp DECIMAL(20,2), premium DECIMAL(20,2)
);
CREATE TABLE finance_data (
  prem_date DATE, city_code VARCHAR(50), city_name VARCHAR(255), total_emp BIGINT,
  total_thp DECIMAL(20,2), total_premium DECIMAL(20,2)
);
CREATE TABLE city_branch (
  city_code VARCHAR(50), branch_code VARCHAR(50), city_name VARCHAR(255)
);

LOAD DATA LOCAL INFILE '<absolute-path>/data/master_emp.csv' INTO TABLE master_emp
  CHARACTER SET utf8mb4 FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
  LINES TERMINATED BY '\r\n' IGNORE 1 LINES;
LOAD DATA LOCAL INFILE '<absolute-path>/data/emp_data.csv' INTO TABLE emp_data
  CHARACTER SET utf8mb4 FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
  LINES TERMINATED BY '\r\n' IGNORE 1 LINES
  (@period, @emp_id, @name, @city, @thp, @premium)
  SET prem_date = NULLIF(@period, ''), emp_id = NULLIF(@emp_id, ''),
      name = NULLIF(@name, ''), city_code = NULLIF(@city, ''),
      thp = NULLIF(@thp, ''), premium = NULLIF(@premium, '');
LOAD DATA LOCAL INFILE '<absolute-path>/data/finance_data.csv' INTO TABLE finance_data
  CHARACTER SET utf8mb4 FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
  LINES TERMINATED BY '\r\n' IGNORE 1 LINES
  (@period, @city, @name, @employees, @thp, @premium)
  SET prem_date = NULLIF(@period, ''), city_code = NULLIF(@city, ''),
      city_name = NULLIF(@name, ''), total_emp = NULLIF(@employees, ''),
      total_thp = NULLIF(@thp, ''), total_premium = NULLIF(@premium, '');
LOAD DATA LOCAL INFILE '<absolute-path>/data/city_branch.csv' INTO TABLE city_branch
  CHARACTER SET utf8mb4 FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
  LINES TERMINATED BY '\r\n' IGNORE 1 LINES;
