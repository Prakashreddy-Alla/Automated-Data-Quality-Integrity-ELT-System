SET SERVEROUTPUT ON SIZE UNLIMITED;

-- Start of the Anonymous PL/SQL Block
DECLARE
    -- Variable Declarations must be inside the DECLARE section
    V_ROWS_MERGED NUMBER;
    V_VALIDATION_START_TIME TIMESTAMP;
    V_VALIDATION_END_TIME TIMESTAMP;
    V_LOAD_START_TIME TIMESTAMP;
    V_LOAD_END_TIME TIMESTAMP;

BEGIN
    -- STEP 0: Clean-up (Pre-run Preparation)
    DBMS_OUTPUT.PUT_LINE('--- STARTING DATA PIPELINE RUN ---');
    
    -- SQL commands are valid here (inside the BEGIN...END block)
    EXECUTE IMMEDIATE 'TRUNCATE TABLE T_STAGING_RAW'; -- Use EXECUTE IMMEDIATE for DDL inside PL/SQL
    EXECUTE IMMEDIATE 'TRUNCATE TABLE T_ERROR_LOG';   -- Use EXECUTE IMMEDIATE for DDL inside PL/SQL
    DBMS_OUTPUT.PUT_LINE('Staging and Error Log tables truncated.');

    -- STEP 1: Ingestion (Simulate a data load)
    INSERT INTO T_STAGING_RAW (CUSTOMER_ID_RAW, FIRST_NAME_RAW, LAST_NAME_RAW, EMAIL_RAW, JOIN_DATE_RAW, STATUS_CODE_RAW)
    VALUES ('1001', 'Alice', 'Smith', 'alice@corp.com', '2024-05-15', 'ACTIVE');
    
    INSERT INTO T_STAGING_RAW (CUSTOMER_ID_RAW, FIRST_NAME_RAW, LAST_NAME_RAW, EMAIL_RAW, JOIN_DATE_RAW, STATUS_CODE_RAW)
    VALUES ('1003', 'Charlie', 'Brown', NULL, '01/01/2024', 'ACTIVE'); -- BAD RECORD: Invalid Date, Null Email
    
    INSERT INTO T_STAGING_RAW (CUSTOMER_ID_RAW, FIRST_NAME_RAW, LAST_NAME_RAW, EMAIL_RAW, JOIN_DATE_RAW, STATUS_CODE_RAW)
    VALUES ('1004', 'David', 'Evans', 'david@corp.com', '2024-08-20', 'ACTIVE');
    
    COMMIT;
    DBMS_OUTPUT.PUT_LINE(SQL%ROWCOUNT || ' records loaded into T_STAGING_RAW.');
    
    -- STEP 2: Validation
    V_VALIDATION_START_TIME := SYSTIMESTAMP;
    PKG_DATA_VALIDATOR.PRC_VALIDATE_STAGING;
    V_VALIDATION_END_TIME := SYSTIMESTAMP;
    DBMS_OUTPUT.PUT_LINE('Data Validation Complete.');

    -- STEP 3: Loading (MERGE Operation)
    V_LOAD_START_TIME := SYSTIMESTAMP;
    PRC_LOAD_TARGET(p_rows_merged => V_ROWS_MERGED);
    V_LOAD_END_TIME := SYSTIMESTAMP;
    DBMS_OUTPUT.PUT_LINE('Target Loading (MERGE) Complete.');

    -- STEP 4: Reporting
    -- Step 4: Final Reporting and Logging Check
    DBMS_OUTPUT.PUT_LINE('--- RUN SUMMARY ---');
    
    -- Count of records that failed validation
    SELECT COUNT(*) INTO V_ROWS_MERGED FROM T_ERROR_LOG;
    DBMS_OUTPUT.PUT_LINE('Total Validation Errors Logged: ' || V_ROWS_MERGED);
    
    -- Count of final loaded records in the target
    SELECT COUNT(*) INTO V_ROWS_MERGED FROM T_TARGET_MASTER;
    DBMS_OUTPUT.PUT_LINE('Total Records in T_TARGET_MASTER: ' || V_ROWS_MERGED);
    
    -- Calculate and report processing time
    DBMS_OUTPUT.PUT_LINE('Validation Duration: ' || (V_VALIDATION_END_TIME - V_VALIDATION_START_TIME));
    DBMS_OUTPUT.PUT_LINE('Load Duration: ' || (V_LOAD_END_TIME - V_LOAD_START_TIME));
    
    DBMS_OUTPUT.PUT_LINE('--- PIPELINE SUCCESSFUL ---');

EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('*** PIPELINE FAILED: ' || SQLERRM);
        ROLLBACK;
        RAISE; -- Re-raise the exception to terminate the block
END;
/
