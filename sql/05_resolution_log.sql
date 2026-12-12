/* Run once after all three findings scripts succeed. No confirmed outcome is
   generated here. The registry prevents orphaned new resolution events. */
INSERT INTO finding_registry (run_id, finding_id, finding_type, prem_date)
SELECT run_id, finding_id, 'EMPLOYEE', prem_date FROM employee_findings WHERE run_id=@run_id
UNION ALL SELECT run_id, finding_id, 'CITY', prem_date FROM city_reconciliation_findings WHERE run_id=@run_id
UNION ALL SELECT run_id, finding_id, 'MAPPING', prem_date FROM city_mapping_findings WHERE run_id=@run_id;

INSERT INTO finding_resolution_log
 (run_id, finding_id, resolution_status, action_taken, resolution_notes)
SELECT run_id, finding_id, 'PENDING_CONFIRMATION', 'WAIT_FOR_CONFIRMATION',
       'Synthetic finding awaiting review'
FROM finding_registry WHERE run_id=@run_id;

UPDATE validation_runs SET completed_at=CURRENT_TIMESTAMP(6)
WHERE run_id=@run_id AND employee_done AND city_done AND mapping_done;
SELECT run_id,employee_done,city_done,mapping_done,completed_at
FROM validation_runs WHERE run_id=@run_id;
