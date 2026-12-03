USE DATABASE ORCHESTRATION;
 
-- Create/verify comma-delimited CSV file format (shared across all domains)
CREATE OR REPLACE FILE FORMAT ORCHESTRATION.PUBLIC.COMMA_DELIMITED_FMT
    TYPE = 'CSV'
    FIELD_DELIMITER = ','
    SKIP_HEADER = 1
    FIELD_OPTIONALLY_ENCLOSED_BY = '"'
    NULL_IF = ('NULL', 'null', '')
    EMPTY_FIELD_AS_NULL = TRUE
    COMPRESSION = 'AUTO';
 
-- Note: SP will auto-create target schema in RAW database
-- No need to pre-create test schema
 