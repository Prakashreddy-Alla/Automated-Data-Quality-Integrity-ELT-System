CREATE OR REPLACE PROCEDURE PRC_LOAD_TARGET (
    p_rows_merged OUT NUMBER
) 
IS
BEGIN
    -- The MERGE statement:
    -- 1. Matches records based on CUSTOMER_ID.
    -- 2. If a match is found (WHEN MATCHED), it updates non-key fields.
    -- 3. If no match is found (WHEN NOT MATCHED), it inserts the new record.
    MERGE INTO T_TARGET_MASTER tgt
    USING (
        -- Select only VALIDATED records from the staging table
        SELECT 
            TO_NUMBER(CUSTOMER_ID_RAW) AS CUSTOMER_ID, 
            FIRST_NAME_RAW AS FIRST_NAME, 
            LAST_NAME_RAW AS LAST_NAME,
            EMAIL_RAW AS EMAIL,
            TO_DATE(JOIN_DATE_RAW, 'YYYY-MM-DD') AS JOIN_DATE,
            STATUS_CODE_RAW AS STATUS_CODE
        FROM 
            T_STAGING_RAW
        WHERE 
            STATUS_CODE_RAW <> 'FAILED_VALIDATION' -- Skip failed records
    ) src
    ON (tgt.CUSTOMER_ID = src.CUSTOMER_ID)
    
    WHEN MATCHED THEN
        -- Update existing customer details
        UPDATE SET
            tgt.FIRST_NAME = src.FIRST_NAME,
            tgt.LAST_NAME = src.LAST_NAME,
            tgt.EMAIL = src.EMAIL,
            tgt.STATUS_CODE = src.STATUS_CODE,
            tgt.LAST_UPDATE_DT = SYSDATE
            
    WHEN NOT MATCHED THEN
        -- Insert new customer record
        INSERT (CUSTOMER_ID, FIRST_NAME, LAST_NAME, EMAIL, JOIN_DATE, STATUS_CODE)
        VALUES (src.CUSTOMER_ID, src.FIRST_NAME, src.LAST_NAME, src.EMAIL, src.JOIN_DATE, src.STATUS_CODE);
        
    -- Capture the total rows processed by the MERGE operation
    p_rows_merged := SQL%ROWCOUNT;
    
    COMMIT;
    
EXCEPTION
    WHEN OTHERS THEN
        -- Critical error logging if MERGE itself fails (e.g., unexpected unique constraint violation)
        DBMS_OUTPUT.PUT_LINE('FATAL ERROR DURING MERGE: ' || SQLERRM);
        p_rows_merged := 0;
        ROLLBACK;
        RAISE; -- Re-raise the exception to signal failure
        
END PRC_LOAD_TARGET;
/