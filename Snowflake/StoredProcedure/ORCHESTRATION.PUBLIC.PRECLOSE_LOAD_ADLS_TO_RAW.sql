CREATE OR REPLACE PROCEDURE ORCHESTRATION.PUBLIC.PRECLOSE_LOAD_ADLS_TO_RAW(
    "DESTINATION_FILE_ID" VARCHAR,                                         -- CHANGED: renamed from FILE_TRANSFER_ID
    "STAGE_NAME" VARCHAR,
    "FILE_PATH" VARCHAR,
    "FILE_FORMAT_NAME" VARCHAR,
    "SCHEMA_NAME" VARCHAR,
    "TABLE_NAME" VARCHAR,
    "TASKFLOW_ID" VARCHAR,
    "PIPELINE_NAME" VARCHAR,
    "SOURCE_FILE_TYPE" VARCHAR,
    "AZURE_LOAD_DATE" VARCHAR,
    "SALES_TAPE_TYPE" VARCHAR,
    "DEAL_NAME" VARCHAR,
    "DEAL_NUMBER" VARCHAR,
    "PURCHASE_NUMBER" VARCHAR,
    "SUBPOOL_NUMBER" VARCHAR,
    "SNAPSHOT_DATE" VARCHAR,
    "ASSET_GROUP" VARCHAR,
    "ORIGINAL_FILE_NAME" VARCHAR,
    "ORIGINAL_FILE_PATH" VARCHAR
)
RETURNS VARCHAR
LANGUAGE SQL
EXECUTE AS CALLER
AS '
DECLARE
    /* ======================================================================
       DECLARE SECTION - Variable Definitions
       ====================================================================== */

    /* --- Fully qualified names --- */
    v_full_table_name   VARCHAR;
    v_full_stage_path   VARCHAR;
    v_temp_table_name   VARCHAR;

    /* --- Header mapping from sub-procedure --- */
    v_headers           VARIANT;
    v_col_count         INT;
    v_sf_name           VARCHAR;

    /* --- Dynamic SQL building blocks (METADATA FIRST APPROACH) --- */
    v_metadata_create_list   VARCHAR DEFAULT '''';
    v_csv_create_list        VARCHAR DEFAULT '''';
    v_metadata_copy_list     VARCHAR DEFAULT '''';
    v_csv_copy_list          VARCHAR DEFAULT '''';
    v_metadata_select_list   VARCHAR DEFAULT '''';
    v_csv_select_list        VARCHAR DEFAULT '''';

    /* --- Table existence checks --- */
    v_schema_count      INT DEFAULT 0;
    v_table_count       INT DEFAULT 0;
    v_table_exists      INT DEFAULT 0;
    v_existing_cols     VARIANT;

    /* --- File metadata extraction --- */
    v_file_name_only    VARCHAR;

    /* --- Declared variables for parameters (needed for DML binding) --- */
    v_destination_file_id NUMBER(38,0);                                    -- CHANGED: renamed from v_file_transfer_id
    v_original_file_name VARCHAR;
    v_original_file_path VARCHAR;
    v_deal_name         VARCHAR;
    v_deal_number_str   VARCHAR;
    v_purchase_number   VARCHAR;
    v_subpool_number    VARCHAR;
    v_snapshot_date     VARCHAR;
    v_asset_group       VARCHAR;
    v_sales_tape_type   VARCHAR;

    /* --- Azure timestamp conversion --- */
    v_azure_load_date   TIMESTAMP_NTZ;

    /* --- Observability & audit --- */
    v_run_id            VARCHAR DEFAULT UUID_STRING();
    v_rows_loaded       NUMBER  DEFAULT 0;
    v_rows_deleted      NUMBER  DEFAULT 0;
    v_rows_errors       NUMBER  DEFAULT 0;
    v_status            VARCHAR;

    v_started_at        TIMESTAMP_LTZ;
    v_ended_at          TIMESTAMP_LTZ;
    v_duration          NUMBER(10,3);

BEGIN

    /* ======================================================================
       STEP 1: SET DATABASE CONTEXT + REFRESH STAGE DIRECTORY
       ====================================================================== */
    EXECUTE IMMEDIATE ''USE DATABASE RAW_FABRIC'';

    v_started_at := CURRENT_TIMESTAMP();

    BEGIN
        EXECUTE IMMEDIATE ''ALTER STAGE '' || LTRIM(STAGE_NAME, ''@'') || '' REFRESH'';
    EXCEPTION
        WHEN OTHER THEN
            NULL;
    END;

    /* Normalize sentinel values */
    LET v_azure_load_date_raw VARCHAR := NULLIF(NULLIF(AZURE_LOAD_DATE, ''NULL''), '''');
    v_azure_load_date := CASE
        /* Unix timestamp (milliseconds) */
        WHEN v_azure_load_date_raw IS NOT NULL
             AND REGEXP_LIKE(v_azure_load_date_raw, ''^[0-9]+$'')
        THEN CONVERT_TIMEZONE(
                 ''UTC'',
                 ''America/New_York'',
                 TO_TIMESTAMP(v_azure_load_date_raw::NUMBER / 1000)
             )::TIMESTAMP_NTZ
        /* ISO datetime string (e.g. 2026-09-14T16:26:07.91+00:00) */
        WHEN v_azure_load_date_raw IS NOT NULL
        THEN CONVERT_TIMEZONE(
                 ''America/New_York'',
                 v_azure_load_date_raw::TIMESTAMP_TZ
             )::TIMESTAMP_NTZ
        ELSE NULL
    END;


    /* ======================================================================
       STEP 2: INPUT VALIDATION
       ====================================================================== */

    /* Validate DESTINATION_FILE_ID (required for audit trail) */                -- CHANGED: renamed from FILE_TRANSFER_ID
    IF (DESTINATION_FILE_ID IS NULL OR DESTINATION_FILE_ID = '''') THEN          -- CHANGED: renamed from FILE_TRANSFER_ID
        RETURN OBJECT_CONSTRUCT_KEEP_NULL(                                       -- CHANGED: standardized return
            ''status'',              ''ERROR'',
            ''destination_file_id'', COALESCE(DESTINATION_FILE_ID, ''NULL''),
            ''schema_name'',         COALESCE(SCHEMA_NAME, ''UNKNOWN''),
            ''table_name'',          COALESCE(TABLE_NAME, ''UNKNOWN''),
            ''rows_loaded'',         0,
            ''files_loaded'',        0,
            ''error_type'',          ''VALIDATION_ERROR'',
            ''message'',             ''DESTINATION_FILE_ID is required and cannot be null or empty.'',
            ''run_id'',              v_run_id,
            ''pipeline_name'',       COALESCE(PIPELINE_NAME, ''UNKNOWN''),
            ''execution_time_ms'',   DATEDIFF(''millisecond'', v_started_at, CURRENT_TIMESTAMP())
        )::VARCHAR;
    END IF;

    IF (NOT REGEXP_LIKE(DESTINATION_FILE_ID, ''^[0-9]+$'')) THEN                 -- CHANGED: renamed from FILE_TRANSFER_ID
        RETURN OBJECT_CONSTRUCT_KEEP_NULL(                                       -- CHANGED: standardized return
            ''status'',              ''ERROR'',
            ''destination_file_id'', DESTINATION_FILE_ID,
            ''schema_name'',         COALESCE(SCHEMA_NAME, ''UNKNOWN''),
            ''table_name'',          COALESCE(TABLE_NAME, ''UNKNOWN''),
            ''rows_loaded'',         0,
            ''files_loaded'',        0,
            ''error_type'',          ''VALIDATION_ERROR'',
            ''message'',             ''DESTINATION_FILE_ID must be a numeric string. Got: '' || DESTINATION_FILE_ID,
            ''run_id'',              v_run_id,
            ''pipeline_name'',       COALESCE(PIPELINE_NAME, ''UNKNOWN''),
            ''execution_time_ms'',   DATEDIFF(''millisecond'', v_started_at, CURRENT_TIMESTAMP())
        )::VARCHAR;
    END IF;

    /* Normalize sentinel values */
    v_sales_tape_type := NULLIF(NULLIF(SALES_TAPE_TYPE,  ''NULL''), '''');
    v_deal_name       := NULLIF(NULLIF(DEAL_NAME,        ''NULL''), '''');
    v_deal_number_str := NULLIF(NULLIF(DEAL_NUMBER,      ''NULL''), '''');
    v_purchase_number := NULLIF(NULLIF(PURCHASE_NUMBER,  ''NULL''), '''');
    v_subpool_number  := NULLIF(NULLIF(SUBPOOL_NUMBER,   ''NULL''), '''');
    v_snapshot_date   := NULLIF(NULLIF(SNAPSHOT_DATE,    ''NULL''), '''');
    v_asset_group     := NULLIF(NULLIF(ASSET_GROUP,      ''NULL''), '''');
    v_original_file_name := NULLIF(NULLIF(ORIGINAL_FILE_NAME, ''NULL''), '''');
    v_original_file_path := NULLIF(NULLIF(ORIGINAL_FILE_PATH, ''NULL''), '''');

    /* Validate DEAL_NAME (required - cannot be null) */
    IF (v_deal_name IS NULL) THEN
        RETURN OBJECT_CONSTRUCT_KEEP_NULL(                                       -- CHANGED: standardized return
            ''status'',              ''ERROR'',
            ''destination_file_id'', DESTINATION_FILE_ID,                         -- CHANGED: renamed key
            ''schema_name'',         COALESCE(SCHEMA_NAME, ''UNKNOWN''),
            ''table_name'',          COALESCE(TABLE_NAME, ''UNKNOWN''),
            ''rows_loaded'',         0,
            ''files_loaded'',        0,
            ''error_type'',          ''VALIDATION_ERROR'',
            ''message'',             ''DEAL_NAME is required and cannot be null.'',
            ''run_id'',              v_run_id,
            ''pipeline_name'',       COALESCE(PIPELINE_NAME, ''UNKNOWN''),
            ''execution_time_ms'',   DATEDIFF(''millisecond'', v_started_at, CURRENT_TIMESTAMP())
        )::VARCHAR;
    END IF;

    /* Validate DEAL_NUMBER (required - cannot be null) */
    IF (v_deal_number_str IS NULL OR v_deal_number_str = '''') THEN
        RETURN OBJECT_CONSTRUCT_KEEP_NULL(                                       -- CHANGED: standardized return
            ''status'',              ''ERROR'',
            ''destination_file_id'', DESTINATION_FILE_ID,                         -- CHANGED: renamed key
            ''schema_name'',         COALESCE(SCHEMA_NAME, ''UNKNOWN''),
            ''table_name'',          COALESCE(TABLE_NAME, ''UNKNOWN''),
            ''rows_loaded'',         0,
            ''files_loaded'',        0,
            ''error_type'',          ''VALIDATION_ERROR'',
            ''message'',             ''DEAL_NUMBER is required and cannot be null.'',
            ''run_id'',              v_run_id,
            ''pipeline_name'',       COALESCE(PIPELINE_NAME, ''UNKNOWN''),
            ''execution_time_ms'',   DATEDIFF(''millisecond'', v_started_at, CURRENT_TIMESTAMP())
        )::VARCHAR;
    END IF;

    IF (NOT REGEXP_LIKE(v_deal_number_str, ''^[0-9]+$'')) THEN
        RETURN OBJECT_CONSTRUCT_KEEP_NULL(                                       -- CHANGED: standardized return
            ''status'',              ''ERROR'',
            ''destination_file_id'', DESTINATION_FILE_ID,                         -- CHANGED: renamed key
            ''schema_name'',         COALESCE(SCHEMA_NAME, ''UNKNOWN''),
            ''table_name'',          COALESCE(TABLE_NAME, ''UNKNOWN''),
            ''rows_loaded'',         0,
            ''files_loaded'',        0,
            ''error_type'',          ''VALIDATION_ERROR'',
            ''message'',             ''DEAL_NUMBER must be a numeric string. Got: '' || v_deal_number_str,
            ''run_id'',              v_run_id,
            ''pipeline_name'',       COALESCE(PIPELINE_NAME, ''UNKNOWN''),
            ''execution_time_ms'',   DATEDIFF(''millisecond'', v_started_at, CURRENT_TIMESTAMP())
        )::VARCHAR;
    END IF;

    /* Validate PURCHASE_NUMBER (required - cannot be null) */
    IF (v_purchase_number IS NULL OR v_purchase_number = '''') THEN
        RETURN OBJECT_CONSTRUCT_KEEP_NULL(                                       -- CHANGED: standardized return
            ''status'',              ''ERROR'',
            ''destination_file_id'', DESTINATION_FILE_ID,                         -- CHANGED: renamed key
            ''schema_name'',         COALESCE(SCHEMA_NAME, ''UNKNOWN''),
            ''table_name'',          COALESCE(TABLE_NAME, ''UNKNOWN''),
            ''rows_loaded'',         0,
            ''files_loaded'',        0,
            ''error_type'',          ''VALIDATION_ERROR'',
            ''message'',             ''PURCHASE_NUMBER is required and cannot be null.'',
            ''run_id'',              v_run_id,
            ''pipeline_name'',       COALESCE(PIPELINE_NAME, ''UNKNOWN''),
            ''execution_time_ms'',   DATEDIFF(''millisecond'', v_started_at, CURRENT_TIMESTAMP())
        )::VARCHAR;
    END IF;

    IF (NOT REGEXP_LIKE(v_purchase_number, ''^[0-9]+$'')) THEN
        RETURN OBJECT_CONSTRUCT_KEEP_NULL(                                       -- CHANGED: standardized return
            ''status'',              ''ERROR'',
            ''destination_file_id'', DESTINATION_FILE_ID,                         -- CHANGED: renamed key
            ''schema_name'',         COALESCE(SCHEMA_NAME, ''UNKNOWN''),
            ''table_name'',          COALESCE(TABLE_NAME, ''UNKNOWN''),
            ''rows_loaded'',         0,
            ''files_loaded'',        0,
            ''error_type'',          ''VALIDATION_ERROR'',
            ''message'',             ''PURCHASE_NUMBER must be a numeric string. Got: '' || v_purchase_number,
            ''run_id'',              v_run_id,
            ''pipeline_name'',       COALESCE(PIPELINE_NAME, ''UNKNOWN''),
            ''execution_time_ms'',   DATEDIFF(''millisecond'', v_started_at, CURRENT_TIMESTAMP())
        )::VARCHAR;
    END IF;

    /* Validate ORIGINAL_FILE_NAME (required - cannot be null) */
    IF (v_original_file_name IS NULL OR v_original_file_name = '''') THEN
        RETURN OBJECT_CONSTRUCT_KEEP_NULL(                                       -- CHANGED: standardized return
            ''status'',              ''ERROR'',
            ''destination_file_id'', DESTINATION_FILE_ID,                         -- CHANGED: renamed key
            ''schema_name'',         COALESCE(SCHEMA_NAME, ''UNKNOWN''),
            ''table_name'',          COALESCE(TABLE_NAME, ''UNKNOWN''),
            ''rows_loaded'',         0,
            ''files_loaded'',        0,
            ''error_type'',          ''VALIDATION_ERROR'',
            ''message'',             ''ORIGINAL_FILE_NAME is required and cannot be null.'',
            ''run_id'',              v_run_id,
            ''pipeline_name'',       COALESCE(PIPELINE_NAME, ''UNKNOWN''),
            ''execution_time_ms'',   DATEDIFF(''millisecond'', v_started_at, CURRENT_TIMESTAMP())
        )::VARCHAR;
    END IF;

    /* Validate ORIGINAL_FILE_PATH (required - cannot be null) */
    IF (v_original_file_path IS NULL OR v_original_file_path = '''') THEN
        RETURN OBJECT_CONSTRUCT_KEEP_NULL(                                       -- CHANGED: standardized return
            ''status'',              ''ERROR'',
            ''destination_file_id'', DESTINATION_FILE_ID,                         -- CHANGED: renamed key
            ''schema_name'',         COALESCE(SCHEMA_NAME, ''UNKNOWN''),
            ''table_name'',          COALESCE(TABLE_NAME, ''UNKNOWN''),
            ''rows_loaded'',         0,
            ''files_loaded'',        0,
            ''error_type'',          ''VALIDATION_ERROR'',
            ''message'',             ''ORIGINAL_FILE_PATH is required and cannot be null.'',
            ''run_id'',              v_run_id,
            ''pipeline_name'',       COALESCE(PIPELINE_NAME, ''UNKNOWN''),
            ''execution_time_ms'',   DATEDIFF(''millisecond'', v_started_at, CURRENT_TIMESTAMP())
        )::VARCHAR;
    END IF;

    /* Continue with remaining validations */
    IF (NOT REGEXP_LIKE(SCHEMA_NAME, ''^[A-Za-z_][A-Za-z0-9_]*$'')) THEN
        RETURN OBJECT_CONSTRUCT_KEEP_NULL(                                       -- CHANGED: standardized return
            ''status'',              ''ERROR'',
            ''destination_file_id'', DESTINATION_FILE_ID,                         -- CHANGED: renamed key
            ''schema_name'',         COALESCE(SCHEMA_NAME, ''UNKNOWN''),
            ''table_name'',          COALESCE(TABLE_NAME, ''UNKNOWN''),
            ''rows_loaded'',         0,
            ''files_loaded'',        0,
            ''error_type'',          ''VALIDATION_ERROR'',
            ''message'',             ''Invalid SCHEMA_NAME — must start with a letter or underscore and contain only alphanumeric characters or underscores. Got: '' || SCHEMA_NAME,
            ''run_id'',              v_run_id,
            ''pipeline_name'',       COALESCE(PIPELINE_NAME, ''UNKNOWN''),
            ''execution_time_ms'',   DATEDIFF(''millisecond'', v_started_at, CURRENT_TIMESTAMP())
        )::VARCHAR;
    END IF;

    IF (NOT REGEXP_LIKE(TABLE_NAME, ''^[A-Za-z_][A-Za-z0-9_]*$'')) THEN
        RETURN OBJECT_CONSTRUCT_KEEP_NULL(                                       -- CHANGED: standardized return
            ''status'',              ''ERROR'',
            ''destination_file_id'', DESTINATION_FILE_ID,                         -- CHANGED: renamed key
            ''schema_name'',         COALESCE(SCHEMA_NAME, ''UNKNOWN''),
            ''table_name'',          COALESCE(TABLE_NAME, ''UNKNOWN''),
            ''rows_loaded'',         0,
            ''files_loaded'',        0,
            ''error_type'',          ''VALIDATION_ERROR'',
            ''message'',             ''Invalid TABLE_NAME — must start with a letter or underscore and contain only alphanumeric characters or underscores. Got: '' || TABLE_NAME,
            ''run_id'',              v_run_id,
            ''pipeline_name'',       COALESCE(PIPELINE_NAME, ''UNKNOWN''),
            ''execution_time_ms'',   DATEDIFF(''millisecond'', v_started_at, CURRENT_TIMESTAMP())
        )::VARCHAR;
    END IF;

    IF (POSITION('''''''' IN STAGE_NAME) > 0
        OR POSITION('''''''' IN FILE_PATH) > 0
        OR POSITION('''''''' IN FILE_FORMAT_NAME) > 0) THEN
        RETURN OBJECT_CONSTRUCT_KEEP_NULL(                                       -- CHANGED: standardized return
            ''status'',              ''ERROR'',
            ''destination_file_id'', DESTINATION_FILE_ID,                         -- CHANGED: renamed key
            ''schema_name'',         COALESCE(SCHEMA_NAME, ''UNKNOWN''),
            ''table_name'',          COALESCE(TABLE_NAME, ''UNKNOWN''),
            ''rows_loaded'',         0,
            ''files_loaded'',        0,
            ''error_type'',          ''VALIDATION_ERROR'',
            ''message'',             ''STAGE_NAME, FILE_PATH, and FILE_FORMAT_NAME must not contain single quotes.'',
            ''run_id'',              v_run_id,
            ''pipeline_name'',       COALESCE(PIPELINE_NAME, ''UNKNOWN''),
            ''execution_time_ms'',   DATEDIFF(''millisecond'', v_started_at, CURRENT_TIMESTAMP())
        )::VARCHAR;
    END IF;

    IF (NOT STARTSWITH(STAGE_NAME, ''@'')) THEN
        RETURN OBJECT_CONSTRUCT_KEEP_NULL(                                       -- CHANGED: standardized return
            ''status'',              ''ERROR'',
            ''destination_file_id'', DESTINATION_FILE_ID,                         -- CHANGED: renamed key
            ''schema_name'',         COALESCE(SCHEMA_NAME, ''UNKNOWN''),
            ''table_name'',          COALESCE(TABLE_NAME, ''UNKNOWN''),
            ''rows_loaded'',         0,
            ''files_loaded'',        0,
            ''error_type'',          ''VALIDATION_ERROR'',
            ''message'',             ''STAGE_NAME must begin with @. Got: '' || STAGE_NAME,
            ''run_id'',              v_run_id,
            ''pipeline_name'',       COALESCE(PIPELINE_NAME, ''UNKNOWN''),
            ''execution_time_ms'',   DATEDIFF(''millisecond'', v_started_at, CURRENT_TIMESTAMP())
        )::VARCHAR;
    END IF;

    /* SUBPOOL_NUMBER is OPTIONAL - only validate format if not null */
    IF (v_subpool_number IS NOT NULL AND NOT REGEXP_LIKE(v_subpool_number, ''^[0-9]+$'')) THEN
        RETURN OBJECT_CONSTRUCT_KEEP_NULL(                                       -- CHANGED: standardized return
            ''status'',              ''ERROR'',
            ''destination_file_id'', DESTINATION_FILE_ID,                         -- CHANGED: renamed key
            ''schema_name'',         COALESCE(SCHEMA_NAME, ''UNKNOWN''),
            ''table_name'',          COALESCE(TABLE_NAME, ''UNKNOWN''),
            ''rows_loaded'',         0,
            ''files_loaded'',        0,
            ''error_type'',          ''VALIDATION_ERROR'',
            ''message'',             ''SUBPOOL_NUMBER must be a numeric string (or NULL). Got: '' || v_subpool_number,
            ''run_id'',              v_run_id,
            ''pipeline_name'',       COALESCE(PIPELINE_NAME, ''UNKNOWN''),
            ''execution_time_ms'',   DATEDIFF(''millisecond'', v_started_at, CURRENT_TIMESTAMP())
        )::VARCHAR;
    END IF;

    /* Validate SNAPSHOT_DATE (required - must be YYYY-MM-DD format) */
    IF (v_snapshot_date IS NULL OR v_snapshot_date = '''') THEN
        RETURN OBJECT_CONSTRUCT_KEEP_NULL(                                       -- CHANGED: standardized return
            ''status'',              ''ERROR'',
            ''destination_file_id'', DESTINATION_FILE_ID,                         -- CHANGED: renamed key
            ''schema_name'',         COALESCE(SCHEMA_NAME, ''UNKNOWN''),
            ''table_name'',          COALESCE(TABLE_NAME, ''UNKNOWN''),
            ''rows_loaded'',         0,
            ''files_loaded'',        0,
            ''error_type'',          ''VALIDATION_ERROR'',
            ''message'',             ''SNAPSHOT_DATE is required and cannot be null.'',
            ''run_id'',              v_run_id,
            ''pipeline_name'',       COALESCE(PIPELINE_NAME, ''UNKNOWN''),
            ''execution_time_ms'',   DATEDIFF(''millisecond'', v_started_at, CURRENT_TIMESTAMP())
        )::VARCHAR;
    END IF;

    IF (NOT REGEXP_LIKE(v_snapshot_date, ''^[0-9]{4}-[0-9]{2}-[0-9]{2}$'')) THEN
        RETURN OBJECT_CONSTRUCT_KEEP_NULL(                                       -- CHANGED: standardized return
            ''status'',              ''ERROR'',
            ''destination_file_id'', DESTINATION_FILE_ID,                         -- CHANGED: renamed key
            ''schema_name'',         COALESCE(SCHEMA_NAME, ''UNKNOWN''),
            ''table_name'',          COALESCE(TABLE_NAME, ''UNKNOWN''),
            ''rows_loaded'',         0,
            ''files_loaded'',        0,
            ''error_type'',          ''VALIDATION_ERROR'',
            ''message'',             ''SNAPSHOT_DATE must be in YYYY-MM-DD format. Got: '' || v_snapshot_date,
            ''run_id'',              v_run_id,
            ''pipeline_name'',       COALESCE(PIPELINE_NAME, ''UNKNOWN''),
            ''execution_time_ms'',   DATEDIFF(''millisecond'', v_started_at, CURRENT_TIMESTAMP())
        )::VARCHAR;
    END IF;

    /* Validate ASSET_GROUP (required - cannot be null) */
    IF (v_asset_group IS NULL OR v_asset_group = '''') THEN
        RETURN OBJECT_CONSTRUCT_KEEP_NULL(                                       -- CHANGED: standardized return
            ''status'',              ''ERROR'',
            ''destination_file_id'', DESTINATION_FILE_ID,                         -- CHANGED: renamed key
            ''schema_name'',         COALESCE(SCHEMA_NAME, ''UNKNOWN''),
            ''table_name'',          COALESCE(TABLE_NAME, ''UNKNOWN''),
            ''rows_loaded'',         0,
            ''files_loaded'',        0,
            ''error_type'',          ''VALIDATION_ERROR'',
            ''message'',             ''ASSET_GROUP is required and cannot be null.'',
            ''run_id'',              v_run_id,
            ''pipeline_name'',       COALESCE(PIPELINE_NAME, ''UNKNOWN''),
            ''execution_time_ms'',   DATEDIFF(''millisecond'', v_started_at, CURRENT_TIMESTAMP())
        )::VARCHAR;
    END IF;


    /* ======================================================================
       STEP 3: CONSTRUCT FULLY QUALIFIED NAMES
       ====================================================================== */
    v_full_table_name    := SCHEMA_NAME || ''.'' || TABLE_NAME;
    v_full_stage_path    := STAGE_NAME  || ''/'' || FILE_PATH;
    v_temp_table_name    := ''TEMP_LOAD_'' || TABLE_NAME;
    v_destination_file_id := DESTINATION_FILE_ID::NUMBER(38,0);            -- CHANGED: renamed variable and parameter

    /* Extract leaf filename from FILE_PATH for deduplication (FIX: use v_original_file_name instead) */
    v_file_name_only := CASE
        WHEN POSITION(''/'' IN FILE_PATH) > 0
            THEN SUBSTR(FILE_PATH, LENGTH(FILE_PATH) - POSITION(''/'' IN REVERSE(FILE_PATH)) + 2)
        ELSE FILE_PATH
    END;


    /* ======================================================================
       STEP 4: VERIFY SOURCE FILE EXISTS ON STAGE
       ====================================================================== */
    BEGIN
        LET v_file_count INT := 0;
        LET rs4 RESULTSET := (EXECUTE IMMEDIATE
            ''SELECT COUNT(*)
             FROM DIRECTORY('' || '''''''' || STAGE_NAME || '''''''' || '')
             WHERE RELATIVE_PATH = '''''' || FILE_PATH || '''''''');
        LET c4 CURSOR FOR rs4;
        OPEN c4;
        FETCH c4 INTO v_file_count;
        CLOSE c4;

        IF (v_file_count = 0) THEN
            RETURN OBJECT_CONSTRUCT_KEEP_NULL(                                   -- CHANGED: standardized return
                ''status'',              ''ERROR'',
                ''destination_file_id'', :v_destination_file_id::VARCHAR,         -- CHANGED: renamed key and variable
                ''schema_name'',         SCHEMA_NAME,
                ''table_name'',          TABLE_NAME,
                ''rows_loaded'',         0,
                ''files_loaded'',        0,
                ''error_type'',          ''VALIDATION_ERROR'',
                ''message'',             ''Source file not found on stage: '' || v_full_stage_path,
                ''run_id'',              v_run_id,
                ''pipeline_name'',       PIPELINE_NAME,
                ''execution_time_ms'',   DATEDIFF(''millisecond'', v_started_at, CURRENT_TIMESTAMP())
            )::VARCHAR;
        END IF;
    EXCEPTION
        WHEN OTHER THEN
            NULL;
    END;


    /* ======================================================================
       STEP 5: CREATE SCHEMA IF NOT EXISTS + CHECK TABLE EXISTENCE (FIX APPLIED)
       ====================================================================== */

    /* Create schema if it doesn''t exist */
    BEGIN
        EXECUTE IMMEDIATE
            ''CREATE SCHEMA IF NOT EXISTS '' || SCHEMA_NAME;
    EXCEPTION
        WHEN OTHER THEN
            RETURN OBJECT_CONSTRUCT_KEEP_NULL(                                   -- CHANGED: standardized return
                ''status'',              ''ERROR'',
                ''destination_file_id'', :v_destination_file_id::VARCHAR,         -- CHANGED: renamed key and variable
                ''schema_name'',         SCHEMA_NAME,
                ''table_name'',          TABLE_NAME,
                ''rows_loaded'',         0,
                ''files_loaded'',        0,
                ''error_type'',          ''SCHEMA_ERROR'',                        -- CHANGED: mapped to SCHEMA_ERROR
                ''message'',             ''Failed to create schema '' || SCHEMA_NAME || '': '' || :SQLERRM,
                ''run_id'',              v_run_id,
                ''pipeline_name'',       PIPELINE_NAME,
                ''execution_time_ms'',   DATEDIFF(''millisecond'', v_started_at, CURRENT_TIMESTAMP())
            )::VARCHAR;
    END;

    /* Verify schema now exists (double-check after creation) */
    LET rs5a RESULTSET := (EXECUTE IMMEDIATE
        ''SELECT COUNT(*)
         FROM INFORMATION_SCHEMA.SCHEMATA
         WHERE SCHEMA_NAME = UPPER('''''' || SCHEMA_NAME || '''''')'');
    LET c5a CURSOR FOR rs5a;
    OPEN c5a;
    FETCH c5a INTO v_schema_count;
    CLOSE c5a;

    IF (v_schema_count = 0) THEN
        RETURN OBJECT_CONSTRUCT_KEEP_NULL(                                       -- CHANGED: standardized return
            ''status'',              ''ERROR'',
            ''destination_file_id'', :v_destination_file_id::VARCHAR,             -- CHANGED: renamed key and variable
            ''schema_name'',         SCHEMA_NAME,
            ''table_name'',          TABLE_NAME,
            ''rows_loaded'',         0,
            ''files_loaded'',        0,
            ''error_type'',          ''SCHEMA_ERROR'',                            -- CHANGED: mapped to SCHEMA_ERROR
            ''message'',             ''Schema creation appeared to succeed but verification failed for: '' || SCHEMA_NAME,
            ''run_id'',              v_run_id,
            ''pipeline_name'',       PIPELINE_NAME,
            ''execution_time_ms'',   DATEDIFF(''millisecond'', v_started_at, CURRENT_TIMESTAMP())
        )::VARCHAR;
    END IF;

    /* Check if table exists */
    LET rs5b RESULTSET := (EXECUTE IMMEDIATE
        ''SELECT COUNT(*)
         FROM INFORMATION_SCHEMA.TABLES
         WHERE TABLE_SCHEMA = UPPER('''''' || SCHEMA_NAME || '''''')
           AND TABLE_NAME   = UPPER('''''' || TABLE_NAME  || '''''')'');
    LET c5b CURSOR FOR rs5b;
    OPEN c5b;
    FETCH c5b INTO v_table_count;
    CLOSE c5b;

    v_table_exists := v_table_count;


    /* ======================================================================
       STEP 6: GET SANITIZED CSV HEADERS VIA HELPER PROCEDURE
       ====================================================================== */
    LET rs6 RESULTSET := (CALL RAW_FABRIC.PUBLIC.GET_CSV_HEADERS_SANITIZED(
                              :STAGE_NAME, :FILE_PATH, :FILE_FORMAT_NAME));
    LET c6 CURSOR FOR rs6;
    OPEN c6;
    FETCH c6 INTO v_headers;
    CLOSE c6;

    v_col_count := ARRAY_SIZE(v_headers);

    IF (v_col_count = 0) THEN
        RETURN OBJECT_CONSTRUCT_KEEP_NULL(                                       -- CHANGED: standardized return
            ''status'',              ''ERROR'',
            ''destination_file_id'', :v_destination_file_id::VARCHAR,             -- CHANGED: renamed key and variable
            ''schema_name'',         SCHEMA_NAME,
            ''table_name'',          TABLE_NAME,
            ''rows_loaded'',         0,
            ''files_loaded'',        0,
            ''error_type'',          ''UNEXPECTED_ERROR'',                        -- CHANGED: mapped to UNEXPECTED_ERROR
            ''message'',             ''No headers could be extracted from source file: '' || v_full_stage_path,
            ''run_id'',              v_run_id,
            ''pipeline_name'',       PIPELINE_NAME,
            ''execution_time_ms'',   DATEDIFF(''millisecond'', v_started_at, CURRENT_TIMESTAMP())
        )::VARCHAR;
    END IF;


    /* ======================================================================
       STEP 7: BUILD COLUMN LISTS - METADATA FIRST, THEN CSV
       ====================================================================== */

    /* STEP 7A: BUILD METADATA COLUMN LISTS */
    v_metadata_create_list :=
        ''_source_file_name        VARCHAR(500)''
        || '', _source_file_type        VARCHAR(100)''
        || '', _source_file_path        VARCHAR(1000)''
        || '', _azure_load_date         TIMESTAMP_NTZ''
        || '', _taskflow_run_id         VARCHAR(255)''
        || '', _file_ingest_date        TIMESTAMP_NTZ''
        || '', _deal_name               VARCHAR''
        || '', _deal_number             NUMBER(38,0)''
        || '', _purchase_number         NUMBER(38,0)''
        || '', _subpool_number          NUMBER(38,0)''
        || '', _sales_tape_type         VARCHAR''
        || '', _snapshot_date           VARCHAR''
        || '', _asset_group             VARCHAR''
        || '', _destination_file_id     NUMBER(38,0)'';                          -- CHANGED: renamed from _file_transfer_id

    v_metadata_copy_list :=
        ''_source_file_name''
        || '', _source_file_type''
        || '', _source_file_path''
        || '', _azure_load_date''
        || '', _taskflow_run_id''
        || '', _file_ingest_date''
        || '', _deal_name''
        || '', _deal_number''
        || '', _purchase_number''
        || '', _subpool_number''
        || '', _sales_tape_type''
        || '', _snapshot_date''
        || '', _asset_group''
        || '', _destination_file_id'';                                           -- CHANGED: renamed from _file_transfer_id

    v_metadata_select_list :=
        -- _source_file_name: use v_original_file_name for deduplication
        '''''''' || REPLACE(v_original_file_name,  '''''''', '''''''''''') || ''''''::VARCHAR''
        -- _source_file_type
        || '', '''''' || REPLACE(SOURCE_FILE_TYPE,   '''''''', '''''''''''') || ''''''::VARCHAR''
        -- _source_file_path: use v_original_file_path
        || '', '''''' || REPLACE(v_original_file_path, '''''''', '''''''''''') || ''''''::VARCHAR''
        || '', '' || CASE
                       WHEN v_azure_load_date IS NOT NULL
                       THEN '''''''' || v_azure_load_date::VARCHAR || ''''''::TIMESTAMP_NTZ''
                       ELSE ''NULL::TIMESTAMP_NTZ''
                   END
        || '', '''''' || REPLACE(TASKFLOW_ID,        '''''''', '''''''''''') || ''''''::VARCHAR''
        || '', CURRENT_TIMESTAMP()::TIMESTAMP_NTZ''
        || '', '' || CASE WHEN v_deal_name       IS NOT NULL THEN '''''''' || REPLACE(v_deal_name,       '''''''', '''''''''''') || '''''''' ELSE ''NULL'' END || ''::VARCHAR''
        || '', '' || CASE WHEN v_deal_number_str IS NOT NULL THEN v_deal_number_str ELSE ''NULL'' END || ''::NUMBER(38,0)''
        || '', '' || CASE WHEN v_purchase_number IS NOT NULL THEN '''''''' || REPLACE(v_purchase_number, '''''''', '''''''''''') || '''''''' ELSE ''NULL'' END || ''::NUMBER(38,0)''
        || '', '' || CASE WHEN v_subpool_number  IS NOT NULL THEN '''''''' || REPLACE(v_subpool_number,  '''''''', '''''''''''') || '''''''' ELSE ''NULL'' END || ''::NUMBER(38,0)''
        || '', '' || CASE WHEN v_sales_tape_type IS NOT NULL THEN '''''''' || REPLACE(v_sales_tape_type, '''''''', '''''''''''') || '''''''' ELSE ''NULL'' END || ''::VARCHAR''
        || '', '' || CASE WHEN v_snapshot_date IS NOT NULL THEN '''''''' || REPLACE(v_snapshot_date, '''''''', '''''''''''') || '''''''' ELSE ''NULL'' END || ''::VARCHAR''
        || '', '' || CASE WHEN v_asset_group IS NOT NULL THEN '''''''' || REPLACE(v_asset_group, '''''''', '''''''''''') || '''''''' ELSE ''NULL'' END || ''::VARCHAR''
        || '', '' || v_destination_file_id::VARCHAR || ''::NUMBER(38,0)'';       -- CHANGED: renamed from v_file_transfer_id

    /* STEP 7B: BUILD CSV COLUMN LISTS */
    FOR i IN 0 TO v_col_count - 1 DO
        v_sf_name := v_headers[i]:sf_name::VARCHAR;

        IF (i > 0) THEN
            v_csv_create_list  := v_csv_create_list  || '', '';
            v_csv_copy_list    := v_csv_copy_list    || '', '';
            v_csv_select_list  := v_csv_select_list  || '', '';
        END IF;

        v_csv_create_list  := v_csv_create_list  || v_sf_name || '' VARCHAR'';
        v_csv_copy_list    := v_csv_copy_list    || v_sf_name;
        v_csv_select_list  := v_csv_select_list  || ''$'' || (i + 1)::VARCHAR || ''::VARCHAR'';
    END FOR;

    /* STEP 7C: COMBINE METADATA + CSV */
    LET v_create_col_list  VARCHAR := v_metadata_create_list || '', '' || v_csv_create_list;
    LET v_copy_col_list    VARCHAR := v_metadata_copy_list   || '', '' || v_csv_copy_list;
    LET v_copy_select_list VARCHAR := v_metadata_select_list || '', '' || v_csv_select_list;

    /* STEP 7D: CREATE OR ALTER TABLE */
    IF (v_table_exists = 0) THEN
        EXECUTE IMMEDIATE
            ''CREATE TABLE '' || v_full_table_name
            || '' ('' || v_create_col_list || '')'';
    ELSE
        LET rs7 RESULTSET := (EXECUTE IMMEDIATE
            ''SELECT ARRAY_AGG(UPPER(COLUMN_NAME))
             FROM INFORMATION_SCHEMA.COLUMNS
             WHERE TABLE_SCHEMA = UPPER('''''' || SCHEMA_NAME || '''''')
               AND TABLE_NAME   = UPPER('''''' || TABLE_NAME  || '''''')'');
        LET c7 CURSOR FOR rs7;
        OPEN c7;
        FETCH c7 INTO v_existing_cols;
        CLOSE c7;

        FOR i IN 0 TO v_col_count - 1 DO
            v_sf_name := v_headers[i]:sf_name::VARCHAR;
            IF (NOT ARRAY_CONTAINS(UPPER(v_sf_name)::VARIANT, v_existing_cols)) THEN
                EXECUTE IMMEDIATE
                    ''ALTER TABLE '' || v_full_table_name
                    || '' ADD COLUMN IF NOT EXISTS '' || v_sf_name || '' VARCHAR'';
            END IF;
        END FOR;

        /* Guarantee all metadata columns exist */
        EXECUTE IMMEDIATE ''ALTER TABLE '' || v_full_table_name || '' ADD COLUMN IF NOT EXISTS _source_file_name        VARCHAR(500)'';
        EXECUTE IMMEDIATE ''ALTER TABLE '' || v_full_table_name || '' ADD COLUMN IF NOT EXISTS _source_file_type        VARCHAR(100)'';
        EXECUTE IMMEDIATE ''ALTER TABLE '' || v_full_table_name || '' ADD COLUMN IF NOT EXISTS _source_file_path        VARCHAR(1000)'';
        EXECUTE IMMEDIATE ''ALTER TABLE '' || v_full_table_name || '' ADD COLUMN IF NOT EXISTS _azure_load_date         TIMESTAMP_NTZ'';
        EXECUTE IMMEDIATE ''ALTER TABLE '' || v_full_table_name || '' ADD COLUMN IF NOT EXISTS _taskflow_run_id         VARCHAR(255)'';
        EXECUTE IMMEDIATE ''ALTER TABLE '' || v_full_table_name || '' ADD COLUMN IF NOT EXISTS _file_ingest_date        TIMESTAMP_NTZ'';
        EXECUTE IMMEDIATE ''ALTER TABLE '' || v_full_table_name || '' ADD COLUMN IF NOT EXISTS _deal_name               VARCHAR'';
        EXECUTE IMMEDIATE ''ALTER TABLE '' || v_full_table_name || '' ADD COLUMN IF NOT EXISTS _deal_number             NUMBER(38,0)'';
        EXECUTE IMMEDIATE ''ALTER TABLE '' || v_full_table_name || '' ADD COLUMN IF NOT EXISTS _purchase_number         NUMBER(38,0)'';
        EXECUTE IMMEDIATE ''ALTER TABLE '' || v_full_table_name || '' ADD COLUMN IF NOT EXISTS _subpool_number          NUMBER(38,0)'';
        EXECUTE IMMEDIATE ''ALTER TABLE '' || v_full_table_name || '' ADD COLUMN IF NOT EXISTS _sales_tape_type         VARCHAR'';
        EXECUTE IMMEDIATE ''ALTER TABLE '' || v_full_table_name || '' ADD COLUMN IF NOT EXISTS _snapshot_date           VARCHAR'';
        EXECUTE IMMEDIATE ''ALTER TABLE '' || v_full_table_name || '' ADD COLUMN IF NOT EXISTS _asset_group             VARCHAR'';
        EXECUTE IMMEDIATE ''ALTER TABLE '' || v_full_table_name || '' ADD COLUMN IF NOT EXISTS _destination_file_id     NUMBER(38,0)'';  -- CHANGED: renamed from _file_transfer_id
    END IF;


    /* ======================================================================
       STEP 8: CREATE TEMPORARY TABLE + LOAD FROM CSV VIA COPY INTO
       ====================================================================== */
    EXECUTE IMMEDIATE
        ''CREATE OR REPLACE TEMPORARY TABLE '' || v_temp_table_name
        || '' ('' || v_create_col_list || '')'';

    EXECUTE IMMEDIATE
        ''COPY INTO '' || v_temp_table_name || '' ('' || v_copy_col_list || '')
         FROM (
             SELECT '' || v_metadata_select_list || '', '' || v_csv_select_list || ''
             FROM   '''''' || v_full_stage_path  || ''''''
         )
         FILE_FORMAT = (FORMAT_NAME = '''''' || FILE_FORMAT_NAME || '''''')
         ON_ERROR    = CONTINUE
         FORCE       = TRUE'';


    /* ======================================================================
       STEP 9: CAPTURE ROW COUNTS + VALIDATE ERRORS
       ====================================================================== */
    LET rs9a RESULTSET := (EXECUTE IMMEDIATE
        ''SELECT COUNT(*) FROM '' || v_temp_table_name);
    LET c9a CURSOR FOR rs9a;
    OPEN c9a;
    FETCH c9a INTO v_rows_loaded;
    CLOSE c9a;

    BEGIN
        LET rs9b RESULTSET := (EXECUTE IMMEDIATE
            ''SELECT COUNT(*)
             FROM TABLE(VALIDATE('' || v_temp_table_name || '', JOB_ID => ''''_last''''))'');
        LET c9b CURSOR FOR rs9b;
        OPEN c9b;
        FETCH c9b INTO v_rows_errors;
        CLOSE c9b;
    EXCEPTION
        WHEN OTHER THEN
            v_rows_errors := 0;
    END;


    /* ======================================================================
       STEP 10: ATOMIC DELETE + INSERT (Deduplication Fix Applied)
       Delete on v_original_file_name (not v_file_name_only) to match insert
       ====================================================================== */
    v_status := CASE WHEN v_rows_errors > 0 THEN ''SUCCESS_WITH_ERRORS'' ELSE ''SUCCESS'' END;

    LET rs10a RESULTSET := (EXECUTE IMMEDIATE
        ''SELECT COUNT(*)
         FROM '' || v_full_table_name
        || '' WHERE _source_file_name = '''''' || REPLACE(v_original_file_name, '''''''', '''''''''''') || '''''''');
    LET c10a CURSOR FOR rs10a;
    OPEN c10a;
    FETCH c10a INTO v_rows_deleted;
    CLOSE c10a;

    BEGIN TRANSACTION;

        /* FIX: Delete on v_original_file_name instead of v_file_name_only */
        EXECUTE IMMEDIATE
            ''DELETE FROM '' || v_full_table_name
            || '' WHERE _source_file_name = '''''' || REPLACE(v_original_file_name, '''''''', '''''''''''') || '''''''';

        EXECUTE IMMEDIATE
            ''INSERT INTO '' || v_full_table_name || '' ('' || v_copy_col_list || '')
             SELECT '' || v_copy_col_list || ''
             FROM   '' || v_temp_table_name;

    COMMIT;

    EXECUTE IMMEDIATE ''DROP TABLE IF EXISTS '' || v_temp_table_name;


    /* ======================================================================
       STEP 11: RECORD AUDIT LOG + RETURN RESULT JSON
       ====================================================================== */
    v_ended_at := CURRENT_TIMESTAMP();
    v_duration := DATEDIFF(''second'', v_started_at, v_ended_at);

    INSERT INTO ORCHESTRATION.AUDIT.PIPELINE_RUN_LOG (
        RUN_ID,
        LAYER,
        PROCEDURE_NAME,
        SOURCE_OBJECT,
        TARGET_OBJECT,
        FILE_NAME,
        ROWS_LOADED,
        ROWS_ERRORS,
        STATUS,
        ERROR_MESSAGE,
        TASKFLOW_RUN_ID,
        SOURCE_FILE_TYPE,
        STARTED_AT,
        ENDED_AT,
        DURATION_SECONDS,
        PIPELINE_NAME
    )
    VALUES (
        :v_run_id,
        ''RAW'',
        ''PRECLOSE_LOAD_ADLS_TO_RAW'',
        :v_full_stage_path,
        ''RAW.'' || :v_full_table_name,
        :v_original_file_name,
        :v_rows_loaded,
        :v_rows_errors,
        :v_status,
        NULL,
        :TASKFLOW_ID,
        :SOURCE_FILE_TYPE,
        :v_started_at,
        :v_ended_at,
        :v_duration,
        :PIPELINE_NAME
    );

    RETURN OBJECT_CONSTRUCT_KEEP_NULL(                                           -- CHANGED: standardized return
        ''status'',              v_status,
        ''destination_file_id'', :v_destination_file_id::VARCHAR,                -- CHANGED: renamed key and variable
        ''schema_name'',         SCHEMA_NAME,
        ''table_name'',          TABLE_NAME,
        ''rows_loaded'',         v_rows_loaded,
        ''files_loaded'',        1,                                              -- CHANGED: added files_loaded
        ''error_type'',          NULL::VARCHAR,                                  -- CHANGED: added error_type (null on success)
        ''message'',             ''Loaded '' || v_rows_loaded || '' rows from '' || v_original_file_name || '' into RAW.'' || v_full_table_name || CASE WHEN v_rows_errors > 0 THEN '' ('' || v_rows_errors || '' rows with errors)'' ELSE '''' END,  -- CHANGED: added descriptive message
        ''run_id'',              v_run_id,
        ''pipeline_name'',       PIPELINE_NAME,
        ''execution_time_ms'',   DATEDIFF(''millisecond'', v_started_at, v_ended_at)  -- CHANGED: added execution_time_ms
    )::VARCHAR;


/* ======================================================================
   EXCEPTION HANDLERS
   ====================================================================== */

EXCEPTION

    WHEN STATEMENT_ERROR THEN
        ROLLBACK;
        v_ended_at := CURRENT_TIMESTAMP();
        v_duration := DATEDIFF(''second'', v_started_at, v_ended_at);

        INSERT INTO ORCHESTRATION.AUDIT.PIPELINE_RUN_LOG (
            RUN_ID, LAYER, PROCEDURE_NAME,
            SOURCE_OBJECT, TARGET_OBJECT, FILE_NAME,
            STATUS, ERROR_MESSAGE,
            TASKFLOW_RUN_ID, SOURCE_FILE_TYPE,
            STARTED_AT, ENDED_AT, DURATION_SECONDS,
            PIPELINE_NAME
        )
        VALUES (
            :v_run_id, ''RAW'', ''PRECLOSE_LOAD_ADLS_TO_RAW'',
            :v_full_stage_path, ''RAW.'' || :v_full_table_name, :v_original_file_name,
            ''ERROR'', :SQLCODE || '': '' || :SQLSTATE || '': '' || :SQLERRM,
            :TASKFLOW_ID, :SOURCE_FILE_TYPE,
            :v_started_at, :v_ended_at, :v_duration,
            :PIPELINE_NAME
        );

        RETURN OBJECT_CONSTRUCT_KEEP_NULL(                                       -- CHANGED: standardized return
            ''status'',              ''ERROR'',
            ''destination_file_id'', :v_destination_file_id::VARCHAR,             -- CHANGED: renamed key and variable
            ''schema_name'',         COALESCE(SCHEMA_NAME, ''UNKNOWN''),
            ''table_name'',          COALESCE(TABLE_NAME, ''UNKNOWN''),
            ''rows_loaded'',         0,
            ''files_loaded'',        0,
            ''error_type'',          ''UNEXPECTED_ERROR'',                        -- CHANGED: mapped to UNEXPECTED_ERROR
            ''message'',             ''STATEMENT_ERROR ['' || :SQLCODE || ''/'' || :SQLSTATE || '']: '' || :SQLERRM,  -- CHANGED: descriptive message
            ''run_id'',              v_run_id,
            ''pipeline_name'',       COALESCE(PIPELINE_NAME, ''UNKNOWN''),
            ''execution_time_ms'',   DATEDIFF(''millisecond'', v_started_at, v_ended_at)  -- CHANGED: added execution_time_ms
        )::VARCHAR;


    WHEN EXPRESSION_ERROR THEN
        ROLLBACK;
        v_ended_at := CURRENT_TIMESTAMP();
        v_duration := DATEDIFF(''second'', v_started_at, v_ended_at);

        INSERT INTO ORCHESTRATION.AUDIT.PIPELINE_RUN_LOG (
            RUN_ID, LAYER, PROCEDURE_NAME,
            SOURCE_OBJECT, TARGET_OBJECT, FILE_NAME,
            STATUS, ERROR_MESSAGE,
            TASKFLOW_RUN_ID, SOURCE_FILE_TYPE,
            STARTED_AT, ENDED_AT, DURATION_SECONDS,
            PIPELINE_NAME
        )
        VALUES (
            :v_run_id, ''RAW'', ''PRECLOSE_LOAD_ADLS_TO_RAW'',
            :v_full_stage_path, ''RAW.'' || :v_full_table_name, :v_original_file_name,
            ''ERROR'', :SQLCODE || '': '' || :SQLSTATE || '': '' || :SQLERRM,
            :TASKFLOW_ID, :SOURCE_FILE_TYPE,
            :v_started_at, :v_ended_at, :v_duration,
            :PIPELINE_NAME
        );

        RETURN OBJECT_CONSTRUCT_KEEP_NULL(                                       -- CHANGED: standardized return
            ''status'',              ''ERROR'',
            ''destination_file_id'', :v_destination_file_id::VARCHAR,             -- CHANGED: renamed key and variable
            ''schema_name'',         COALESCE(SCHEMA_NAME, ''UNKNOWN''),
            ''table_name'',          COALESCE(TABLE_NAME, ''UNKNOWN''),
            ''rows_loaded'',         0,
            ''files_loaded'',        0,
            ''error_type'',          ''UNEXPECTED_ERROR'',                        -- CHANGED: mapped to UNEXPECTED_ERROR
            ''message'',             ''EXPRESSION_ERROR ['' || :SQLCODE || ''/'' || :SQLSTATE || '']: '' || :SQLERRM,  -- CHANGED: descriptive message
            ''run_id'',              v_run_id,
            ''pipeline_name'',       COALESCE(PIPELINE_NAME, ''UNKNOWN''),
            ''execution_time_ms'',   DATEDIFF(''millisecond'', v_started_at, v_ended_at)  -- CHANGED: added execution_time_ms
        )::VARCHAR;


    WHEN OTHER THEN
        ROLLBACK;
        v_ended_at := CURRENT_TIMESTAMP();
        v_duration := DATEDIFF(''second'', v_started_at, v_ended_at);

        INSERT INTO ORCHESTRATION.AUDIT.PIPELINE_RUN_LOG (
            RUN_ID, LAYER, PROCEDURE_NAME,
            SOURCE_OBJECT, TARGET_OBJECT, FILE_NAME,
            STATUS, ERROR_MESSAGE,
            TASKFLOW_RUN_ID, SOURCE_FILE_TYPE,
            STARTED_AT, ENDED_AT, DURATION_SECONDS,
            PIPELINE_NAME
        )
        VALUES (
            :v_run_id, ''RAW'', ''PRECLOSE_LOAD_ADLS_TO_RAW'',
            :v_full_stage_path, ''RAW.'' || :v_full_table_name, :v_original_file_name,
            ''ERROR'', :SQLCODE || '': '' || :SQLSTATE || '': '' || :SQLERRM,
            :TASKFLOW_ID, :SOURCE_FILE_TYPE,
            :v_started_at, :v_ended_at, :v_duration,
            :PIPELINE_NAME
        );

        RETURN OBJECT_CONSTRUCT_KEEP_NULL(                                       -- CHANGED: standardized return
            ''status'',              ''ERROR'',
            ''destination_file_id'', :v_destination_file_id::VARCHAR,             -- CHANGED: renamed key and variable
            ''schema_name'',         COALESCE(SCHEMA_NAME, ''UNKNOWN''),
            ''table_name'',          COALESCE(TABLE_NAME, ''UNKNOWN''),
            ''rows_loaded'',         0,
            ''files_loaded'',        0,
            ''error_type'',          ''UNEXPECTED_ERROR'',                        -- CHANGED: mapped to UNEXPECTED_ERROR
            ''message'',             ''UNEXPECTED_ERROR ['' || :SQLCODE || ''/'' || :SQLSTATE || '']: '' || :SQLERRM,  -- CHANGED: descriptive message
            ''run_id'',              v_run_id,
            ''pipeline_name'',       COALESCE(PIPELINE_NAME, ''UNKNOWN''),
            ''execution_time_ms'',   DATEDIFF(''millisecond'', v_started_at, v_ended_at)  -- CHANGED: added execution_time_ms
        )::VARCHAR;

END;
';
