/*
===============================================================================
Quality Checks: Gold Layer
===============================================================================
Script Purpose:
    This script performs quality checks to validate the integrity, uniqueness,
    and accuracy of the Gold layer views. It includes checks for:
    - Uniqueness of surrogate keys in dimension views.
    - Duplicate records introduced after joining Silver source tables.
    - Data integration consistency between CRM and ERP sources (e.g., gender).
    - Active/current product filtering.
    - Referential integrity between fact and dimension views.

Usage Notes:
    - Run pre-view join checks while verifying Silver-to-Gold logic, and run
      Gold view checks after executing 'ddl_gold.sql'.
    - Investigate and resolve any discrepancies found during the checks.
    - In this Data Warehouse, 'n/a' is used as the default value for missing
      or unknown categorical values.
===============================================================================
*/

-- ====================================================================
-- Checking 'gold.dim_customers'
-- ====================================================================
-- Check Uniqueness of Surrogate Key in gold.dim_customers
-- Expectation: No Result
SELECT
    customer_key,
    COUNT(*) AS duplicate_count
FROM gold.dim_customers
GROUP BY customer_key
HAVING COUNT(*) > 1 OR customer_key IS NULL;

-- Check Uniqueness of Customer ID After Joining Source Tables
-- Expectation: No Result
SELECT
    cst_id,
    COUNT(*) AS duplicate_count
FROM (
    SELECT
        ci.cst_id,
        ci.cst_key,
        ci.cst_firstname,
        ci.cst_lastname,
        ci.cst_marital_status,
        ci.cst_gndr,
        ci.cst_create_date,
        ca.bdate,
        ca.gen,
        la.cntry
    FROM silver.crm_cust_info AS ci
    LEFT JOIN silver.erp_cust_az12 AS ca
        ON ci.cst_key = ca.cid
    LEFT JOIN silver.erp_loc_a101 AS la
        ON ci.cst_key = la.cid
) AS t
GROUP BY cst_id
HAVING COUNT(*) > 1;

-- Check Data Integration: Gender (CRM vs. ERP)
-- Expectation: CRM takes precedence; fallback to ERP when CRM is 'n/a', else 'n/a'
SELECT DISTINCT
    ci.cst_gndr,
    CASE
        WHEN ci.cst_gndr != 'n/a' THEN ci.cst_gndr -- CRM is the master source
        ELSE COALESCE(ca.gen, 'n/a')
    END AS new_gen,
    ca.gen
FROM silver.crm_cust_info AS ci
LEFT JOIN silver.erp_cust_az12 AS ca
    ON ci.cst_key = ca.cid
LEFT JOIN silver.erp_loc_a101 AS la
    ON ci.cst_key = la.cid
ORDER BY 1, 2;


-- ====================================================================
-- Checking 'gold.dim_products'
-- ====================================================================
-- Check Uniqueness of Surrogate Key in gold.dim_products
-- Expectation: No Result
SELECT
    product_key,
    COUNT(*) AS duplicate_count
FROM gold.dim_products
GROUP BY product_key
HAVING COUNT(*) > 1 OR product_key IS NULL;

-- Check Current Products Only (Active Records by End Date)
-- Expectation: Only active products returned
SELECT
    pn.prd_id,
    pn.cat_id,
    pn.prd_key,
    pn.prd_nm,
    pn.prd_cost,
    pn.prd_line,
    pn.prd_start_dt,
    pn.prd_end_dt
FROM silver.crm_prd_info AS pn
WHERE pn.prd_end_dt IS NULL; -- Filter out all historical data

-- Check Uniqueness of Product Key After Joining Source Tables
-- Expectation: No Result
SELECT
    prd_key,
    COUNT(*) AS duplicate_count
FROM (
    SELECT
        pn.prd_id,
        pn.cat_id,
        pn.prd_key,
        pn.prd_nm,
        pn.prd_cost,
        pn.prd_line,
        pn.prd_start_dt,
        pc.cat,
        pc.subcat,
        pc.maintenance
    FROM silver.crm_prd_info AS pn
    LEFT JOIN silver.erp_px_cat_g1v2 AS pc
        ON pn.cat_id = pc.id
    WHERE pn.prd_end_dt IS NULL -- Filter out all historical data
) AS t
GROUP BY prd_key
HAVING COUNT(*) > 1;


-- ====================================================================
-- Checking 'gold.fact_sales'
-- ====================================================================
-- Check Fact-to-Dimension Connectivity (Foreign Key Integrity)
-- Expectation: No Result (all fact records must match valid customer and product surrogate keys)
SELECT *
FROM gold.fact_sales AS f
LEFT JOIN gold.dim_customers AS c
    ON c.customer_key = f.customer_key
LEFT JOIN gold.dim_products AS p
    ON p.product_key = f.product_key
WHERE c.customer_key IS NULL
   OR p.product_key IS NULL;
