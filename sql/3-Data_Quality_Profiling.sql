/*
  SCRIPT OBJECTIVE: 01_Data_Validation_and_Enforcement.sql

  Phase 1: Initial Data Quality Assessment (Profiling) and Policy Enforcement (Cleaning).

  CRITICAL KEY DATA ELEMENTS (KDEs) IN FOCUS:
    - Integrity (PK): transaction_id
    - Security/Privacy: customer_id, location, customer_age, ip_address
    - Risk/Completeness: purchase_amount, payment_method, device_type
    - Temporal/Target: transaction_date, transaction_time, fraud_flag

  Focus: Completeness, Uniqueness, Validity, and Consistency of Critical KDEs for Fraud Analysis.
*/

-- 1. KDQI: Completeness Profiling
--    Measure the baseline quality of all Key Data Elements (KDEs) by counting NULLs
--    and logical null values ('None') in a single consolidated query.
SELECT 
    COUNT(transaction_id) AS Total_Records,
    
    -- Integrity/PK Check
    SUM(CASE WHEN transaction_id IS NULL THEN 1 ELSE 0 END) AS Nulls_transaction_id,
    
    -- Risk/Demographic Fields
    SUM(CASE WHEN customer_id IS NULL THEN 1 ELSE 0 END) AS Nulls_customer_id,
    SUM(CASE WHEN customer_age IS NULL THEN 1 ELSE 0 END) AS Nulls_customer_age,
    SUM(CASE WHEN location IS NULL THEN 1 ELSE 0 END) AS Nulls_location,
    SUM(CASE WHEN ip_address IS NULL THEN 1 ELSE 0 END) AS Nulls_ip_address,
    
    -- Transactional/Time Fields
    SUM(CASE WHEN transaction_date IS NULL THEN 1 ELSE 0 END) AS Nulls_transaction_date,
    SUM(CASE WHEN transaction_time IS NULL THEN 1 ELSE 0 END) AS Nulls_transaction_time,
    SUM(CASE WHEN purchase_amount IS NULL THEN 1 ELSE 0 END) AS Nulls_purchase_amount,
    
    -- Logical + Real Nulls Check (Governance Enforcement)
    SUM(CASE WHEN payment_method IS NULL OR payment_method = 'None' THEN 1 ELSE 0 END) AS Nulls_payment_method_Total,
    SUM(CASE WHEN device_type IS NULL THEN 1 ELSE 0 END) AS Nulls_device_type, 
    
    -- Target Variable
    SUM(CASE WHEN fraud_flag IS NULL THEN 1 ELSE 0 END) AS Nulls_fraud_flag
FROM 
    transactions;

/*
  AUDIT RESULT: 1.1 Completeness Baseline (Before Enforcement)

  "total_records","nulls_transaction_id","nulls_customer_id","nulls_customer_age","nulls_location","nulls_ip_address","nulls_transaction_date","nulls_transaction_time","nulls_purchase_amount","nulls_payment_method_total","nulls_device_type","nulls_fraud_flag"
  "2133","0","0","106","0","0","0","0","0","106","0","0"
  
  Key Finding: 106 missing records in both customer_age and payment_method.
*/

-- 2. KDQI: Uniqueness Check (Primary Key Integrity)
--    CRITICAL: Count duplicate occurrences of the 'transaction_id' (PK) to verify 
--    the structural integrity of the dataset. Target goal is 0 duplicates.
SELECT
    -- Count the total number of rows that are duplicates (i.e., the excess rows).
    COALESCE(SUM(T.Duplicate_Count), 0) AS Total_Duplicate_Records_Count
FROM
    (
        -- Subquery: Finds all transaction_ids that have duplicates and counts the excess.
        SELECT
            COUNT(transaction_id) - 1 AS Duplicate_Count -- Subtract 1 to get ONLY the excess records
        FROM
            transactions
        GROUP BY
            transaction_id
        HAVING
            COUNT(transaction_id) > 1
    ) AS T;

/*
  AUDIT RESULT: 2.1 Uniqueness Baseline (Before Enforcement)
  
  "total_duplicate_records_count"
  "0"

  Key Finding: The structural integrity is 100% compliant. No duplicate 'transaction_id' records were found, meeting the policy goal.
*/

-- 3. KDQI: Range Check (Numerical/Temporal Validity)
--    Identify records where numerical data falls outside logical business ranges
--    (e.g., purchase_amount < 0, customer_age < 18 or > 100, future dates/times).
SELECT
    -- 1. Validez de Monto (Debe ser > 0)
    SUM(CASE WHEN purchase_amount <= 0 THEN 1 ELSE 0 END) AS Invalid_Purchase_Amount,
    
    -- 2. Validez de Edad (Rango Lógico de Clientes)
    SUM(CASE WHEN customer_age < 18 OR customer_age > 100 THEN 1 ELSE 0 END) AS Invalid_Customer_Age_Range,
    
    -- 3. Validez de Fecha (Rango Histórico)
    SUM(CASE WHEN transaction_date < '2025-01-01' THEN 1 ELSE 0 END) AS Invalid_Historical_Date,
    
    -- 4. Validez de Fecha (Fecha Futura - CRÍTICO)
    SUM(CASE WHEN transaction_date > CURRENT_DATE THEN 1 ELSE 0 END) AS Future_Transaction_Date
FROM
    transactions;

/*
  AUDIT RESULT: 3.1 Validity Baseline (Range Check)
  
  "invalid_purchase_amount","invalid_customer_age_range","invalid_historical_date","future_transaction_date"
  "0","0","0","0"

  Key Finding: The dataset shows 100% compliance with defined business and temporal validity rules. No transactions had amounts <= 0, ages were within the logical range (18-100), and no records were found outside the accepted date range (2025) or set in the future.
*/


-- 4. KDQI: Categorical Coherence Check (Consistency/Domain Validity)
--    Identify the distinct count of categorical values (e.g., payment_method, device_type)
--    to detect inconsistencies (case sensitivity, typos).
--    Validate that the 'fraud_flag' (target variable) contains only TRUE/FALSE values.

    -- 4A. KDQI: Count of Records with NON-BOOLEAN/UNEXPECTED values in 'fraud_flag'.
    -- This query returns the single count of records that violate the TRUE/FALSE domain.
    SELECT
        SUM(CASE 
            WHEN fraud_flag IS NOT TRUE AND fraud_flag IS NOT FALSE THEN 1 
            ELSE 0 
        END) AS Invalid_Fraud_Flag_Count
    FROM 
        transactions;

    /*
  AUDIT RESULT: 4.1 Fraud Flag Domain Validity
  
  "invalid_fraud_flag_count"
  "0"

  Key Finding: The target variable ('fraud_flag') is 100% compliant with the boolean domain (TRUE/FALSE) and contains no NULLs or other invalid values.
*/

    -- 4B. PROFILE: List distinct values and count for 'payment_method' to check for typos/case sensitivity.
    SELECT
        payment_method,
        COUNT(*) AS Value_Count
    FROM
        transactions
    GROUP BY
        payment_method
    ORDER BY 
        Value_Count DESC;

/*
  AUDIT RESULT: 4.2 Payment Method Consistency Profile

  "payment_method","value_count"
  "Debit Card","522"
  "Gift Card","514"
  "Mobile Payment","500"
  "Credit Card","491"
  "None","106"

  Key Finding: The categorical values are clean and consistent (no mixed casing or obvious typos). 
  The only inconsistency is the **'None'** value (106 records), which aligns with the Completeness profile and must be addressed in the Policy Enforcement step (Paso 5) by converting it to SQL NULL.
*/


    -- 4C. PROFILE: List distinct values and count for 'device_type' to check for typos/case sensitivity.
    SELECT
        device_type,
        COUNT(device_type) AS Value_Count
    FROM
        transactions
    GROUP BY
        device_type
    ORDER BY 
        Value_Count DESC;

/*
  AUDIT RESULT: 4.3 Device Type Consistency Profile

  "device_type","value_count"
  "Tablet","553"
  "Desktop","536"
  "Laptop","525"
  "Mobile","519"

  Key Finding: The 'device_type' field shows excellent consistency. There are no mixed casing issues (e.g., 'mobile' vs 'Mobile') or unknown categories, confirming the field is ready for categorical analysis.
*/

    -- 4D. PROFILE: List distinct values and count for 'location' to check for spatial consistency (e.g., 'NY' vs 'New York').
    SELECT
        location,
        COUNT(location) AS Value_Count
    FROM
        transactions
    GROUP BY
        location
    ORDER BY 
        Value_Count DESC;


/*
  AUDIT RESULT: 4.4 Location Consistency Profile

  "location","value_count"
  "Sydney","128"
  "Zurich","121"
  "Shanghai","117"
  "Cannes","114"
  "Hong Kong","114"
  "Singapore","112"
  "Monte Carlo","112"
  "San Francisco","109"
  "London","108"
  "Rome","107"
  "Miami","105"
  "Los Angeles","105"
  "Milan","103"
  "Dubai","103"
  "Las Vegas","102"
  "Geneva","100"
  "Paris","97"
  "Tokyo","95"
  "New York","93"
  "Monaco","88"

  Key Finding: The 'location' field is highly consistent. The values represent known global cities and show no signs of mixed casing ('new york' vs 'New York') or abbreviations ('NY' vs 'New York'), which is critical for the later **Generalization** step (DMBOK-aligned security objective).
*/


-- 5. Data Governance Policy Enforcement (CRUD)
--    Execute UPDATE and DELETE statements to implement the defined quality rules:
--    A. Standardize logical nulls ('None') to standard NULL values.
--    B. Handle records missing Critical Data Integrity fields (e.g., customer_age).

--------------------------------------------------------------------------------
-- 5A. Policy Enforcement: Standardize Logical Nulls in payment_method
--------------------------------------------------------------------------------

-- Action: Convert the logical null value 'None' to a standard SQL NULL.
-- This cleans the 106 records identified in the profiling phase.
UPDATE transactions
SET payment_method = NULL 
WHERE payment_method = 'None';

/*
  AUDIT RESULT: 5.1 Payment Method Cleanup
  (Expected output: UPDATE 106)
  
  -- Check Query (Opcional): SELECT COUNT(*) FROM transactions WHERE payment_method = 'None';
  -- Expected Check Result: 0
*/

--------------------------------------------------------------------------------
-- 5B. Policy Enforcement: Handle Nulls in customer_age (Deletion)
--------------------------------------------------------------------------------

-- Policy: Delete the 106 records with NULL values in customer_age to ensure 
-- 100% completeness in critical fields for the remaining dataset.
DELETE FROM transactions 
WHERE customer_age IS NULL;

/*
  AUDIT RESULT: 5.2 Customer Age Null Deletion
  (Expected output: DELETE 106)
*/

--------------------------------------------------------------------------------
-- 5C. Final Check: Verify 100% Completeness after Enforcement
--------------------------------------------------------------------------------

-- Final Audit: Verify the final record count.
-- (Expected result: 2133 total records - 106 deleted records = 2027)
SELECT COUNT(*) AS Final_Record_Count FROM transactions;


