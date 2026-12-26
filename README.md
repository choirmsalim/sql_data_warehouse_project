# SQL Data Warehouse Project

An end-to-end **Microsoft SQL Server (T-SQL) Data Warehouse** project implementing the **Medallion Architecture** (`bronze` → `silver` → `gold`). Raw CSV data from CRM and ERP source systems is ingested, cleansed, standardized, and modeled into an analytics-ready **Star Schema**, supported by structured documentation, Draw.io architecture diagrams, and SQL data quality checks for every layer.

---

## Project Overview

In this project, you:
1. **Design the architecture:** a modern data warehouse with three layers, bronze, silver, and gold.
2. **Build the ETL pipelines:** load the source files and move the data through the layers.
3. **Model the data:** facts and dimensions, ready for reports.
4. **Analyze it:** answer business questions with SQL.

---

## Project Requirements

From [`docs/project_requirements.pdf`](docs/project_requirements.pdf):

- **Requested by:** Business stakeholders
- **Platform:** SQL Server
- **Teams:** Data Engineering · Data Analysis

The project consists of two parts: first building the data warehouse, then enabling analytics and reporting on top of it.

### Part 1: Building the Data Warehouse (Data Engineering)
- **Objective:** Develop a modern data warehouse using SQL Server to consolidate sales data, enabling analytical reporting and informed decision-making.
- **Specifications:**
  - **Data Sources:** Import data from two source systems (**ERP** and **CRM**) provided as CSV files.
  - **Data Quality:** Cleanse and resolve data quality issues prior to analysis.
  - **Integration:** Combine both sources into a single, user-friendly data model designed for analytical queries.
  - **Scope:** Focus on the latest dataset only; historization of data is not required.
  - **Documentation:** Provide clear documentation of the data model to support both business stakeholders and analytics teams.

### Part 2: BI — Analytics & Reporting (Data Analysis)
- **Objective:** Develop SQL-based analytics to deliver detailed insights empowering stakeholders with key business metrics for strategic decision-making across:
  - **Customer Behavior**
  - **Product Performance**
  - **Sales Trends**

---

## Data Architecture (Medallion)

[docs/data_architecture%20(medallion].png)

This project follows the **Medallion Architecture**, a layered data design pattern that progressively improves data structure, cleanliness, and business usability:

- **Bronze Layer:** Captures raw, unmodified source data directly from CRM and ERP CSV files for traceability and debugging.
- **Silver Layer:** Transforms raw data into clean, standardized, deduplicated, and enriched tables ready for integration and modeling.
- **Gold Layer:** Delivers business-ready SQL Views modeled as a Star Schema for reporting, dashboards, and analytical querying.

Based on [`docs/project_datawarehouse (data_layer).pdf`](docs/project_datawarehouse%20(data_layer).pdf), each layer serves a distinct technical purpose and target audience:

| Layer | Schema | Object Type | Load Method | Objective / Purpose | Data Transformation | Data Modeling | Target Audience |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Bronze** | `bronze` | Tables | Full Load (`TRUNCATE` & `INSERT`) | Traceability & Debugging (intermediate raw layer) | None (as-is) | None (as-is) | **Data Engineers** |
| **Silver** | `silver` | Tables | Full Load (`TRUNCATE` & `INSERT`) | Prepare data for analysis | Data cleaning, standardization, normalization, derived columns, enrichment | None (as-is) | **Data Engineers**, **Data Analysts** |
| **Gold** | `gold` | Views | None (SQL Views) | Provide business-ready data for reporting & analytics | Data integration, aggregation, business logic & rules | Star Schema, aggregated objects, flat tables | **Data Analysts**, **Business Users** |

---

## Repository Structure

```text
sql_data_warehouse_project/
├── datasets/                                     # Raw source CSV files (CRM & ERP)
│   ├── source_crm/
│   │   ├── cust_info.csv
│   │   ├── prd_info.csv
│   │   └── sales_details.csv
│   └── source_erp/
│       ├── CUST_AZ12.csv
│       ├── LOC_A101.csv
│       └── PX_CAT_G1V2.csv
├── docs/                                         # Draw.io diagrams, PDF specs & Markdown docs
│   ├── data_architecture (medallion).png
│   ├── data_catalog_gold.md
│   ├── data_flow (star_schema).png
│   ├── data_integration.png
│   ├── data_model (logical).png
│   ├── extract_transform_load (ETL).png
│   ├── naming_conventions.md
│   ├── project_datawarehouse (data_layer).pdf
│   └── project_requirements.pdf
├── scripts/                                      # Database setup, DDL & ETL stored procedures
│   ├── init_database_&_schemas.sql
│   ├── bronze/
│   │   ├── ddl_bronze.sql
│   │   └── store.proc_load_bronze.sql
│   ├── silver/
│   │   ├── ddl_silver.sql
│   │   └── store.proc_load_silver.sql
│   └── gold/
│       └── ddl_gold.sql
├── test/                                         # Data quality validation scripts per layer
│   ├── quality_checks_bronze.sql
│   ├── quality_checks_silver.sql
│   └── quality_checks_gold.sql
├── LICENSE
└── README.md
```

---

## Pipeline Execution

1. **Database & Schemas — `scripts/init_database_&_schemas.sql`**
   - Drops and recreates the `DataWarehouse` database (if it exists) and creates the `bronze`, `silver`, and `gold` schemas.
   - > **Warning:** Running this script permanently deletes any existing data in `DataWarehouse`.
2. **Bronze Layer — Raw Ingestion**
   - `scripts/bronze/ddl_bronze.sql`: Creates the 6 staging tables (`bronze.crm_cust_info`, `bronze.crm_prd_info`, `bronze.crm_sales_details`, `bronze.erp_cust_az12`, `bronze.erp_loc_a101`, `bronze.erp_px_cat_g1v2`).
   - `scripts/bronze/store.proc_load_bronze.sql`: Defines `bronze.load_bronze`, which truncates each Bronze table, runs `BULK INSERT` from CSV files, and logs per-table and total load durations (`EXEC bronze.load_bronze;`).
   - > **Note:** Update the hardcoded Windows `BULK INSERT` paths in `store.proc_load_bronze.sql` to match your local `datasets/` directory before executing.
3. **Silver Layer — Cleansing & Transformation**
   - `scripts/silver/ddl_silver.sql`: Creates the 6 cleansed Silver tables matching the CRM/ERP entities.
   - `scripts/silver/store.proc_load_silver.sql`: Defines `silver.load_silver`, which truncates and reloads all Silver tables from Bronze with cleansing, standardization, normalization, and duration logging (`EXEC silver.load_silver;`).
4. **Gold Layer — Business Modeling (Star Schema)**
   - `scripts/gold/ddl_gold.sql`: Drops and recreates the 3 analytical views in dependency order:
     - `gold.dim_customers`
     - `gold.dim_products`
     - `gold.fact_sales`

---

## Data Quality Checks (`test/`)

Run the corresponding validation script after each layer completes:

| Script | When to Run | Key Checks Covered |
| :--- | :--- | :--- |
| `test/quality_checks_bronze.sql` | After `EXEC bronze.load_bronze;` | <ul><li><strong>`crm_cust_info`:</strong> Null/duplicate PK (`cst_id`); unwanted spaces (`cst_firstname`, `cst_lastname`); standardization (`cst_marital_status`, `cst_gndr`).</li><li><strong>`crm_prd_info`:</strong> Null/duplicate PK (`prd_id`); unwanted spaces (`prd_nm`); standardization (`prd_line`); PK-to-FK checks (category ID &amp; product key); invalid date orders (`prd_start_dt &gt; prd_end_dt` or `NULL` `prd_end_dt`); null/negative `prd_cost`.</li><li><strong>`crm_sales_details`:</strong> Null/duplicate check (`sls_ord_num`); PK-to-FK checks (`sls_prd_key`, `sls_cust_id`); invalid date format/length &amp; boundaries (`sls_order_dt`, `sls_ship_dt`, `sls_due_dt`); unusual date orders; business rules (`Sales = Quantity * Price`, no negative/`0`/`NULL`).</li><li><strong>`erp_cust_az12`:</strong> Standardization (`gen`); PK-to-FK check (`cid` with `'NAS%'` prefix handling); unusual birth dates (`&lt; '1926-01-01'` or `&gt; GETDATE()`).</li><li><strong>`erp_loc_a101`:</strong> Standardization (`cntry`); PK-to-FK check (`REPLACE(cid, '-', '')` vs. `cst_key`).</li><li><strong>`erp_px_cat_g1v2`:</strong> Unwanted spaces &amp; standardization (`cat`, `subcat`, `maintenance`).</li></ul> |
| `test/quality_checks_silver.sql` | After `EXEC silver.load_silver;` | <ul><li><strong>`crm_cust_info`:</strong> Null/duplicate PK (`cst_id`); unwanted spaces (`cst_firstname`, `cst_lastname`); standardization (`cst_marital_status`, `cst_gndr` with `'n/a'` default).</li><li><strong>`crm_prd_info`:</strong> Null/duplicate PK (`prd_id`); unwanted spaces (`prd_nm`); standardization (`prd_line`); PK-to-FK checks against Silver tables; null/negative `prd_cost`; invalid date orders.</li><li><strong>`crm_sales_details`:</strong> Null check (`sls_ord_num`, allowing duplicates for multi-item orders); PK-to-FK checks (`sls_prd_key`, `sls_cust_id`); `DATE` boundaries (`'1900-01-01'`–`'2050-01-01'`); chronological orders (`order &lt;= ship &lt;= due`); business rules verification (`Sales = Quantity * Price`, strictly positive &amp; non-null).</li><li><strong>`erp_cust_az12`:</strong> Standardization (`gen`: `'Male'`, `'Female'`, `'n/a'`); PK-to-FK check (`cid` vs. `cst_key`); unusual birth dates.</li><li><strong>`erp_loc_a101`:</strong> Standardization (`cntry`); PK-to-FK check (`cid` vs. `cst_key`).</li><li><strong>`erp_px_cat_g1v2`:</strong> Unwanted spaces &amp; standardization (`cat`, `subcat`, `maintenance`).</li></ul> |
| `test/quality_checks_gold.sql` | After `scripts/gold/ddl_gold.sql` | <ul><li><strong>`gold.dim_customers`:</strong> Surrogate key uniqueness &amp; non-null (`customer_key`); post-join `cst_id` uniqueness; CRM vs. ERP `gender` integration consistency (`'n/a'` default).</li><li><strong>`gold.dim_products`:</strong> Surrogate key uniqueness &amp; non-null (`product_key`); active/current products filter (`prd_end_dt IS NULL`); post-join `prd_key` uniqueness.</li><li><strong>`gold.fact_sales`:</strong> Fact-to-dimension referential integrity (`LEFT JOIN` to `dim_customers` and `dim_products` with no `NULL` surrogate keys).</li></ul> |

---

## Tools & Technologies

- **Microsoft SQL Server (T-SQL):** Core database engine used for schema design, DDL definitions, stored procedures (`bronze.load_bronze`, `silver.load_silver`), Gold Star Schema views, and data quality scripts.
- **SQL Server Management Studio (SSMS):** Primary SQL client for developing, executing, and validating warehouse scripts and inspecting load durations.
- **Draw.io (diagrams.net):** Used to design all visual documentation diagrams in `docs/` (Medallion Architecture, ETL Flow, Data Integration, Logical Data Model, and Star Schema Data Flow).
- **Markdown & Mermaid:** Used for version-controlled technical documentation (`README.md`, naming conventions, and the Gold Layer Data Catalog with an embedded ER diagram).
- **Git & GitHub:** Used for version control, commit tracking, documentation hosting, and portfolio presentation.

---

## Acknowledgement

This project is inspired by the **SQL Data Warehouse Project** course by **Data With Baraa (Baraa Khatib Salkini)**. All SQL scripts, ETL procedures, Draw.io diagrams, data quality checks, and documentation in this repository were independently implemented by me (`choirmsalim`).

---

## License

This project is licensed under the **MIT License** — see the [LICENSE](LICENSE) file for details.  
Copyright (c) 2026 `choirmsalim`.
