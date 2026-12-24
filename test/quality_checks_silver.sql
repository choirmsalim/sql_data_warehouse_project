/*
===============================================================================
Quality Checks: Silver Tables
===============================================================================
Script Purpose:
    This script performs post-load data quality checks across the 'silver'
    layer to validate that ETL transformations from 'bronze' to 'silver' were
    applied correctly. It checks for data consistency, accuracy, completeness,
    and standardization, including:
    - Null or duplicate primary keys.
    - Unwanted leading/trailing spaces in string fields.
    - Data standardization and consistency across categorical fields.
    - Referential integrity (primary key to foreign key relationships).
    - Null or negative numeric values.
    - Invalid date ranges and chronological orders.
    - Business rule compliance between related sales fields.

Usage Notes:
    - Run these checks after completing the Silver Layer data load.
    - Investigate and resolve any discrepancies in the Silver ETL procedure,
      then re-run the checks until expectations are met.
    - In this Data Warehouse, 'n/a' is used as the default value for missing
      or unknown categorical values.

Business Rules (Sales Details):
    - 01. Total Sales = Quantity * Price.
    - 02. Negative values, '0', and NULLs are not allowed.
    - 03. If Sales is negative, '0', or NULL, derive it using Quantity * Price.
    - 04. If Price is '0' or NULL, calculate it using Sales / Quantity.
    - 05. If Price is negative, convert it to a positive value.
===============================================================================
*/

-- ====================================================================
-- Checking 'silver.crm_cust_info'
-- ====================================================================
-- Check For Nulls or Duplicates in Primary Key
-- Expectation: No Result
SELECT
    cst_id,
    COUNT(*) AS duplicate_count
FROM silver.crm_cust_info
GROUP BY cst_id
HAVING COUNT(*) > 1 OR cst_id IS NULL;

-- Check For Unwanted Spaces
-- Expectation: No Result
SELECT cst_firstname
FROM silver.crm_cust_info
WHERE cst_firstname != TRIM(cst_firstname);
SELECT cst_lastname
FROM silver.crm_cust_info
WHERE cst_lastname != TRIM(cst_lastname);

-- Data Standardization & Consistency
-- Expectation: Only standardized values 
-- (e.g., 'Single', 'Married', 'n/a' and 'Male', 'Female', 'n/a')
SELECT DISTINCT
    cst_marital_status
FROM silver.crm_cust_info;
SELECT DISTINCT
    cst_gndr
FROM silver.crm_cust_info;


-- ====================================================================
-- Checking 'silver.crm_prd_info'
-- ====================================================================
-- Check For Nulls or Duplicates in Primary Key
-- Expectation: No Result
SELECT
    prd_id,
    COUNT(*) AS duplicate_count
FROM silver.crm_prd_info
GROUP BY prd_id
HAVING COUNT(*) > 1 OR prd_id IS NULL;

-- Check For Unwanted Spaces
-- Expectation: No Result
SELECT prd_nm
FROM silver.crm_prd_info
WHERE prd_nm != TRIM(prd_nm);

-- Data Standardization & Consistency
-- Expectation: Only standardized product line labels 
-- (e.g., 'Mountain', 'Road', 'Touring', 'Other Sales', 'n/a')
SELECT DISTINCT
    prd_line
FROM silver.crm_prd_info;

-- Check Primary Key to Foreign Key (Category ID & Product Key)
-- Expectation: No Result for unmatched category IDs; review any unmatched product keys (may indicate unsold products)
-- Note: If 'cat_id' is already a separate column and 'prd_key' is already trimmed in your Silver table, use those columns directly.
SELECT
    prd_id,
    REPLACE(SUBSTRING(prd_key, 1, 5), '-', '_') AS cat_id,
    prd_key,
    prd_nm,
    prd_cost,
    prd_line,
    prd_start_dt,
    prd_end_dt
FROM silver.crm_prd_info
WHERE REPLACE(SUBSTRING(prd_key, 1, 5), '-', '_') NOT IN (
    SELECT DISTINCT id FROM silver.erp_px_cat_g1v2);
SELECT
    prd_id,
    REPLACE(SUBSTRING(prd_key, 1, 5), '-', '_') AS cat_id,
    SUBSTRING(prd_key, 7, LEN(prd_key)) AS new_prd_key,
    prd_key,
    prd_nm,
    prd_cost,
    prd_line,
    prd_start_dt,
    prd_end_dt
FROM silver.crm_prd_info
WHERE SUBSTRING(prd_key, 7, LEN(prd_key)) NOT IN (
    SELECT DISTINCT sls_prd_key FROM silver.crm_sales_details);

-- Check For Nulls or Negative Numbers
-- Expectation: No Result
SELECT
    prd_cost
FROM silver.crm_prd_info
WHERE prd_cost < 0 OR prd_cost IS NULL;

-- Check For Invalid Date Orders
-- Expectation: No Result 
SELECT
    prd_id,
    prd_key,
    prd_nm,
    prd_start_dt,
    prd_end_dt
FROM silver.crm_prd_info
WHERE prd_start_dt > prd_end_dt OR prd_end_dt IS NULL;


-- ====================================================================
-- Checking 'silver.crm_sales_details'
-- ====================================================================
-- Check For Nulls in Order Number
-- Expectation: No Result
SELECT
    sls_ord_num,
    COUNT(*) AS total_order
FROM silver.crm_sales_details
GROUP BY sls_ord_num
HAVING sls_ord_num IS NULL;

-- Check Primary Key to Foreign Key
-- Expectation: No Result (all sales product keys and customer IDs must exist in Silver dimensions)
SELECT *
FROM silver.crm_sales_details
WHERE sls_prd_key NOT IN (SELECT prd_key FROM silver.crm_prd_info);
SELECT *
FROM silver.crm_sales_details
WHERE sls_cust_id NOT IN (SELECT cst_id FROM silver.crm_cust_info);

-- Check For Invalid Date Boundaries (assuming DATE data type in Silver)
-- Expectation: No Result (all non-NULL dates must fall within 1900-01-01 to 2050-01-01)
-- Note: If these columns are still stored as INT (YYYYMMDD), use the Bronze integer-format checks instead.
SELECT
    sls_order_dt,
    sls_ship_dt,
    sls_due_dt
FROM silver.crm_sales_details
WHERE sls_order_dt < '1900-01-01'
   OR sls_order_dt > '2050-01-01'
   OR sls_order_dt > sls_due_dt;
SELECT
    sls_order_dt,
    sls_ship_dt,
    sls_due_dt
FROM silver.crm_sales_details
WHERE sls_ship_dt < '1900-01-01'
   OR sls_ship_dt > '2050-01-01'
   OR sls_ship_dt > sls_due_dt;
SELECT
    sls_order_dt,
    sls_ship_dt,
    sls_due_dt
FROM silver.crm_sales_details
WHERE sls_due_dt < '1900-01-01'
   OR sls_due_dt > '2050-01-01';

-- Check For Unusual Date Orders
-- Expectation: No Result (order date <= ship date <= due date)
SELECT
    sls_order_dt,
    sls_ship_dt,
    sls_due_dt
FROM silver.crm_sales_details
WHERE sls_order_dt > sls_ship_dt
   OR sls_ship_dt > sls_due_dt;

-- Check Data Consistency & Business Rules (Sales = Quantity * Price)
-- Expectation: No Result (all rows must satisfy Business Rules 01–05)
SELECT
    sls_sales,
    sls_quantity,
    sls_price
FROM silver.crm_sales_details
WHERE sls_sales != sls_quantity * sls_price
   OR sls_sales IS NULL OR sls_quantity IS NULL OR sls_price IS NULL
   OR sls_sales <= 0 OR sls_quantity <= 0 OR sls_price <= 0
ORDER BY
    sls_sales,
    sls_quantity,
    sls_price;


-- ====================================================================
-- Checking 'silver.erp_cust_az12'
-- ====================================================================
-- Data Standardization & Consistency
-- Expectation: Only 'Male', 'Female', and 'n/a'
SELECT DISTINCT
    gen
FROM silver.erp_cust_az12;

-- Check Primary Key to Foreign Key
-- Expectation: No Result (all normalized ERP customer IDs must match silver.crm_cust_info.cst_key)
SELECT
    CASE
        WHEN cid LIKE 'NAS%' THEN SUBSTRING(cid, 4, LEN(cid))
        ELSE cid
    END AS new_cid, -- Strip 'NAS' prefix if not yet removed during ETL
    bdate,
    gen
FROM silver.erp_cust_az12
WHERE CASE
        WHEN cid LIKE 'NAS%' THEN SUBSTRING(cid, 4, LEN(cid))
        ELSE cid
      END NOT IN (SELECT cst_key FROM silver.crm_cust_info);

-- Check For Unusual Dates (Birth Date)
-- Expectation: No Result (no dates in the future)
SELECT
    cid,
    bdate,
    gen
FROM silver.erp_cust_az12
WHERE bdate < '1926-01-01' OR bdate > GETDATE()
ORDER BY bdate;


-- ====================================================================
-- Checking 'silver.erp_loc_a101'
-- ====================================================================
-- Data Standardization & Consistency
-- Expectation: Only standardized full country names and 'n/a' (no abbreviations, blanks, or NULLs)
SELECT DISTINCT
    cntry
FROM silver.erp_loc_a101;

-- Check Primary Key to Foreign Key
-- Expectation: No Result 
SELECT
    cid,
    cntry
FROM silver.erp_loc_a101
WHERE REPLACE(cid, '-', '') NOT IN (SELECT cst_key FROM silver.crm_cust_info);


-- ====================================================================
-- Checking 'silver.erp_px_cat_g1v2'
-- ====================================================================
-- Check For Unwanted Spaces
-- Expectation: No Result
SELECT
    cat,
    subcat,
    maintenance
FROM silver.erp_px_cat_g1v2
WHERE cat != TRIM(cat)
   OR subcat != TRIM(subcat)
   OR maintenance != TRIM(maintenance);

-- Data Standardization & Consistency
-- Expectation: Only clean, standardized categories, subcategories, and maintenance flags (no NULLs or unexpected values)
SELECT DISTINCT
    cat
FROM silver.erp_px_cat_g1v2;
SELECT DISTINCT
    subcat
FROM silver.erp_px_cat_g1v2;
SELECT DISTINCT
    maintenance
FROM silver.erp_px_cat_g1v2;
