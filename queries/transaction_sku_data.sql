-- Step 11 (query 1): all transaction data (2022, 2023, 2024) along with each SKU's
-- inventory type, stocking type, and unit price.
--
-- The transactions are split into three tables (one per year), so we join each
-- year to sku_table with a LEFT JOIN and then stack the three results with
-- UNION ALL. LEFT JOIN keeps every transaction even if its SKU is missing from
-- sku_table. UNION ALL (not UNION) is used so no transaction rows get removed.
--
-- All columns in this database are stored as TEXT, so order_quantity and
-- unit_price are CAST to numbers.
--
-- Note: sku_table has 1,249 rows but only 508 unique SKUs (many SKUs are listed
-- more than once with different types/prices). Because of this, a transaction
-- can appear more than once in the result (once per matching sku_table row).
-- This is handled in the notebook before calculating demand.

SELECT
    t.order_id,
    t.sku_number,
    t.manufacturing_site,
    t.division_code,
    t.transaction_date,
    CAST(t.order_quantity AS INT) AS order_quantity,
    s.inventory_type,
    s.stocking_type,
    CAST(s.unit_price AS REAL) AS unit_price
FROM transaction_data_2022 AS t
LEFT JOIN sku_table AS s
    ON t.sku_number = s.sku_number

UNION ALL

SELECT
    t.order_id,
    t.sku_number,
    t.manufacturing_site,
    t.division_code,
    t.transaction_date,
    CAST(t.order_quantity AS INT) AS order_quantity,
    s.inventory_type,
    s.stocking_type,
    CAST(s.unit_price AS REAL) AS unit_price
FROM transaction_data_2023 AS t
LEFT JOIN sku_table AS s
    ON t.sku_number = s.sku_number

UNION ALL

SELECT
    t.order_id,
    t.sku_number,
    t.manufacturing_site,
    t.division_code,
    t.transaction_date,
    CAST(t.order_quantity AS INT) AS order_quantity,
    s.inventory_type,
    s.stocking_type,
    CAST(s.unit_price AS REAL) AS unit_price
FROM transaction_data_2024 AS t
LEFT JOIN sku_table AS s
    ON t.sku_number = s.sku_number;
