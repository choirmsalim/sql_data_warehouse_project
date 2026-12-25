# Data Catalog for Gold Layer

## Overview

The Gold Layer is the presentation and analytics-ready layer of the `DataWarehouse` following the Medallion Architecture (`bronze` → `silver` → `gold`). All objects in this layer are implemented as SQL Views structured in a Star Schema, designed for business intelligence (BI), reporting, and analytical querying.

Key characteristics of the Gold Layer:

* **Business-Friendly Naming:** Columns are renamed into descriptive, lowercase `snake_case` names.
* **Surrogate Keys:** Dimension views expose generated integer surrogate keys (`customer_key`, `product_key`) used by `gold.fact_sales` to decouple analytical joins from source system keys.
* **Integrated & Cleansed Data:** CRM and ERP records from the Silver Layer are joined, reconciled, and standardized with `'n/a'` as the default value for missing or unknown categorical attributes.

---

## Star Schema Architecture

```mermaid
erDiagram
    "gold.dim_customers" ||--o{ "gold.fact_sales" : "customer_key"
    "gold.dim_products" ||--o{ "gold.fact_sales" : "product_key"

    "gold.dim_customers" {
        int customer_key PK "Surrogate key"
        int customer_id "Natural key (CRM)"
        nvarchar(50) customer_number "Business key"
        nvarchar(50) first_name
        nvarchar(50) last_name
        nvarchar(50) country
        nvarchar(50) marital_status
        nvarchar(50) gender
        date birthdate
        date create_date
    }

    "gold.dim_products" {
        int product_key PK "Surrogate key"
        int product_id "Natural key (CRM)"
        nvarchar(50) product_number "Business key"
        nvarchar(50) product_name
        nvarchar(50) category_id
        nvarchar(50) category
        nvarchar(50) subcategory
        nvarchar(50) maintenance
        int cost
        nvarchar(50) product_line
        date start_date
    }

    "gold.fact_sales" {
        nvarchar(50) order_number "Degenerate dimension"
        int product_key FK "Links to dim_products"
        int customer_key FK "Links to dim_customers"
        date order_date
        date shipping_date
        date due_date
        int sales_amount
        int quantity
        int price
    }
```

---

## Data Dictionary

### 1. **gold.dim_customers**

* **Purpose:** Stores customer details enriched with demographic and geographic data.
* **Columns:**

| Column Name | Data Type | Description |
| :--- | :--- | :--- |
| customer_key | INT | Surrogate key uniquely identifying each customer record in the dimension table. |
| customer_id | INT | Unique numerical identifier assigned to each customer. |
| customer_number | NVARCHAR(50) | Alphanumeric identifier representing the customer, used for tracking and referencing. |
| first_name | NVARCHAR(50) | The customer's first name, as recorded in the system. |
| last_name | NVARCHAR(50) | The customer's last name or family name. |
| country | NVARCHAR(50) | The country of residence for the customer (e.g., 'Australia'). |
| marital_status | NVARCHAR(50) | The marital status of the customer (e.g., 'Married', 'Single'). |
| gender | NVARCHAR(50) | The gender of the customer (e.g., 'Male', 'Female', 'n/a'). |
| birthdate | DATE | The date of birth of the customer, formatted as YYYY-MM-DD (e.g., 1971-10-06). |
| create_date | DATE | The date when the customer record was created in the system. |

---

### 2. **gold.dim_products**

* **Purpose:** Provides information about the products and their attributes.
* **Columns:**

| Column Name | Data Type | Description |
| :--- | :--- | :--- |
| product_key | INT | Surrogate key uniquely identifying each product record in the product dimension table. |
| product_id | INT | A unique identifier assigned to the product for internal tracking and referencing. |
| product_number | NVARCHAR(50) | A structured alphanumeric code representing the product, often used for categorization or inventory. |
| product_name | NVARCHAR(50) | Descriptive name of the product, including key details such as type, color, and size. |
| category_id | NVARCHAR(50) | A unique identifier for the product's category, linking to its high-level classification. |
| category | NVARCHAR(50) | The broader classification of the product (e.g., Bikes, Components) to group related items. |
| subcategory | NVARCHAR(50) | A more detailed classification of the product within the category, such as product type. |
| maintenance | NVARCHAR(50) | Indicates whether the product requires maintenance (e.g., 'Yes', 'No'). |
| cost | INT | The cost or base price of the product, measured in monetary units. |
| product_line | NVARCHAR(50) | The specific product line or series to which the product belongs (e.g., Road, Mountain). |
| start_date | DATE | The date when the product became available for sale or use, stored in YYYY-MM-DD format. |

---

### 3. **gold.fact_sales**

* **Purpose:** Stores transactional sales data for analytical purposes.
* **Columns:**

| Column Name | Data Type | Description |
| :--- | :--- | :--- |
| order_number | NVARCHAR(50) | A unique alphanumeric identifier for each sales order (e.g., 'SO54496'). |
| product_key | INT | Surrogate key linking the order to the product dimension table. |
| customer_key | INT | Surrogate key linking the order to the customer dimension table. |
| order_date | DATE | The date when the order was placed. |
| shipping_date | DATE | The date when the order was shipped to the customer. |
| due_date | DATE | The date when the order payment was due. |
| sales_amount | INT | The total monetary value of the sale for the line item, in whole currency units (e.g., 25). |
| quantity | INT | The number of units of the product ordered for the line item (e.g., 1). |
| price | INT | The price per unit of the product for the line item, in whole currency units (e.g., 25). |
