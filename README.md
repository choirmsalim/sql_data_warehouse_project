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

[docs/data_architecture%20%28medallion%29.png]

<img src="docs/data_architecture%20(medallion).png" alt="Medallion Architecture" width="100%">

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

## Documentation (`docs/`)

All supporting documentation, architecture diagrams (designed with **Draw.io**), and project specifications are stored in the `docs/` folder for easy reference by engineers, analysts, and stakeholders:

| File | Type | Description |
| :--- | :--- | :--- |
| [Data Catalog — Gold Layer](docs/data_catalog_gold.md) | Markdown | Gold layer Star Schema Mermaid ER diagram, view purposes, column data types, and business descriptions. |
| [Naming Conventions](docs/naming_conventions.md) | Markdown | Standards for `snake_case` naming, `<sourcesystem>_<entity>` tables, `dim_`/`fact_`/`report_` prefixes, `_key` surrogate keys, `dwh_` technical columns, and `load_<layer>` procedures. |
| [Medallion Architecture Diagram](docs/data_architecture%20(medallion).png) | Draw.io (PNG) | High-level visual overview of the Bronze, Silver, and Gold layers. |
| [ETL Process Flow](docs/extract_transform_load%20(ETL).png) | Draw.io (PNG) | End-to-end Extract, Transform, and Load flow from CRM/ERP CSV files through each warehouse layer. |
| [Data Integration Diagram](docs/data_integration.png) | Draw.io (PNG) | Mapping of how CRM and ERP source tables relate and integrate via shared business keys. |
| [Logical Data Model](docs/data_model%20(logical).png) | Draw.io (PNG) | Logical entity relationships and attribute grouping guiding the warehouse design. |
| [Star Schema Data Flow](docs/data_flow%20(star_schema).png) | Draw.io (PNG) | Table and column lineage from cleansed Silver tables to Gold Star Schema views. |
| [Project Requirements](docs/project_requirements.pdf) | PDF | Business stakeholder requirements covering Data Engineering and BI Analytics & Reporting. |
| [Data Layer Overview](docs/project_datawarehouse%20(data_layer).pdf) | PDF | Detailed definitions of layer objectives, object types, load methods, transformations, and target audiences. |

---

## Pipeline Execution (`scripts/`)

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

The `test/` folder contains dedicated SQL validation scripts designed to catch data anomalies, broken relationships, and transformation issues immediately after each layer is loaded or rebuilt:

| Script | When to Run | Key Checks Covered | Tables / Views Checked |
| :--- | :--- | :--- | :--- |
| `test/quality_checks_bronze.sql` | After `EXEC bronze.load_bronze;` | Profiles raw source data before Silver ETL:<ul><li>Duplicate or missing primary keys</li><li>Unwanted leading/trailing whitespace</li><li>Inconsistent categorical values</li><li>Unmatched foreign key references</li><li>Invalid date formats and ranges</li><li>Negative or null numeric values</li><li>Sales business rule violations</li></ul> | <ul><li>`bronze.crm_cust_info`</li><li>`bronze.crm_prd_info`</li><li>`bronze.crm_sales_details`</li><li>`bronze.erp_cust_az12`</li><li>`bronze.erp_loc_a101`</li><li>`bronze.erp_px_cat_g1v2`</li></ul> |
| `test/quality_checks_silver.sql` | After `EXEC silver.load_silver;` | Verifies post-ETL data correctness:<ul><li>Unique and non-null primary keys</li><li>Trimmed string values</li><li>Standardized categorical values (`'n/a'` default for missing values)</li><li>Intact cross-table references</li><li>Valid date boundaries and chronological orders</li><li>Full compliance with sales calculation rules</li></ul> | <ul><li>`silver.crm_cust_info`</li><li>`silver.crm_prd_info`</li><li>`silver.crm_sales_details`</li><li>`silver.erp_cust_az12`</li><li>`silver.erp_loc_a101`</li><li>`silver.erp_px_cat_g1v2`</li></ul> |
| `test/quality_checks_gold.sql` | After `scripts/gold/ddl_gold.sql` | Validates the analytical Star Schema:<ul><li>Surrogate key uniqueness</li><li>Preventing duplicate records after CRM/ERP joins</li><li>Confirming source integration precedence rules</li><li>Verifying active-only product filtering</li><li>Ensuring referential integrity between facts and dimensions</li></ul> | <ul><li>`gold.dim_customers`</li><li>`gold.dim_products`</li><li>`gold.fact_sales`</li></ul> |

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
