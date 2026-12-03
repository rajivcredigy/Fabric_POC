-- ============================================================================
-- TEST SCRIPT: PRECLOSE_LOAD_ADLS_TO_RAW
-- Purpose: Validate SP functionality before Fabric integration
-- Run this AFTER deploying the updated SP to ORCHESTRATION.PUBLIC
-- 
-- NOTE: SP lives in ORCHESTRATION database but creates tables in RAW_FABRIC database
--
-- NULL CONSTRAINTS (CORRECTED):
-- - REQUIRED (NOT NULL): FILE_TRANSFER_ID, DEAL_NAME, PURCHASE_NUMBER, ORIGINAL_FILE_NAME, ORIGINAL_FILE_PATH
-- - OPTIONAL (CAN BE NULL): SUBPOOL_NUMBER (only one that's optional!)
--
-- METADATA: FILE_TRANSFER_ID is stored as _file_transfer_id column in target table
-- ============================================================================

-- ============================================================================
-- SECTION 0: RESET - DELETE TEST SCHEMAS (RUN FIRST IF RESTARTING)
-- ============================================================================

USE DATABASE RAW_FABRIC;

-- CAUTION: This section DELETES everything in these schemas!
-- Uncomment and run only if you want to start completely fresh

SELECT * FROM RAW_FABRIC.ACHIEVE.final_sales_tape;



USE DATABASE RAW_QA;
DROP SCHEMA IF EXISTS CAKE CASCADE;


/*
DROP SCHEMA IF EXISTS FIGURE CASCADE;
DROP SCHEMA IF EXISTS WISETACK CASCADE;
DROP SCHEMA IF EXISTS ACHIEVE CASCADE;

DROP SCHEMA IF EXISTS CAKE CASCADE;


SHOW SCHEMAS LIKE 'FIGURE';
SHOW SCHEMAS LIKE 'WISETACK';
-- Expected: No rows returned (schemas deleted)
*/


DROP SCHEMA IF EXISTS ACHIEVE CASCADE;

-- ============================================================================
-- TEST 1: VALIDATION - Missing FILE_TRANSFER_ID
-- Expected: ERROR with VALIDATION_ERROR
-- ============================================================================

--DROP PROCEDURE ORCHESTRATION.PUBLIC.PRECLOSE_LOAD_ADLS_TO_RAW(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR);

-- ============================================================================
-- TEST 1: VALIDATION - Missing FILE_TRANSFER_ID
-- Expected: ERROR with VALIDATION_ERROR
-- ============================================================================

USE DATABASE RAW_FABRIC;
 
SELECT CURRENT_DATABASE();
 
USE DATABASE RAW_FABRIC;
 
-- CAUTION: This section DELETES everything in these schemas!
-- Uncomment and run only if you want to start completely fresh
 
/*
DROP SCHEMA IF EXISTS FIGURE CASCADE;
DROP SCHEMA IF EXISTS WISETACK CASCADE;
 
SHOW SCHEMAS LIKE 'FIGURE';
SHOW SCHEMAS LIKE 'WISETACK';
-- Expected: No rows returned (schemas deleted)
*/
 
 
-- ============================================================================
-- TEST 1: VALIDATION - Missing FILE_TRANSFER_ID
-- Expected: ERROR with VALIDATION_ERROR
-- ============================================================================
 
--DROP PROCEDURE ORCHESTRATION.PUBLIC.PRECLOSE_LOAD_ADLS_TO_RAW(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR);
 
-- ============================================================================
-- TEST 1: VALIDATION - Missing FILE_TRANSFER_ID
-- Expected: ERROR with VALIDATION_ERROR
-- ============================================================================
 
USE DATABASE RAW_FABRIC;
 
SELECT CURRENT_DATABASE();
 

CALL ORCHESTRATION.PUBLIC.PRECLOSE_LOAD_ADLS_TO_RAW('106601','@ORCHESTRATION.STORAGE.STG_FILE_MANAGER_DEV_PRECLOSE','pre-close_d_106801_106601.csv','ORCHESTRATION.PUBLIC.COMMA_DELIMITED_FMT','ACHIEVE','PRE_SALES_TAPE','ad71971e-d1e9-4295-8e77-fd1608101283','PreClose Pipeline','Excel','2026-09-28T17:32:04.7+00:00','PRE_SALES','Zenith','1','10','20','2026-09-28','Consumer','Crane_Funding_Schedule_09302026.xlsx','party-group-240/deal-1553/deal-number-1/pre-sales/purchase-10/sub-pool-20/landing/Crane_Funding_Schedule_09302026.xlsx');

LIST @ORCHESTRATION.STORAGE.STG_FILE_MANAGER_DEV_PRECLOSE;

azure://stcpfilemgrdeveus.blob.core.windows.net/landing/pre-close/pre-close_128801_128901.csv

-- ============================================================================
-- TEST 1: VALIDATION - Missing FILE_TRANSFER_ID
-- Expected: ERROR with VALIDATION_ERROR
-- ============================================================================
SELECT 'TEST 1: Missing FILE_TRANSFER_ID' AS test_name;


 
CALL ORCHESTRATION.PUBLIC.PRECLOSE_LOAD_ADLS_TO_RAW(
    NULL,                                                    -- 1. FILE_TRANSFER_ID (invalid - null)
    '@ORCHESTRATION.STORAGE.STAGE_INFA_AZURE_DEALS',       -- 2. STAGE_NAME
    'scaling/landing/TAPE_1.csv',                           -- 3. FILE_PATH
    'ORCHESTRATION.PUBLIC.COMMA_DELIMITED_FMT',            -- 4. FILE_FORMAT_NAME
    'FIGURE',                                               -- 5. SCHEMA_NAME (always FIGURE)
    'PRE_SALES_TAPE',                                       -- 6. TABLE_NAME (TEST 1: PRE_SALES_TAPE)
    'TASKFLOW_TEST_001',                                    -- 7. TASKFLOW_ID
    'PRECLOSE_LOAD',                                        -- 8. PIPELINE_NAME
    'CSV',                                                  -- 9. SOURCE_FILE_TYPE
    '2026-09-14T16:26:07.91+00:00',                                        -- 10. AZURE_LOAD_DATE
    'PRE_SALES',                                            -- 11. SALES_TAPE_TYPE (TEST 1: PRE_SALES)
    'Deal ABC-2025',                                        -- 12. DEAL_NAME
    '12345',                                                -- 13. DEAL_NUMBER
    '1402',                                                 -- 14. PURCHASE_NUMBER
    NULL,                                                   -- 15. SUBPOOL_NUMBER (random/optional)
    '2026-10-15',                                           -- 16. SNAPSHOT_DATE
    'Group Alpha',                                          -- 17. ASSET_GROUP
    'TAPE_1.csv',                                           -- 18. ORIGINAL_FILE_NAME
    'scaling/landing/'                                      -- 19. ORIGINAL_FILE_PATH
);

-- Expected: ERROR - FILE_TRANSFER_ID is required
 
 
-- ============================================================================
-- TEST 2: VALIDATION - Invalid FILE_TRANSFER_ID (non-numeric)
-- Expected: ERROR with VALIDATION_ERROR
-- ============================================================================
SELECT 'TEST 2: Invalid FILE_TRANSFER_ID (non-numeric)' AS test_name;
 
CALL ORCHESTRATION.PUBLIC.PRECLOSE_LOAD_ADLS_TO_RAW(
    'ABC123',                                               -- 1. FILE_TRANSFER_ID (invalid - not numeric)
    '@ORCHESTRATION.STORAGE.STAGE_INFA_AZURE_DEALS',       -- 2. STAGE_NAME
    'scaling/landing/TAPE_2.csv',                           -- 3. FILE_PATH
    'ORCHESTRATION.PUBLIC.COMMA_DELIMITED_FMT',            -- 4. FILE_FORMAT_NAME
    'FIGURE',                                               -- 5. SCHEMA_NAME (always FIGURE)
    'FINAL_SALES_TAPE',                                     -- 6. TABLE_NAME (TEST 2: FINAL_SALES_TAPE)
    'TASKFLOW_TEST_002',                                    -- 7. TASKFLOW_ID
    'PRECLOSE_LOAD',                                        -- 8. PIPELINE_NAME
    'CSV',                                                  -- 9. SOURCE_FILE_TYPE
    '2026-09-14T16:26:07.91+00:00',                                        -- 10. AZURE_LOAD_DATE
    'FINAL',                                                -- 11. SALES_TAPE_TYPE (TEST 2: FINAL)
    'Deal ABC-2025',                                        -- 12. DEAL_NAME
    '12345',                                                -- 13. DEAL_NUMBER
    '1403',                                                 -- 14. PURCHASE_NUMBER (random)
    NULL,                                                   -- 15. SUBPOOL_NUMBER (optional)
    '2026-10-15',                                           -- 16. SNAPSHOT_DATE
    'Group Alpha',                                          -- 17. ASSET_GROUP
    'TAPE_2.csv',                                           -- 18. ORIGINAL_FILE_NAME
    'scaling/landing/'                                      -- 19. ORIGINAL_FILE_PATH
);
 
-- Expected: ERROR - FILE_TRANSFER_ID must be numeric
 

 
-- ============================================================================
-- TEST 3: SCHEMA AUTO-CREATION TEST
-- Expected: New schema created (even though file doesn't exist)
-- ============================================================================
SELECT 'TEST 3: Schema auto-creation (FIGURE schema)' AS test_name;
 
-- First, verify schema doesn't exist yet (optional)
SELECT COUNT(*) FROM INFORMATION_SCHEMA.SCHEMATA
WHERE SCHEMA_NAME = 'FIGURE';
-- Expected before: 0
 
-- Call SP with FIGURE schema
CALL ORCHESTRATION.PUBLIC.PRECLOSE_LOAD_ADLS_TO_RAW(
    '1001',                                                 -- 1. FILE_TRANSFER_ID
    '@ORCHESTRATION.STORAGE.STAGE_INFA_AZURE_DEALS',       -- 2. STAGE_NAME
    'scaling/landing/TAPE_3.csv',                           -- 3. FILE_PATH
    'ORCHESTRATION.PUBLIC.COMMA_DELIMITED_FMT',            -- 4. FILE_FORMAT_NAME
    'FIGURE',                                               -- 5. SCHEMA_NAME (always FIGURE)
    'TRUE_UP',                                              -- 6. TABLE_NAME (TEST 3: TRUE_UP)
    'TASKFLOW_TEST_003',                                    -- 7. TASKFLOW_ID
    'PRECLOSE_LOAD',                                        -- 8. PIPELINE_NAME
    'CSV',                                                  -- 9. SOURCE_FILE_TYPE
    '2026-09-14T16:26:07.91+00:00',                                        -- 10. AZURE_LOAD_DATE
    'TRUE_UP',                                              -- 11. SALES_TAPE_TYPE (TEST 3: TRUE_UP)
    'Deal ABC-2025',                                        -- 12. DEAL_NAME
    '12345',                                                -- 13. DEAL_NUMBER
    '1404',                                                 -- 14. PURCHASE_NUMBER (random)
    NULL,                                                   -- 15. SUBPOOL_NUMBER (optional)
    '2026-10-15',                                           -- 16. SNAPSHOT_DATE
    'Group Alpha',                                          -- 17. ASSET_GROUP
    'TAPE_3.csv',                                           -- 18. ORIGINAL_FILE_NAME
    'scaling/landing/'                                      -- 19. ORIGINAL_FILE_PATH
);
 
{"azure_load_date":"2026-09-14 12:26:07.910","duration_seconds":25,"file_name":"TAPE_3.csv","file_transfer_id":"1001","layer":"RAW","pipeline_name":"PRECLOSE_LOAD","rows_deleted":0,"rows_loaded":1343,"rows_with_errors":0,"run_id":"189ea178-3a19-4aa0-b3de-7f52a4307e61","source":"@ORCHESTRATION.STORAGE.STAGE_INFA_AZURE_DEALS/scaling/landing/TAPE_3.csv","status":"SUCCESS","target":"RAW.FIGURE.TRUE_UP","taskflow_run_id":"TASKFLOW_TEST_003"}

-- Expected: SUCCESS - File loaded into FIGURE.TRUE_UP
 
SELECT COUNT(*) FROM INFORMATION_SCHEMA.SCHEMATA
WHERE SCHEMA_NAME = 'FIGURE';
 
SELECT * FROM INFORMATION_SCHEMA.SCHEMATA;
 
 
 
-- After this call, verify schema was created:
SELECT schema_name FROM INFORMATION_SCHEMA.SCHEMATA
WHERE SCHEMA_NAME = 'FIGURE';
-- Expected: 1 (schema exists)
 
 
-- ============================================================================
-- TEST 4: DEDUPLICATION TEST (requires real file on stage)
-- Expected: First load succeeds; second load deletes old + inserts new
-- ============================================================================
 
SELECT 'TEST 4: Deduplication (FIGURE schema)' AS test_name;
 
-- Prerequisites:
-- 1. TAPE_1.csv exists at: @ORCHESTRATION.STORAGE.STAGE_INFA_AZURE_DEALS/scaling/landing/TAPE_1.csv
-- 2. File should have headers and data rows
 
-- Load 1: Initial load
CALL ORCHESTRATION.PUBLIC.PRECLOSE_LOAD_ADLS_TO_RAW(
    '2001',                                                 -- 1. FILE_TRANSFER_ID
    '@ORCHESTRATION.STORAGE.STAGE_INFA_AZURE_DEALS',       -- 2. STAGE_NAME
    'scaling/landing/TAPE_1.csv',                           -- 3. FILE_PATH
    'ORCHESTRATION.PUBLIC.COMMA_DELIMITED_FMT',            -- 4. FILE_FORMAT_NAME
    'FIGURE',                                               -- 5. SCHEMA_NAME (always FIGURE)
    'PRE_SALES_TAPE',                                       -- 6. TABLE_NAME (TAPE_1: PRE_SALES_TAPE)
    'TASKFLOW_TEST_004a',                                   -- 7. TASKFLOW_ID
    'PRECLOSE_LOAD',                                        -- 8. PIPELINE_NAME
    'CSV',                                                  -- 9. SOURCE_FILE_TYPE
    '2026-09-14T16:26:07.91+00:00',                                        -- 10. AZURE_LOAD_DATE
    'PRE_SALES',                                            -- 11. SALES_TAPE_TYPE (PRE_SALES)
    'Deal XYZ-2025',                                        -- 12. DEAL_NAME
    '67890',                                                -- 13. DEAL_NUMBER
    '1402',                                                 -- 14. PURCHASE_NUMBER
    NULL,                                                   -- 15. SUBPOOL_NUMBER (optional)
    '2026-10-15',                                           -- 16. SNAPSHOT_DATE
    'Group Alpha',                                          -- 17. ASSET_GROUP
    'TAPE_1.csv',                                           -- 18. ORIGINAL_FILE_NAME (used for dedup)
    'scaling/landing/'                                      -- 19. ORIGINAL_FILE_PATH
);
 
-- Load 2: Re-load same file (should deduplicate)
CALL ORCHESTRATION.PUBLIC.PRECLOSE_LOAD_ADLS_TO_RAW(
    '2001',                                                 -- 1. FILE_TRANSFER_ID (same as Load 1)
    '@ORCHESTRATION.STORAGE.STAGE_INFA_AZURE_DEALS',       -- 2. STAGE_NAME
    'scaling/landing/TAPE_1.csv',                           -- 3. FILE_PATH
    'ORCHESTRATION.PUBLIC.COMMA_DELIMITED_FMT',            -- 4. FILE_FORMAT_NAME
    'FIGURE',                                               -- 5. SCHEMA_NAME (always FIGURE)
    'PRE_SALES_TAPE',                                       -- 6. TABLE_NAME (TAPE_1: PRE_SALES_TAPE)
    'TASKFLOW_TEST_004b',                                   -- 7. TASKFLOW_ID
    'PRECLOSE_LOAD',                                        -- 8. PIPELINE_NAME
    'CSV',                                                  -- 9. SOURCE_FILE_TYPE
    '2026-09-14T16:26:07.91+00:00',                                        -- 10. AZURE_LOAD_DATE
    'PRE_SALES',                                            -- 11. SALES_TAPE_TYPE (PRE_SALES)
    'Deal XYZ-2025',                                        -- 12. DEAL_NAME
    '67890',                                                -- 13. DEAL_NUMBER
    '1402',                                                 -- 14. PURCHASE_NUMBER (same as Load 1)
    NULL,                                                   -- 15. SUBPOOL_NUMBER (optional)
    '2026-10-15',                                           -- 16. SNAPSHOT_DATE
    'Group Alpha',                                          -- 17. ASSET_GROUP
    'TAPE_1.csv',                                           -- 18. ORIGINAL_FILE_NAME (same as Load 1)
    'scaling/landing/'                                      -- 19. ORIGINAL_FILE_PATH
);
 
-- Verify row count didn't double
SELECT COUNT(*) AS final_row_count FROM FIGURE.PRE_SALES_TAPE
WHERE _source_file_name = 'TAPE_1.csv';
-- Expected: Row count = rows in CSV (not doubled)
 
 
-- ============================================================================
-- TEST 5: AUDIT LOG VERIFICATION
-- Expected: Pipeline run recorded in ORCHESTRATION.AUDIT.PIPELINE_RUN_LOG
-- ============================================================================
SELECT 'TEST 5: Audit log verification' AS test_name;
 
SELECT TOP 5
    RUN_ID,
    LAYER,
    PROCEDURE_NAME,
    SOURCE_OBJECT,
    TARGET_OBJECT,
    FILE_NAME,
    ROWS_LOADED,
    ROWS_ERRORS,
    STATUS,
    STARTED_AT,
    DURATION_SECONDS
FROM ORCHESTRATION.AUDIT.PIPELINE_RUN_LOG
WHERE PROCEDURE_NAME = 'PRECLOSE_LOAD_ADLS_TO_RAW'
ORDER BY STARTED_AT DESC;
 
-- Expected: Rows showing TEST 4 loads, with status SUCCESS or SUCCESS_WITH_ERRORS
 
 
-- ============================================================================
-- TEST 6: METADATA COLUMNS VALIDATION
-- Expected: All metadata columns populated correctly (including _deal_number)
-- ============================================================================
SELECT 'TEST 6: Metadata columns validation' AS test_name;
 
SELECT TOP 1
    _source_file_name,
    _source_file_type,
    _source_file_path,
    _azure_load_date,
    _taskflow_run_id,
    _file_ingest_date,
    _deal_name,
    _deal_number,
    _purchase_number,
    _subpool_number,
    _sales_tape_type,
    _snapshot_date,
    _asset_group,
    _file_transfer_id
FROM RAW_FABRIC.FIGURE.PRE_SALES_TAPE
WHERE _source_file_name = 'TAPE_1.csv'
ORDER BY _file_ingest_date DESC;
 
-- Expected:
-- _source_file_name = 'TAPE_1.csv'
-- _deal_number = 67890 (from TAPE_1.csv)
-- _file_transfer_id = 2001
 
 
-- ============================================================================
-- TEST 7: INVALID SCHEMA/TABLE NAME (VALIDATION)
-- Expected: ERROR with VALIDATION_ERROR
-- ============================================================================
SELECT 'TEST 7: Invalid schema/table name' AS test_name;
 
CALL ORCHESTRATION.PUBLIC.PRECLOSE_LOAD_ADLS_TO_RAW(
    '3001',                                                 -- 1. FILE_TRANSFER_ID
    '@ORCHESTRATION.STORAGE.STAGE_INFA_AZURE_DEALS',       -- 2. STAGE_NAME
    'scaling/landing/TAPE_1.csv',                           -- 3. FILE_PATH
    'ORCHESTRATION.PUBLIC.COMMA_DELIMITED_FMT',            -- 4. FILE_FORMAT_NAME
    '123INVALID',                                           -- 5. SCHEMA_NAME (starts with number - invalid)
    'PRE_SALES_TAPE',                                       -- 6. TABLE_NAME
    'TASKFLOW_TEST_007',                                    -- 7. TASKFLOW_ID
    'PRECLOSE_LOAD',                                        -- 8. PIPELINE_NAME
    'CSV',                                                  -- 9. SOURCE_FILE_TYPE
    '2026-09-14T16:26:07.91+00:00',                                        -- 10. AZURE_LOAD_DATE
    'PRE_SALES',                                            -- 11. SALES_TAPE_TYPE
    'Deal ABC-2025',                                        -- 12. DEAL_NAME
    '12345',                                                -- 13. DEAL_NUMBER
    '1405',                                                 -- 14. PURCHASE_NUMBER (random)
    NULL,                                                   -- 15. SUBPOOL_NUMBER (optional)
    '2026-10-15',                                           -- 16. SNAPSHOT_DATE
    'Group Alpha',                                          -- 17. ASSET_GROUP
    'TAPE_1.csv',                                           -- 18. ORIGINAL_FILE_NAME
    'scaling/landing/'                                      -- 19. ORIGINAL_FILE_PATH
);
 
-- Expected: ERROR, message includes "Invalid SCHEMA_NAME"
 
 
-- ============================================================================
-- TEST 8: WISETACK SCHEMA TEST
-- Expected: Works with WISETACK schema just like FIGURE
-- ============================================================================
SELECT 'TEST 8: WISETACK schema test' AS test_name;
 
CALL ORCHESTRATION.PUBLIC.PRECLOSE_LOAD_ADLS_TO_RAW(
    '4001',                                                 -- 1. FILE_TRANSFER_ID
    '@ORCHESTRATION.STORAGE.STAGE_INFA_AZURE_DEALS',       -- 2. STAGE_NAME
    'scaling/landing/TAPE_2.csv',                           -- 3. FILE_PATH
    'ORCHESTRATION.PUBLIC.COMMA_DELIMITED_FMT',            -- 4. FILE_FORMAT_NAME
    'WISETACK',                                               -- 5. SCHEMA_NAME (always FIGURE)
    'FINAL_SALES_TAPE',                                     -- 6. TABLE_NAME (TAPE_2: FINAL_SALES_TAPE)
    'TASKFLOW_TEST_008',                                    -- 7. TASKFLOW_ID
    'PRECLOSE_LOAD',                                        -- 8. PIPELINE_NAME
    'CSV',                                                  -- 9. SOURCE_FILE_TYPE
    '2026-09-14T16:26:07.91+00:00',                                        -- 10. AZURE_LOAD_DATE
    'FINAL',                                                -- 11. SALES_TAPE_TYPE (TEST 2: FINAL)
    'Deal LMN-2025',                                        -- 12. DEAL_NAME
    '54321',                                                -- 13. DEAL_NUMBER
    '1403',                                                 -- 14. PURCHASE_NUMBER
    NULL,                                                   -- 15. SUBPOOL_NUMBER (optional)
    '2026-10-15',                                           -- 16. SNAPSHOT_DATE
    'Group Alpha',                                          -- 17. ASSET_GROUP
    'TAPE_2.csv',                                           -- 18. ORIGINAL_FILE_NAME
    'scaling/landing/'                                      -- 19. ORIGINAL_FILE_PATH
);
 
-- Expected: SUCCESS - File loaded into FIGURE.FINAL_SALES_TAPE
 
 {"azure_load_date":"2026-09-14 12:26:07.910","duration_seconds":10,"file_name":"TAPE_2.csv","file_transfer_id":"4001","layer":"RAW","pipeline_name":"PRECLOSE_LOAD","rows_deleted":0,"rows_loaded":1343,"rows_with_errors":0,"run_id":"5d7fb970-cbff-45d1-a806-ef071fe6450e","source":"@ORCHESTRATION.STORAGE.STAGE_INFA_AZURE_DEALS/scaling/landing/TAPE_2.csv","status":"SUCCESS","target":"RAW.FIGURE.FINAL_SALES_TAPE","taskflow_run_id":"TASKFLOW_TEST_008"}
 
CALL ORCHESTRATION.PUBLIC.PRECLOSE_LOAD_ADLS_TO_RAW(
  '1402',                                  -- FILE_TRANSFER_ID
  '@ORCHESTRATION.STORAGE.STAGE_INFA_AZURE_DEALS',  -- STAGE_NAME
  'pre-close/pre-close_d_1401_1402.csv',  -- FILE_PATH
  'ORCHESTRATION.PUBLIC.COMMA_DELIMITED_FMT',      -- FILE_FORMAT_NAME
  'SAM_TEST',                              -- SCHEMA_NAME (from DMS)
  'PRE_SALES_TAPE',                        -- TABLE_NAME
  '7fb45673-341d-4d60-9997-44feab48edcc', -- TASKFLOW_ID (Fabric RunId)
  'PreClose Pipeline',                     -- PIPELINE_NAME (Fabric)
  'CSV','2026-09-14T16:26:07.91+00:00','PRE_SALES', -- File type, date, tape type
  'Project Murphy',2,3,NULL,'2026-10-15','Group Alpha','GreenAurora_Demographic_20230106 (1).csv','...'
);
 
 
 
 CALL ORCHESTRATION.PUBLIC.PRECLOSE_LOAD_ADLS_TO_RAW('34301','@ORCHESTRATION.STORAGE.STG_FILE_MANAGER_DEV_PRECLOSE','pre-close_d_69101_68801 (1).csv','ORCHESTRATION.PUBLIC.COMMA_DELIMITED_FMT','ACHIEVE','PRE_SALES_TAPE','11db229b-a89b-40b0-a5e6-b696482190d4','PreClose Pipeline','Csv','2026-09-18T16:31:28.35+00:00','PRE_SALES','Project Zenith','2','3',NULL,'2026-10-15','Group Alpha','GreenAurora_Demographic_20230106 (1).csv','party-group-240/deal-1553/deal-number-1/pre-sales/purchase-1/landing/GreenAurora_Demographic_20230106 (1).csv');



{"azure_load_date":"2026-09-18 12:31:28.350","duration_seconds":15,"file_name":"GreenAurora_Demographic_20230106 (1).csv","file_transfer_id":"34301","layer":"RAW","pipeline_name":"PreClose Pipeline","rows_deleted":0,"rows_loaded":272,"rows_with_errors":0,"run_id":"b8a3f025-ca63-4d67-a6aa-52fac5869577","source":"@ORCHESTRATION.STORAGE.STG_FILE_MANAGER_DEV_PRECLOSE/pre-close_d_69101_68801 (1).csv","status":"SUCCESS","target":"RAW.ACHIEVE.PRE_SALES_TAPE","taskflow_run_id":"11db229b-a89b-40b0-a5e6-b696482190d4"}

{"error_type":"STATEMENT_ERROR","file_transfer_id":"34301","message":"SQL compilation error:\nsyntax error line 4 at position 100 unexpected '.'.","run_id":"91356679-86ec-4dd0-84e1-733bb4958233","sqlcode":1003,"sqlstate":"42000","status":"ERROR"}

 pre-close_d_69101_68801 (1).csv

 LIST @ORCHESTRATION_QA.STORAGE.STG_FILE_MANAGER_QA_PRECLOSE;
 


DESC STAGE ORCHESTRATION_QA.STORAGE.STG_FILE_MANAGER_QA_PRECLOSE;


 DESC STAGE @ORCHESTRATION.STORAGE.STAGE_INFA_AZURE_DEALS;

 {"error_type":"STATEMENT_ERROR","file_transfer_id":"34301","message":"Uncaught exception of type 'STATEMENT_ERROR' on line 93 at position 25 : Error with CSV header: duplicated column names \"BwrSSN\" is not allowed in the header\n  File 'pre-close/pre-close_d_3301_34301.csv'\n  Row 0 starts at line 0, column ","run_id":"8ff535a1-5c61-433a-8e55-566cd3a0e2db","sqlcode":100332,"sqlstate":"22000","status":"ERROR"}

{"error_type":"STATEMENT_ERROR","file_transfer_id":"34301","message":"Uncaught exception of type 'STATEMENT_ERROR' on line 93 at position 25 : Error with CSV header: duplicated column names \"BwrSSN\" is not allowed in the header\n  File 'pre-close/pre-close_3101_3102.csv'\n  Row 0 starts at line 0, column ","run_id":"d7b2ca75-ad18-4ccd-808a-b61f70f7e1d9","sqlcode":100332,"sqlstate":"22000","status":"ERROR"}


CALL ORCHESTRATION.PUBLIC.PRECLOSE_LOAD_ADLS_TO_RAW('34301','@ORCHESTRATION.STORAGE.STAGE_INFA_AZURE_DEALS','pre-close_d_3301_34301.csv','ORCHESTRATION.PUBLIC.COMMA_DELIMITED_FMT','ACHIEVE','PRE_SALES_TAPE','850dd69a-85b2-44c7-9762-64281675c41e','PreClose Pipeline','Csv','2026-09-18T16:31:28.35+00:00','PRE_SALES','Project Zenith','2','3',NULL,'2026-10-15','Group Alpha','GreenAurora_Demographic_20230106 (1).csv','party-group-240/deal-1553/deal-number-1/pre-sales/purchase-1/landing/GreenAurora_Demographic_20230106 (1).csv');


{"error_type":"FILE_NOT_FOUND","file_transfer_id":"34301","message":"Source file not found on stage: @ORCHESTRATION.STORAGE.STAGE_INFA_AZURE_DEALS/pre-close_d_3301_34301.csv","run_id":"69d83cae-c4e2-4d6a-8c7d-a1a7a6718b46","status":"ERROR"}



SELECT $1 
FROM @ORCHESTRATION.STORAGE.STG_FILE_MANAGER_DEV_PRECLOSE/pre-close_d_69101_68801.csv
(FILE_FORMAT => 'ORCHESTRATION.PUBLIC.COMMA_DELIMITED_FMT')
LIMIT 3;


SELECT $1, $2, $3, $4, $5
FROM @ORCHESTRATION.STORAGE.STG_FILE_MANAGER_DEV_PRECLOSE/pre-close_d_69101_68801.csv
(FILE_FORMAT => 'ORCHESTRATION.PUBLIC.COMMA_DELIMITED_FMT')
LIMIT 3;

SELECT COUNT(*) 
FROM @ORCHESTRATION.STORAGE.STG_FILE_MANAGER_DEV_PRECLOSE/pre-close_d_69101_68801.csv
(FILE_FORMAT => 'ORCHESTRATION.PUBLIC.COMMA_DELIMITED_FMT');


CALL ORCHESTRATION.PUBLIC.PRECLOSE_LOAD_ADLS_TO_RAW('68801','@ORCHESTRATION.STORAGE.STG_FILE_MANAGER_DEV_PRECLOSE','pre-close_d_69101_68801 (1).csv','ORCHESTRATION.PUBLIC.COMMA_DELIMITED_FMT','ACHIEVE','PRE_SALES_TAPE','188bab26-b8ff-4e8d-a4c0-538e82654039','PreClose Pipeline','Excel','2026-09-23T12:10:54.03+00:00','PRE_SALES','Project Zenith','2','4','10','2026-10-15','Group Alpha','Crane_Funding_Schedule_09112026.xlsx','party-group-240/deal-1553/deal-number-2/pre-sales/purchase-4/sub-pool-10/landing/Crane_Funding_Schedule_09112026.xlsx');


CALL RAW_FABRIC.PUBLIC.GET_CSV_HEADERS_SANITIZED(
    '@ORCHESTRATION.STORAGE.STG_FILE_MANAGER_DEV_PRECLOSE',
    'pre-close_d_69101_68801 (1).csv',
    'ORCHESTRATION.PUBLIC.COMMA_DELIMITED_FMT'
);


{"error_type":"STATEMENT_ERROR","file_transfer_id":"68801","message":"SQL compilation error:\nsyntax error line 4 at position 100 unexpected '.'.","run_id":"0ad0c50a-6d51-4024-bf67-c073f2e4dbf5","sqlcode":1003,"sqlstate":"42000","status":"ERROR"}

DESC PROCEDURE RAW_FABRIC.PUBLIC.GET_CSV_HEADERS_SANITIZED(VARCHAR, VARCHAR, VARCHAR);


CREATE OR REPLACE TEMP FILE FORMAT test_no_delimiter
    TYPE = CSV
    PARSE_HEADER = TRUE
    FIELD_DELIMITER = ','
    FIELD_OPTIONALLY_ENCLOSED_BY = '"'
    TRIM_SPACE = TRUE;

SELECT COLUMN_NAME
FROM TABLE(
    INFER_SCHEMA(
        LOCATION => '@ORCHESTRATION.STORAGE.STG_FILE_MANAGER_DEV_PRECLOSE/pre-close_d_69101_68801.csv',
        FILE_FORMAT => 'test_no_delimiter',
        IGNORE_CASE => FALSE
    )
)
ORDER BY ORDER_ID;


CREATE OR REPLACE TEMP FILE FORMAT test_raw
    TYPE = CSV
    FIELD_DELIMITER = '~'
    SKIP_HEADER = 0
    FIELD_OPTIONALLY_ENCLOSED_BY = NONE;

SELECT SPLIT($1, ',') AS headers
FROM @ORCHESTRATION.STORAGE.STG_FILE_MANAGER_DEV_PRECLOSE/pre-close_d_69101_68801.csv
(FILE_FORMAT => 'test_raw')
LIMIT 1;



CREATE OR REPLACE TEMP FILE FORMAT test_with_delimiter
    TYPE = CSV
    PARSE_HEADER = TRUE
    FIELD_DELIMITER = ','
    FIELD_OPTIONALLY_ENCLOSED_BY = '"'
    TRIM_SPACE = TRUE;

SELECT COLUMN_NAME
FROM TABLE(
    INFER_SCHEMA(
        LOCATION => '@ORCHESTRATION.STORAGE.STG_FILE_MANAGER_DEV_PRECLOSE/pre-close_d_69101_68801.csv',
        FILE_FORMAT => 'test_with_delimiter',
        IGNORE_CASE => FALSE
    )
)
ORDER BY ORDER_ID;


CREATE OR REPLACE TEMP FILE FORMAT test_parse
    TYPE = CSV
    PARSE_HEADER = TRUE
    FIELD_DELIMITER = ','
    FIELD_OPTIONALLY_ENCLOSED_BY = '"'
    TRIM_SPACE = TRUE;

-- Test on the WORKING CSV (uploaded directly)
SELECT COLUMN_NAME
FROM TABLE(
    INFER_SCHEMA(
        LOCATION => '@ORCHESTRATION.STORAGE.STG_FILE_MANAGER_DEV_PRECLOSE/pre-close_d_68401_68301.csv',
        FILE_FORMAT => 'test_parse',
        IGNORE_CASE => FALSE
    )
)
ORDER BY ORDER_ID;


CREATE OR REPLACE TEMP FILE FORMAT test_pipe
    TYPE = CSV
    FIELD_DELIMITER = '|'
    SKIP_HEADER = 0;

SELECT $1
FROM @ORCHESTRATION.STORAGE.STG_FILE_MANAGER_DEV_PRECLOSE/pre-close_d_69101_68801.csv
(FILE_FORMAT => 'test_pipe')
LIMIT 2;

SELECT $1
FROM @ORCHESTRATION.STORAGE.STG_FILE_MANAGER_DEV_PRECLOSE/pre-close_d_69101_68801.csv
(FILE_FORMAT => (TYPE='CSV', FIELD_DELIMITER='|', SKIP_HEADER=0))
LIMIT 2;



CREATE OR REPLACE TEMP FILE FORMAT test_explicit
    TYPE = CSV
    PARSE_HEADER = TRUE
    FIELD_DELIMITER = ','
    RECORD_DELIMITER = '\r\n'
    FIELD_OPTIONALLY_ENCLOSED_BY = '"'
    TRIM_SPACE = TRUE;

SELECT COLUMN_NAME
FROM TABLE(
    INFER_SCHEMA(
        LOCATION => '@ORCHESTRATION.STORAGE.STG_FILE_MANAGER_DEV_PRECLOSE/pre-close_d_69101_68801.csv',
        FILE_FORMAT => 'test_explicit',
        IGNORE_CASE => FALSE
    )
)
ORDER BY ORDER_ID;




CREATE OR REPLACE PROCEDURE "GET_CSV_HEADERS_SANITIZED"("STAGE_NAME" VARCHAR, "FILE_PATH" VARCHAR, "FILE_FORMAT_NAME" VARCHAR)
RETURNS VARIANT
LANGUAGE SQL
EXECUTE AS CALLER
AS '
DECLARE
    v_full_stage_path   VARCHAR;
    v_temp_fmt_name     VARCHAR;
    v_create_fmt_sql    VARCHAR;
    v_infer_sql         VARCHAR;
    v_temp_table        VARCHAR;
    v_temp_table_made   BOOLEAN DEFAULT FALSE;

    v_s                 VARCHAR;   -- working value through the per-header pipeline
    v_original_name     VARCHAR;   -- raw INFER_SCHEMA column name for the current header
    v_position          INT DEFAULT 0;

    v_norms             ARRAY;     -- pre-loaded CHARACTER_NORMALIZATION rows, in SORT_ORDER
    v_reserved          ARRAY;     -- pre-loaded SNOWFLAKE_RESERVED_WORD values

    v_staged_rows       ARRAY DEFAULT ARRAY_CONSTRUCT();  -- CDP-401: in-memory
        -- accumulator for sanitized rows, replacing a per-column INSERT with
        -- exactly ONE bulk insert after the loop (see CDP-401 fix).

    v_dup_count         INT;
    v_iterations        INT DEFAULT 0;

    v_headers           ARRAY;

    dedup_exhausted     EXCEPTION (-20001,
        ''GET_CSV_HEADERS_SANITIZED: could not resolve all duplicate sf_names within the allowed suffix range (_01-_99).'');
BEGIN

    v_full_stage_path := STAGE_NAME || ''/'' || FILE_PATH;

    /* ------------------------------------------------------------------
       Pre-load both reference tables once, outside the per-header loop,
       so a wide file doesn''t issue N round-trips against them.
       ------------------------------------------------------------------ */
    /* Built entirely in SQL (ARRAY_AGG + OBJECT_CONSTRUCT, ordered via
       WITHIN GROUP) rather than a Snowflake Scripting FOR loop over cursor
       rows -- a FOR-loop cursor field (norm_rec.SOURCE_STRING) does not
       reliably resolve as an identifier in this environment, even in a
       plain top-level assignment, not just inside a nested function call.
       This form avoids cursor row field access entirely. */
    v_norms := (
        SELECT ARRAY_AGG(OBJECT_CONSTRUCT(''src'', SOURCE_STRING, ''tgt'', TARGET_STRING))
               WITHIN GROUP (ORDER BY SORT_ORDER)
        FROM RAW_FABRIC.PUBLIC.CHARACTER_NORMALIZATION
    );

    v_reserved := (SELECT ARRAY_AGG(RESERVED_WORD) FROM RAW_FABRIC.PUBLIC.SNOWFLAKE_RESERVED_WORD);

    /* ------------------------------------------------------------------
       Create a minimal temporary file format with PARSE_HEADER = TRUE
       solely for the INFER_SCHEMA call.  PARSE_HEADER and SKIP_HEADER
       are mutually exclusive, so the caller''s format (which uses
       SKIP_HEADER for COPY INTO) cannot be used here directly.
       ------------------------------------------------------------------ */
    v_temp_fmt_name  := ''RAW_FABRIC.PUBLIC.TMP_HDR_'' || REPLACE(UUID_STRING(), ''-'', ''_'');
    v_create_fmt_sql :=
        ''CREATE FILE FORMAT '' || v_temp_fmt_name ||
        '' TYPE = CSV'' ||
        '' PARSE_HEADER = TRUE'' ||
        '' FIELD_OPTIONALLY_ENCLOSED_BY = ''''"'''''' ||
        '' TRIM_SPACE = TRUE'';

    EXECUTE IMMEDIATE :v_create_fmt_sql;

    /* Staging table for sanitized names, populated during the per-header
       loop below and resolved by the dedup pass afterward. Named with a
       UUID suffix so concurrent/repeat calls within the same session
       never collide. */
    v_temp_table := ''RAW_FABRIC.PUBLIC.TMP_DEDUP_'' || REPLACE(UUID_STRING(), ''-'', ''_'');
    CREATE TEMPORARY TABLE IDENTIFIER(:v_temp_table)
    (
        POSITION_NUM  INT NOT NULL,
        ORIGINAL_NAME VARCHAR,
        SF_NAME       VARCHAR
    );
    v_temp_table_made := TRUE;

    /* INFER_SCHEMA reads the file header and returns one row per column.
       ORDER BY ORDER_ID preserves the original left-to-right column order,
       which is critical for the positional COPY INTO in the calling procedure. */
    v_infer_sql :=
        ''SELECT COLUMN_NAME
         FROM TABLE(
             INFER_SCHEMA(
                 LOCATION    => '''''' || v_full_stage_path || '''''',
                 FILE_FORMAT => '''''' || v_temp_fmt_name   || '''''',
                 IGNORE_CASE => FALSE
             )
         )
         ORDER BY ORDER_ID'';

    LET rs RESULTSET := (EXECUTE IMMEDIATE :v_infer_sql);

    FOR rec IN rs DO

        v_position     := v_position + 1;
        v_original_name := rec.COLUMN_NAME;

        /* Step 1: trim leading/trailing whitespace */
        v_s := TRIM(v_original_name);

        /* Step 2: normalize control whitespace (TAB/LF/CR) to space */
        v_s := REPLACE(REPLACE(REPLACE(v_s, CHR(9), '' ''), CHR(10), '' ''), CHR(13), '' '');

        /* Step 3: table-driven multi-char normalization, on original case.
           Applied in SORT_ORDER sequence pre-loaded into v_norms above. */
        FOR i IN 0 TO ARRAY_SIZE(v_norms) - 1 DO
            v_s := REPLACE(v_s, v_norms[i]:src::VARCHAR, v_norms[i]:tgt::VARCHAR);
        END FOR;

        /* Step 4: single-character diacritic strip (Latin Extended-A/B).
           Ligatures that expand to 2+ chars were handled in Step 3 above
           and are deliberately absent from this 1:1 map. */
        v_s := TRANSLATE(
            v_s,
            ''àáâãäåçèéêëìíîïðñòóôõöøùúûüýþÿÀÁÂÃÄÅÇÈÉÊËÌÍÎÏÐÑÒÓÔÕÖØÙÚÛÜÝÞŸ'',
            ''aaaaaaceeeeiiiidnoooooouuuuypyAAAAAACEEEEIIIIDNOOOOOOUUUUYPY''
        );

        /* Step 5: collapse consecutive spaces to one */
        v_s := REGEXP_REPLACE(v_s, '' +'', '' '');

        /* Step 6: ASCII punctuation (+ space) -> underscore.
           ''$'' is not in this set because Step 3 already substituted it. */
        v_s := TRANSLATE(v_s, '' !"#%&''''()*+,-./:;<=>?@[\\\\]^`{|}~'', ''_______________________________'');

        /* Step 7: catch-all for any remaining non-Snowflake-safe characters.
           Case-insensitive pattern: Step 11 (UPPER) hasn''t run yet. Handles
           Cyrillic, CJK, Arabic, euro sign, emoji, orphaned surrogates, etc. */
        v_s := REGEXP_REPLACE(v_s, ''[^A-Za-z0-9_]'', ''_'');

        /* Step 8: collapse underscore runs */
        v_s := REGEXP_REPLACE(v_s, ''_+'', ''_'');

        /* Step 8.5: strip BOTH leading and trailing underscores unconditionally.
           Steps 10 and 13 below re-prefix ''_'' if this exposes a digit-start
           or a reserved word (strip-then-reguard). */
        v_s := REGEXP_REPLACE(v_s, ''^_+|_+$'', '''');

        /* Step 9: empty-string guard. Must run after Step 8.5 -- a header
           that sanitizes down to only underscores (e.g. "___") would
           otherwise be stripped to "" with no later step to recover it. */
        v_s := IFF(LENGTH(v_s) = 0, ''_'', v_s);

        /* Step 10: leading-character guard. Extract exactly one character
           before testing, since REGEXP_LIKE does a full-string match in
           Snowflake (not an anchored partial match). */
        v_s := IFF(NOT REGEXP_LIKE(SUBSTR(v_s, 1, 1), ''[A-Za-z_]''), ''_'' || v_s, v_s);

        /* Step 11: uppercase. Deliberately after Steps 3-4 -- see header note. */
        v_s := UPPER(v_s);

        /* Step 12: truncate to 254 chars, reserving 1 char for Step 13''s
           potential ''_'' prefix so the result never exceeds 255. */
        v_s := IFF(LENGTH(v_s) > 254, LEFT(v_s, 254), v_s);

        /* Step 13: reserved-word guard against the pre-loaded array. */
        v_s := IFF(ARRAY_CONTAINS(v_s::VARIANT, v_reserved), ''_'' || v_s, v_s);

        /* CDP-401: accumulate in memory instead of an INSERT per column --
           zero DB round-trips inside the loop. Staged in one bulk INSERT
           immediately below, after the loop ends. */
        v_staged_rows := ARRAY_APPEND(v_staged_rows, OBJECT_CONSTRUCT(
            ''position_num'', v_position, ''original_name'', v_original_name,
            ''sf_name'', v_s));

    END FOR;

    /* CDP-401: single bulk insert replacing the ~698 individual per-column
       INSERTs this loop used to issue -- see DEDUPLICATION doc note above
       and known limitation (l) in CRANE_APPEND_PIPELINE.txt for the full
       diagnosis (measured ~147 sec on a wide table, now one round-trip). */
    INSERT INTO IDENTIFIER(:v_temp_table) (POSITION_NUM, ORIGINAL_NAME, SF_NAME)
    SELECT value:position_num::INT, value:original_name::VARCHAR, value:sf_name::VARCHAR
    FROM TABLE(FLATTEN(INPUT => :v_staged_rows));

    /* ------------------------------------------------------------------
       Deduplication pass (ported from DA-1689''s DeduplicateSnowflakeIdentifiers).
       Each pass ranks rows within every duplicate SF_NAME group by
       POSITION_NUM; the lowest-position row keeps its value, subsequent
       rows receive ''_01'', ''_02'', ... Repeats because a suffix assigned in
       one pass can itself collide with an existing name.
       ------------------------------------------------------------------ */
    v_dup_count := (SELECT COUNT(*) FROM (
        SELECT SF_NAME FROM IDENTIFIER(:v_temp_table) GROUP BY SF_NAME HAVING COUNT(*) > 1
    ));

    WHILE (v_dup_count > 0 AND v_iterations < 99) DO
        v_iterations := v_iterations + 1;

        UPDATE IDENTIFIER(:v_temp_table) t
        SET SF_NAME = LEFT(r.SF_NAME, 252) || ''_'' || LPAD((r.RN - 1)::VARCHAR, 2, ''0'')
        FROM (
            SELECT POSITION_NUM, SF_NAME,
                   ROW_NUMBER() OVER (PARTITION BY SF_NAME ORDER BY POSITION_NUM) AS RN
            FROM IDENTIFIER(:v_temp_table)
        ) r
        WHERE t.POSITION_NUM = r.POSITION_NUM
          AND r.RN > 1;

        v_dup_count := (SELECT COUNT(*) FROM (
            SELECT SF_NAME FROM IDENTIFIER(:v_temp_table) GROUP BY SF_NAME HAVING COUNT(*) > 1
        ));
    END WHILE;

    IF (v_dup_count > 0) THEN
        RAISE dedup_exhausted;
    END IF;

    /* ------------------------------------------------------------------
       Read back in original column order and build the return array.
       Built entirely in SQL (ARRAY_AGG + OBJECT_CONSTRUCT, ordered via
       WITHIN GROUP), same reasoning as the CHARACTER_NORMALIZATION load
       above -- avoids cursor row field access entirely.
       ------------------------------------------------------------------ */
    v_headers := (
        SELECT ARRAY_AGG(OBJECT_CONSTRUCT(''original_name'', ORIGINAL_NAME, ''sf_name'', SF_NAME))
               WITHIN GROUP (ORDER BY POSITION_NUM)
        FROM IDENTIFIER(:v_temp_table)
    );

    EXECUTE IMMEDIATE ''DROP FILE FORMAT IF EXISTS '' || v_temp_fmt_name;
    EXECUTE IMMEDIATE ''DROP TABLE IF EXISTS '' || v_temp_table;

    RETURN v_headers::VARIANT;

EXCEPTION
    WHEN OTHER THEN
        /* Guard against v_temp_fmt_name being NULL if the failure happened
           before it was ever assigned -- EXECUTE IMMEDIATE on a NULL
           statement throws its own error, masking the real one being
           re-raised below. */
        IF (v_temp_fmt_name IS NOT NULL) THEN
            EXECUTE IMMEDIATE ''DROP FILE FORMAT IF EXISTS '' || v_temp_fmt_name;
        END IF;
        IF (v_temp_table_made) THEN
            EXECUTE IMMEDIATE ''DROP TABLE IF EXISTS '' || v_temp_table;
        END IF;
        RAISE;   -- propagate to LOAD_ADLS_CSV_TO_RAW''s outer EXCEPTION block
END;
';




select * from raw_fabric.achieve.pre_sales_tape where date(_azure_load_date)='2026-09-23' and _source_file_name in ('sale_tape_12_22_2025.csv','MLS_Credigy_03132026.csv');


-- ============================================================================
-- TEST 9: VALIDATION - Missing SNAPSHOT_DATE
-- Expected: ERROR with VALIDATION_ERROR
-- ============================================================================
SELECT 'TEST 9: Missing SNAPSHOT_DATE' AS test_name;

CALL ORCHESTRATION.PUBLIC.PRECLOSE_LOAD_ADLS_TO_RAW(
    '9001',                                                 -- 1. FILE_TRANSFER_ID
    '@ORCHESTRATION.STORAGE.STAGE_INFA_AZURE_DEALS',       -- 2. STAGE_NAME
    'scaling/landing/TAPE_1.csv',                           -- 3. FILE_PATH
    'ORCHESTRATION.PUBLIC.COMMA_DELIMITED_FMT',            -- 4. FILE_FORMAT_NAME
    'FIGURE',                                               -- 5. SCHEMA_NAME
    'PRE_SALES_TAPE',                                       -- 6. TABLE_NAME
    'TASKFLOW_TEST_009',                                    -- 7. TASKFLOW_ID
    'PRECLOSE_LOAD',                                        -- 8. PIPELINE_NAME
    'CSV',                                                  -- 9. SOURCE_FILE_TYPE
    '2026-09-14T16:26:07.91+00:00',                        -- 10. AZURE_LOAD_DATE
    'PRE_SALES',                                            -- 11. SALES_TAPE_TYPE
    'Deal ABC-2025',                                        -- 12. DEAL_NAME
    '12345',                                                -- 13. DEAL_NUMBER
    '1402',                                                 -- 14. PURCHASE_NUMBER
    NULL,                                                   -- 15. SUBPOOL_NUMBER
    NULL,                                                   -- 16. SNAPSHOT_DATE (invalid - null)
    'Group Alpha',                                          -- 17. ASSET_GROUP
    'TAPE_1.csv',                                           -- 18. ORIGINAL_FILE_NAME
    'scaling/landing/'                                      -- 19. ORIGINAL_FILE_PATH
);

-- Expected: ERROR - SNAPSHOT_DATE is required


-- ============================================================================
-- TEST 10: VALIDATION - Invalid SNAPSHOT_DATE format
-- Expected: ERROR with VALIDATION_ERROR
-- ============================================================================
SELECT 'TEST 10: Invalid SNAPSHOT_DATE format' AS test_name;

CALL ORCHESTRATION.PUBLIC.PRECLOSE_LOAD_ADLS_TO_RAW(
    '9002',                                                 -- 1. FILE_TRANSFER_ID
    '@ORCHESTRATION.STORAGE.STAGE_INFA_AZURE_DEALS',       -- 2. STAGE_NAME
    'scaling/landing/TAPE_1.csv',                           -- 3. FILE_PATH
    'ORCHESTRATION.PUBLIC.COMMA_DELIMITED_FMT',            -- 4. FILE_FORMAT_NAME
    'FIGURE',                                               -- 5. SCHEMA_NAME
    'PRE_SALES_TAPE',                                       -- 6. TABLE_NAME
    'TASKFLOW_TEST_010',                                    -- 7. TASKFLOW_ID
    'PRECLOSE_LOAD',                                        -- 8. PIPELINE_NAME
    'CSV',                                                  -- 9. SOURCE_FILE_TYPE
    '2026-09-14T16:26:07.91+00:00',                        -- 10. AZURE_LOAD_DATE
    'PRE_SALES',                                            -- 11. SALES_TAPE_TYPE
    'Deal ABC-2025',                                        -- 12. DEAL_NAME
    '12345',                                                -- 13. DEAL_NUMBER
    '1402',                                                 -- 14. PURCHASE_NUMBER
    NULL,                                                   -- 15. SUBPOOL_NUMBER
    '2026/10/15',                                           -- 16. SNAPSHOT_DATE (invalid - wrong format)
    'Group Alpha',                                          -- 17. ASSET_GROUP
    'TAPE_1.csv',                                           -- 18. ORIGINAL_FILE_NAME
    'scaling/landing/'                                      -- 19. ORIGINAL_FILE_PATH
);

-- Expected: ERROR - SNAPSHOT_DATE must be in YYYY-MM-DD format


-- ============================================================================
-- TEST 11: VALIDATION - Missing ASSET_GROUP
-- Expected: ERROR with VALIDATION_ERROR
-- ============================================================================
SELECT 'TEST 11: Missing ASSET_GROUP' AS test_name;

CALL ORCHESTRATION.PUBLIC.PRECLOSE_LOAD_ADLS_TO_RAW(
    '9003',                                                 -- 1. FILE_TRANSFER_ID
    '@ORCHESTRATION.STORAGE.STAGE_INFA_AZURE_DEALS',       -- 2. STAGE_NAME
    'scaling/landing/TAPE_1.csv',                           -- 3. FILE_PATH
    'ORCHESTRATION.PUBLIC.COMMA_DELIMITED_FMT',            -- 4. FILE_FORMAT_NAME
    'FIGURE',                                               -- 5. SCHEMA_NAME
    'PRE_SALES_TAPE',                                       -- 6. TABLE_NAME
    'TASKFLOW_TEST_011',                                    -- 7. TASKFLOW_ID
    'PRECLOSE_LOAD',                                        -- 8. PIPELINE_NAME
    'CSV',                                                  -- 9. SOURCE_FILE_TYPE
    '2026-09-14T16:26:07.91+00:00',                        -- 10. AZURE_LOAD_DATE
    'PRE_SALES',                                            -- 11. SALES_TAPE_TYPE
    'Deal ABC-2025',                                        -- 12. DEAL_NAME
    '12345',                                                -- 13. DEAL_NUMBER
    '1402',                                                 -- 14. PURCHASE_NUMBER
    NULL,                                                   -- 15. SUBPOOL_NUMBER
    '2026-10-15',                                           -- 16. SNAPSHOT_DATE
    NULL,                                                   -- 17. ASSET_GROUP (invalid - null)
    'TAPE_1.csv',                                           -- 18. ORIGINAL_FILE_NAME
    'scaling/landing/'                                      -- 19. ORIGINAL_FILE_PATH
);

-- Expected: ERROR - ASSET_GROUP is required
