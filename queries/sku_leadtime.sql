-- Step 11 (query 2): lead time (in days) for every production order in leadtime_table.
--
-- The lead time is the number of days between production_initiation and
-- production_completion. The dates are stored as text ("YYYY-MM-DD"), so they
-- cannot be subtracted directly. SQLite's julianday() function turns a date
-- into a day number, so subtracting the two julianday values gives the number
-- of days between them. (julianday() was not covered in class, see the
-- References section of the notebook.)
--
-- Rows where the SKU is "NA" are removed because they cannot be linked to a SKU.

SELECT
    sku_number,
    CAST(julianday(production_completion) - julianday(production_initiation) AS INT) AS leadtime
FROM leadtime_table
WHERE sku_number IS NOT "NA";
