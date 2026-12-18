-- 1. Taking a short look at each table in the DB

-- SELECT * 
-- FROM sku_table 
-- LIMIT 10;
-- SELECT * 
-- FROM leadtime_table 
-- LIMIT 10;
-- SELECT * 
-- FROM transaction_data_2022 
-- LIMIT 10;
-- SELECT * 
-- FROM transaction_data_2023
-- LIMIT 10;
-- SELECT * 
-- FROM transaction_data_2024
-- LIMIT 10;


-- 2. Counting the rows in tables 

-- SELECT COUNT(*) AS n_rows FROM sku_table;
-- SELECT COUNT(*) AS n_rows FROM leadtime_table;
-- SELECT COUNT(*) AS n_rows FROM transaction_data_2022;
-- SELECT COUNT(*) AS n_rows FROM transaction_data_2023;
-- SELECT COUNT(*) AS n_rows FROM transaction_data_2024;


-- 3. Checking duplicates in SKU table  

-- -- total rows vs. unique SKUs
-- SELECT 
--     COUNT(*) AS n_rows,
--     COUNT(DISTINCT sku_number) AS n_unique_skus
-- FROM sku_table;

-- -- SKUs that appear more than once
-- SELECT 
--     sku_number,
--     COUNT(*) AS times_listed
-- FROM sku_table
-- GROUP BY sku_number
-- HAVING COUNT(*) > 1
-- ORDER BY times_listed DESC;

-- -- look at one of them
-- SELECT *
-- FROM sku_table
-- WHERE sku_number = "05564F78";

-- SELECT COUNT(*) AS missing_from_sku_table
-- FROM transaction_data_2022
-- LEFT JOIN sku_table
--     ON transaction_data_2022.sku_number = sku_table.sku_number
-- WHERE sku_table.sku_number IS NULL;


-- 4. Categories and values in the SKU table 

-- SELECT 
--     inventory_type,
--     COUNT(*) AS n
-- FROM sku_table
-- GROUP BY inventory_type;

-- SELECT 
--     stocking_type,
--     COUNT(*) AS n
-- FROM sku_table
-- GROUP BY stocking_type;

-- SELECT 
--     MIN(CAST(unit_price AS REAL)) AS min_price,
--     MAX(CAST(unit_price AS REAL)) AS max_price,
--     AVG(CAST(unit_price AS REAL)) AS avg_price
-- FROM sku_table;


-- 5. Transactions date range, NA Values and quantities 

-- SELECT 
--     MIN(transaction_date) AS first_date,
--     MAX(transaction_date) AS last_date,
--     COUNT(DISTINCT sku_number) AS n_skus,
--     MIN(CAST(order_quantity AS INT)) AS min_qty,
--     MAX(CAST(order_quantity AS INT)) AS max_qty,
--     AVG(CAST(order_quantity AS INT)) AS avg_qty
-- FROM transaction_data_2022;

-- -- transactions with no SKU
-- SELECT COUNT(*) AS na_sku
-- FROM transaction_data_2022
-- WHERE sku_number = "NA";

-- -- orders with quantity 0
-- SELECT COUNT(*) AS zero_qty
-- FROM transaction_data_2022
-- WHERE CAST(order_quantity AS INT) = 0;

-- -- missing manufacturing site
-- SELECT COUNT(*) AS na_site
-- FROM transaction_data_2022
-- WHERE manufacturing_site = "NA";

-- SELECT 
--     MIN(transaction_date) AS first_date,
--     MAX(transaction_date) AS last_date,
--     COUNT(DISTINCT sku_number) AS n_skus,
--     MIN(CAST(order_quantity AS INT)) AS min_qty,
--     MAX(CAST(order_quantity AS INT)) AS max_qty,
--     AVG(CAST(order_quantity AS INT)) AS avg_qty
-- FROM transaction_data_2023;

-- -- transactions with no SKU
-- SELECT COUNT(*) AS na_sku
-- FROM transaction_data_2023
-- WHERE sku_number = "NA";

-- -- orders with quantity 0
-- SELECT COUNT(*) AS zero_qty
-- FROM transaction_data_2023
-- WHERE CAST(order_quantity AS INT) = 0;

-- -- missing manufacturing site
-- SELECT COUNT(*) AS na_site
-- FROM transaction_data_2023
-- WHERE manufacturing_site = "NA";

-- SELECT 
--     MIN(transaction_date) AS first_date,
--     MAX(transaction_date) AS last_date,
--     COUNT(DISTINCT sku_number) AS n_skus,
--     MIN(CAST(order_quantity AS INT)) AS min_qty,
--     MAX(CAST(order_quantity AS INT)) AS max_qty,
--     AVG(CAST(order_quantity AS INT)) AS avg_qty
-- FROM transaction_data_2024;

-- -- transactions with no SKU
-- SELECT COUNT(*) AS na_sku
-- FROM transaction_data_2024
-- WHERE sku_number = "NA";

-- -- orders with quantity 0
-- SELECT COUNT(*) AS zero_qty
-- FROM transaction_data_2024
-- WHERE CAST(order_quantity AS INT) = 0;

-- -- missing manufacturing site
-- SELECT COUNT(*) AS na_site
-- FROM transaction_data_2024
-- WHERE manufacturing_site = "NA";

-- 6. Total demand per year, all years together

-- SELECT "2022" AS year, COUNT(*) AS n_orders, SUM(CAST(order_quantity AS INT)) AS total_qty
-- FROM transaction_data_2022
-- UNION ALL
-- SELECT "2023", COUNT(*), SUM(CAST(order_quantity AS INT))
-- FROM transaction_data_2023
-- UNION ALL
-- SELECT "2024", COUNT(*), SUM(CAST(order_quantity AS INT))
-- FROM transaction_data_2024;

-- 7. Top SKUs by demand and orders by site

-- SELECT 
--     sku_number,
--     COUNT(*) AS n_orders,
--     SUM(CAST(order_quantity AS INT)) AS total_qty
-- FROM transaction_data_2022
-- WHERE sku_number IS NOT "NA"
-- GROUP BY sku_number
-- ORDER BY total_qty DESC
-- LIMIT 10;

-- SELECT 
--     manufacturing_site,
--     COUNT(*) AS n_orders
-- FROM transaction_data_2022
-- GROUP BY manufacturing_site
-- ORDER BY n_orders DESC;

-- 8. Lead time overview 

-- SELECT 
--     MIN(production_initiation) AS first_start,
--     MAX(production_completion) AS last_finish,
--     COUNT(DISTINCT sku_number) AS n_skus
-- FROM leadtime_table;

-- -- lead time stats per SKU (longest average first)
-- SELECT 
--     sku_number,
--     COUNT(*) AS n_orders,
--     AVG(julianday(production_completion) - julianday(production_initiation)) AS avg_leadtime,
--     MIN(julianday(production_completion) - julianday(production_initiation)) AS min_leadtime,
--     MAX(julianday(production_completion) - julianday(production_initiation)) AS max_leadtime
-- FROM leadtime_table
-- WHERE sku_number IS NOT "NA"
-- GROUP BY sku_number
-- ORDER BY avg_leadtime DESC
-- LIMIT 10;

-- -- lead times of 0 days
-- SELECT *
-- FROM leadtime_table
-- WHERE julianday(production_completion) - julianday(production_initiation) = 0;

--9. Why the join creates extra rows 

-- -- rows after the join vs. real transactions
-- SELECT COUNT(*) AS joined_rows
-- FROM transaction_data_2022 AS t
-- LEFT JOIN sku_table AS s
--     ON t.sku_number = s.sku_number;

-- SELECT COUNT(DISTINCT order_id) AS real_transactions
-- FROM transaction_data_2022;

-- 10. Do all skus exist in the sku_table?

SELECT COUNT(*) AS skus_in_transactions
FROM transaction_data_2022
WHERE sku_number IS NOT "NA";

SELECT COUNT(*) AS skus_in_sku_table
FROM sku_table;