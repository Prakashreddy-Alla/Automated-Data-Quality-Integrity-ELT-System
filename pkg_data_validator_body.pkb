CREATE OR REPLACE PACKAGE BODY PKG_DATA_VALIDATOR AS


    -- Internal procedure to log a single error record
    PROCEDURE PRC_LOG_ERROR (
        p_row_id        IN NUMBER,
        p_error_code    IN NUMBER,
        p_error_msg     IN VARCHAR2,
        p_bad_value     IN VARCHAR2
    ) IS
    BEGIN
        INSERT INTO T_ERROR_LOG (
            TABLE_NAME, 
            SOURCE_ROW_ID, 
            ERROR_CODE, 
            ERROR_MESSAGE, 
            BAD_DATA_VALUE
        )
        VALUES (
            'T_STAGING_RAW', 
            p_row_id, 
            TO_CHAR(p_error_code), 
            p_error_msg, 
            p_bad_value
        );
    END PRC_LOG_ERROR;

    PROCEDURE PRC_VALIDATE_STAGING IS
        -- Cursor to fetch all rows from the staging table
        CURSOR C_STAGING IS
            SELECT RAW_ID, CUSTOMER_ID_RAW, FIRST_NAME_RAW, EMAIL_RAW, JOIN_DATE_RAW
            FROM T_STAGING_RAW;

        V_JOIN_DATE DATE; -- Variable to hold converted date
        V_IS_VALID BOOLEAN := TRUE;
    
    BEGIN
        FOR R_STAGING IN C_STAGING LOOP
            V_IS_VALID := TRUE;
            
            -- 1. Check for NULL First Name
            IF R_STAGING.FIRST_NAME_RAW IS NULL THEN
                PRC_LOG_ERROR(
                    R_STAGING.RAW_ID, 
                    E_NULL_FIRST_NAME, 
                    'First Name cannot be NULL.', 
                    R_STAGING.FIRST_NAME_RAW
                );
                V_IS_VALID := FALSE;
            END IF;

            -- 2. Check for NULL Email
            IF R_STAGING.EMAIL_RAW IS NULL THEN
                PRC_LOG_ERROR(
                    R_STAGING.RAW_ID, 
                    E_NULL_EMAIL, 
                    'Email address is mandatory.', 
                    R_STAGING.EMAIL_RAW
                );
                V_IS_VALID := FALSE;
            END IF;
            
            -- 3. Check for Invalid Date Format (Exception Handling Block)
            BEGIN
                V_JOIN_DATE := TO_DATE(R_STAGING.JOIN_DATE_RAW, 'YYYY-MM-DD');
            EXCEPTION
                WHEN OTHERS THEN
                    PRC_LOG_ERROR(
                        R_STAGING.RAW_ID, 
                        E_INVALID_JOIN_DATE, 
                        'Invalid Date Format: ' || SQLERRM, 
                        R_STAGING.JOIN_DATE_RAW
                    );
                    V_IS_VALID := FALSE;
            END;

            -- If the record failed ANY validation, we mark it as failed.
            -- A common ETL practice is to mark failed records so they are skipped by the loader.
            IF NOT V_IS_VALID THEN
                -- We can UPDATE the staging table here to exclude failed records from the next step
                UPDATE T_STAGING_RAW
                SET STATUS_CODE_RAW = 'FAILED_VALIDATION'
                WHERE RAW_ID = R_STAGING.RAW_ID;
            END IF;

        END LOOP;
        
        COMMIT; -- Commit the status updates and error log inserts
    
    END PRC_VALIDATE_STAGING;

END PKG_DATA_VALIDATOR;
/