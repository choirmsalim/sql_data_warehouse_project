/*
===============================================================================
Quality Checks Bronze Tables
===============================================================================
Script Purpose:
    This script performs data quality checks on the 'bronze' layer prior to
    transforming and loading data into the 'silver' layer. It verifies data
    consistency, accuracy, completeness, and standardization, covering:
    - Null or duplicate primary keys.
    - Unwanted leading/trailing spaces in string fields.
    - Data standardization and consistency across categorical fields.
    - Referential integrity (primary key to foreign key relationships).
    - Invalid date formats, ranges, and chronological orders.
    - Null or negative numeric values.
    - Business rule compliance between related sales fields.

Usage Notes:
    - Run these checks after completing the Bronze Layer data load.
    - Investigate and resolve all discrepancies during Silver Layer ETL.
    - In this Data Warehouse, 'n/a' is used as the default value for missing
      or unknown categorical values.
    - Note: Queries referencing 'silver.*' tables should be executed after
      the corresponding Silver dimension tables have been loaded.

Business Rules (Sales Details):
    - 01. Total Sales = Quantity * Price.
    - 02. Negative values, '0', and NULLs are not allowed.
    - 03. If Sales is negative, '0', or NULL, derive it using Quantity * Price.
    - 04. If Price is '0' or NULL, calculate it using Sales / Quantity.
    - 05. If Price is negative, convert it to a positive value.
===============================================================================
*/

-- ====================================================================
-- Checking 'bronze.crm_cust_info'
-- ====================================================================
-- Check For Nulls or Duplicate in Primary Key
-- Expectation: No Result
SELECT 
	cst_id, 
	COUNT(*)
FROM bronze.crm_cust_info
GROUP BY cst_id
HAVING COUNT(*) > 1 OR cst_id IS NULL;

-- Check For Unwanted Spaces
-- Expectation: No Result
SELECT cst_firstname
FROM bronze.crm_cust_info
WHERE cst_firstname != TRIM(cst_firstname);
SELECT cst_lastname
FROM bronze.crm_cust_info
WHERE cst_lastname != TRIM(cst_lastname);

-- Data Standarization & Consistency
-- Expectation: Distinct values should be consistent from unexpected codes or NULLs 
   (review for mapping to standardized labels / 'n/a')
SELECT DISTINCT 
	cst_marital_status 
FROM bronze.crm_cust_info;
SELECT DISTINCT 
	cst_gndr
FROM bronze.crm_cust_info;

-- ====================================================================
-- Checking 'bronze.crm_prd_info'
-- ====================================================================
-- Check For Nulls or Duplicate in Primary Key
-- Expectation: No Result
SELECT 
	prd_id, 
	COUNT(*)
FROM bronze.crm_prd_info
GROUP BY prd_id
HAVING COUNT(*) > 1 OR prd_id IS NULL;

-- Check For Unwanted Spaces
-- Expectation: No Result
SELECT prd_nm
FROM bronze.crm_prd_info
WHERE prd_nm != TRIM(prd_nm);

-- Data Standarization & Consistency
-- Expectation: Distinct values should represent valid product lines
SELECT DISTINCT 
	prd_line
FROM bronze.crm_prd_info;

-- Check Primary Key to Foreign Key
-- Expectation: No Result
SELECT 
	prd_id,
	REPLACE(SUBSTRING(prd_key, 1, 5), '-', '_') AS cat_id, 
	prd_key,
	prd_key,
	prd_nm,
	prd_cost,
	prd_line,
	prd_start_dt,
	prd_end_dt
FROM bronze.crm_prd_info 
WHERE REPLACE(SUBSTRING(prd_key, 1, 5), '-', '_') NOT IN (SELECT DISTINCT id FROM bronze.erp_px_cat_g1v2);
SELECT 
	prd_id,
	REPLACE(SUBSTRING(prd_key, 1, 5), '-', '_') AS cat_id, 
	SUBSTRING(prd_key, 7, LEN(prd_key)) AS prd_key,
	prd_key,
	prd_nm,
	prd_cost,
	prd_line,
	prd_start_dt,
	prd_end_dt
FROM bronze.crm_prd_info
WHERE SUBSTRING(prd_key, 7, LEN(prd_key)) NOT IN (SELECT DISTINCT sls_prd_key FROM bronze.crm_sales_details);

-- Check Invalid Date Orders
-- Expectation: No Result
SELECT 
	prd_id,
	prd_key,
	prd_nm,
	prd_start_dt,
	prd_end_dt
FROM bronze.crm_prd_info
WHERE prd_start_dt > prd_end_dt OR prd_end_dt IS NULL;

-- Check For Nulls or Negative Number
-- Expectation: No Result
SELECT 
	prd_cost
FROM bronze.crm_prd_info
WHERE prd_cost < 0 OR prd_cost IS NULL;

-- ====================================================================
-- Checking 'bronze.crm_sales_details'
-- ====================================================================
-- Check For Nulls or Duplicate in Primary Key
-- Expectation: No Result
SELECT 
	sls_ord_num,
	COUNT(*) AS total_order
FROM bronze.crm_sales_details
GROUP BY sls_ord_num
HAVING sls_ord_num IS NULL;

-- Check Primary Key to Foreign Key
-- Expectation: No Result
SELECT *
FROM bronze.crm_sales_details
WHERE sls_prd_key NOT IN (SELECT prd_key FROM silver.crm_prd_info);
SELECT *
FROM bronze.crm_sales_details
WHERE sls_cust_id NOT IN (SELECT cst_id FROM silver.crm_cust_info);

-- Check Invalid Date Orders
-- Expectation: No Result
SELECT 
	NULLIF(sls_order_dt, 0) AS sls_order_dt, -- Casting being NULL from '0'
	sls_ship_dt,
	sls_due_dt
FROM bronze.crm_sales_details
WHERE	sls_order_dt <= 0				-- Negative numbers or '0' cant be cast to a date
		OR LEN(sls_order_dt) != 8		-- length of the date must be 8 
		OR sls_order_dt > sls_due_dt	-- Check Unusual date
		OR sls_order_dt < 19000101		-- Check Outliers by validate the boundaries of date range
		OR sls_order_dt > 20500101;		-- Check Outliers by validate the boundaries of date range
SELECT 
	sls_order_dt,
	NULLIF(sls_ship_dt, 0) AS sls_ship_dt, -- Casting being NULL from '0'
	sls_due_dt
FROM bronze.crm_sales_details
WHERE	sls_ship_dt <= 0				-- Negative numbers or '0' cant be cast to a date
		OR LEN(sls_ship_dt) != 8		-- length of the date must be 8 
		OR sls_ship_dt > sls_due_dt	-- Check Unusual date
		OR sls_ship_dt < 19000101		-- Check Outliers by validate the boundaries of date range
		OR sls_ship_dt > 20500101;	-- Check Outliers by validate the boundaries of date range
SELECT 
	sls_order_dt,
	sls_ship_dt,
	NULLIF(sls_due_dt, 0) AS sls_due_dt -- Casting being NULL from '0'
FROM bronze.crm_sales_details
WHERE	sls_due_dt <= 0				-- Negative numbers or '0' cant be cast to a date
		OR LEN(sls_due_dt) != 8		-- length of the date must be 8 
		OR sls_due_dt < 19000101		-- Check Outliers by validate the boundaries of date range
		OR sls_due_dt > 20500101;		-- Check Outliers by validate the boundaries of date range

-- Check Unusual Date
-- Expectation: No Result (order date <= ship date <= due date)
SELECT 
	sls_order_dt,
	sls_ship_dt,
	sls_due_dt
FROM bronze.crm_sales_details
WHERE	sls_order_dt >= sls_ship_dt
		OR sls_ship_dt >= sls_due_dt;

-- Check Data Consistency & Business Rules (Sales = Quantity * Price)
-- Expectation: No Result for invalid rows
SELECT 
	CASE WHEN sls_sales <= 0 OR sls_sales IS NULL OR sls_sales != sls_quantity * ABS(sls_price) THEN sls_quantity * ABS(sls_price)
	ELSE sls_sales
	END AS sls_sales,
	sls_quantity,
	CASE WHEN sls_price <= 0 OR sls_price IS NULL THEN sls_sales / NULLIF(sls_quantity, 0)
	ELSE sls_price
	END AS sls_price
FROM bronze.crm_sales_details
WHERE	sls_sales != sls_quantity * sls_price
		OR sls_sales IS NULL OR sls_quantity IS NULL OR sls_price IS NULL 
		OR sls_sales <= 0 OR sls_quantity <= 0 OR sls_price <= 0
ORDER BY 
	sls_sales,
	sls_quantity,
	sls_price;

-- ====================================================================
-- Checking 'bronze.erp_cust_az12'
-- ====================================================================
-- Data Standarization & Consistency
-- Expectation: Only 'Male', 'Female', and 'n/a'
SELECT DISTINCT 
	CASE WHEN TRIM(UPPER(gen)) IN ('M', 'Male') THEN 'Male'
	WHEN TRIM(UPPER(gen)) IN ('F', 'Female') THEN 'Female'
	ELSE 'n/a'
	END AS gen
FROM bronze.erp_cust_az12;

-- Check Primary Key to Foreign Key
-- Expectation: No Result
SELECT 
	CASE WHEN cid LIKE 'NAS%' THEN SUBSTRING(cid, 4, LEN(cid))
	ELSE cid
	END AS new_cid, --- Substring Primary Key to Foreign Key
	bdate,
	gen
FROM bronze.erp_cust_az12
WHERE CASE WHEN cid LIKE 'NAS%' THEN SUBSTRING(cid, 4, LEN(cid))
	ELSE cid END
	NOT IN (SELECT cst_key FROM silver.crm_cust_info);

-- Check Unusual Date
-- Expectation: No Result (from the future)
SELECT 
	cid,
	bdate, 
	gen
FROM bronze.erp_cust_az12
WHERE bdate < '1926-01-01' OR bdate > GETDATE ()
ORDER BY bdate;

-- ====================================================================
-- Checking 'bronze.erp_loc_a101'
-- ====================================================================
-- Data Standarization & Consistency
-- Expectation: Distinct values should be consistent country names 
   (review abbreviations, blanks, or NULLs for mapping to full names / 'n/a')
SELECT DISTINCT
	cntry
FROM bronze.erp_loc_a101;

-- Check Primary Key to Foreign Key
-- Expectation: No Result
SELECT 
	cid,
	cntry
FROM bronze.erp_loc_a101 
WHERE REPLACE(cid, '-', '') NOT IN (SELECT cst_key FROM silver.crm_cust_info);

-- ====================================================================
-- Checking 'bronze.erp_px_cat_g1v2'
-- ====================================================================
-- Check For Unwanted Spaces
-- Expectation: No Result
SELECT cat, subcat, maintenance
FROM bronze.erp_px_cat_g1v2
WHERE	cat != TRIM(cat) 
		OR subcat != TRIM(subcat) 
		OR maintenance != TRIM(maintenance); 

-- Data Standarization & Consistency
-- Expectation: Distinct values should be clean, consistent, and 
   free of unexpected categories or NULLs
SELECT DISTINCT
SELECT DISTINCT
	cat
FROM bronze.erp_px_cat_g1v2;
SELECT DISTINCT
	subcat
FROM bronze.erp_px_cat_g1v2;
SELECT DISTINCT
	maintenance
FROM bronze.erp_px_cat_g1v2;










 
