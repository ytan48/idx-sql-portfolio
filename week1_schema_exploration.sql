-- ============================================================
-- IDX Exchange — Data Analyst Internship
-- Week 1: Schema Exploration
-- Tables: rets_property, rets_openhouse, california_sold
-- Author: Yujian Tan
-- ============================================================



-- Reference: list tables
SHOW TABLES;


-- Reference: table row counts
SELECT COUNT(*) FROM rets_property;
SELECT COUNT(*) FROM rets_openhouse;
SELECT COUNT(*) FROM california_sold;

-- Tables: rets_property & rets_openhouse
-- Understand a Table's Structure:
-- Notes:
-- Exact row counts: california_sold = 179,613; rets_property = 41,199; rets_openhouse = 11,876.
-- INFORMATION_SCHEMA estimates rets_property at 25,991 rows, showing that TABLE_ROWS can differ from exact COUNT(*).


-- More detail: table sizes and estimated row counts via INFORMATION_SCHEMA
-- Exact table row counts
SELECT 'rets_property' AS table_name, COUNT(*) AS exact_rows
FROM rets_property
UNION ALL
SELECT 'rets_openhouse' AS table_name, COUNT(*) AS exact_rows
FROM rets_openhouse
UNION ALL
SELECT 'california_sold' AS table_name, COUNT(*) AS exact_rows
FROM california_sold;


-- Estimated row counts and table sizes from INFORMATION_SCHEMA
SELECT 
    TABLE_NAME,
    TABLE_ROWS AS estimated_rows,
    ROUND(DATA_LENGTH / 1024 / 1024, 2) AS size_mb
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_SCHEMA = 'rets'
ORDER BY TABLE_ROWS DESC;


-- Quick column overview
DESCRIBE rets_property;

-- Full detail via INFORMATION_SCHEMA
SELECT COLUMN_NAME,
 DATA_TYPE,
 IS_NULLABLE,
 CHARACTER_MAXIMUM_LENGTH
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'rets'
 AND TABLE_NAME = 'rets_property'
ORDER BY ORDINAL_POSITION;


--  Profile Column Quality:
-- Notes:
-- rets_property has 101 NULL values in L_Keyword2, which appears to represent bedroom count.
-- rets_property has 76 NULL values in LM_Int2_3, which appears to represent square footage.
-- rets_property has 72 NULL values in L_City.
-- L_Status contains only one observed status value: Active, with 41,199 records.
-- Price ranges from 795 to 170,000,000, so extreme values should be reviewed before analysis.
-- Records with 0 bedrooms, 0 square feet, or unusually large square footage such as 50,000 sqft may require filtering depending on the analysis goal.

-- NULL rate check across key columns
SELECT
 COUNT(*) AS total_rows,
 SUM(CASE WHEN L_SystemPrice IS NULL THEN 1 ELSE 0 END) AS price_nulls,
 SUM(CASE WHEN L_Keyword2 IS NULL THEN 1 ELSE 0 END) AS beds_nulls,
 SUM(CASE WHEN LM_Int2_3 IS NULL THEN 1 ELSE 0 END) AS sqft_nulls,
 SUM(CASE WHEN L_City IS NULL THEN 1 ELSE 0 END) AS city_nulls
FROM rets_property;

-- Distribution check: what values does L_Status actually contain?
SELECT L_Status, COUNT(*) AS total
FROM rets_property
GROUP BY L_Status
ORDER BY total DESC;

-- Sanity check: are numeric columns within realistic ranges?
SELECT
 MIN(L_SystemPrice) AS min_price, MAX(L_SystemPrice) AS max_price,
 MIN(L_Keyword2) AS min_beds, MAX(L_Keyword2) AS max_beds,
 MIN(LM_Int2_3) AS min_sqft, MAX(LM_Int2_3) AS max_sqft
FROM rets_property
WHERE L_SystemPrice IS NOT NULL;



-- Check for Duplicates:
-- Notes:
-- In rets_openhouse, a L_DisplayId appearing multiple times is correct — one listing can have many open houses
-- No duplicate has been found in rets_property table.
-- No duplicate L_DisplayId values were found in rets_property.
-- In rets_openhouse, repeated L_DisplayId values are expected because one listing can have multiple open house events.

-- Quick summary: total rows vs distinct L_DisplayIds
SELECT COUNT(*) AS total_rows,
 COUNT(DISTINCT L_DisplayId) AS distinct_ids,
 COUNT(*) - COUNT(DISTINCT L_DisplayId) AS duplicates
FROM rets_property;

-- Detail: which L_DisplayIds appear more than once?
SELECT L_DisplayId, COUNT(*) AS occurrences
FROM rets_property
GROUP BY L_DisplayId
HAVING COUNT(*) > 1
ORDER BY occurrences DESC;


-- Cardinality Check Between Tables

-- How many open house rows exist per listing? (expect one-to-many)
SELECT
 COUNT(DISTINCT L_DisplayId) AS distinct_listings,
 COUNT(*) AS total_rows,
 ROUND(COUNT(*) * 1.0 / COUNT(DISTINCT L_DisplayId), 1) AS avg_rows_per_listing
FROM rets_openhouse;

-- How many rets_property listings have NO match in rets_openhouse?
SELECT COUNT(*) AS listings_without_openhouse
FROM rets_property p
WHERE NOT EXISTS (
 SELECT 1 FROM rets_openhouse o WHERE o.L_DisplayId = p.L_DisplayId
);



-- Table = california_sold
-- Notes:
-- california_sold contains 179,613 rows.
-- ClosePrice is the key field for sold price analysis, so its NULL rate should be checked before using this table. And there are no NULL values detected.
-- CloseDate should be checked to confirm the time period covered by the sold records. The result shows the time range is acceptable.
-- City matching is important because future joins with rets_property may require cleaning City / L_City values. The result shows that there are some cities in california_sold but NOT in rets_property.


DESCRIBE california_sold;


-- NULL rate check for key california_sold columns
SELECT
    COUNT(*) AS total_rows,
    SUM(CASE WHEN ClosePrice IS NULL THEN 1 ELSE 0 END) AS close_price_nulls,
    ROUND(SUM(CASE WHEN ClosePrice IS NULL THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS close_price_null_pct,
    SUM(CASE WHEN CloseDate IS NULL THEN 1 ELSE 0 END) AS close_date_nulls,
    ROUND(SUM(CASE WHEN CloseDate IS NULL THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS close_date_null_pct,
    SUM(CASE WHEN City IS NULL THEN 1 ELSE 0 END) AS city_nulls,
    ROUND(SUM(CASE WHEN City IS NULL THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS city_null_pct
FROM california_sold;


-- CloseDate range check
SELECT
    MIN(CloseDate) AS earliest_close_date,
    MAX(CloseDate) AS latest_close_date,
    COUNT(*) AS total_rows,
    COUNT(CloseDate) AS rows_with_close_date
FROM california_sold;


-- Distribution check: Distribution of sold records by year
SELECT
    YEAR(CloseDate) AS close_year,
    COUNT(*) AS total_sold_records
FROM california_sold
WHERE CloseDate IS NOT NULL
GROUP BY YEAR(CloseDate)
ORDER BY close_year;


-- Cities in california_sold but NOT in rets_property
-- Do city names match between the two tables?
SELECT DISTINCT City
FROM california_sold
WHERE City IS NOT NULL
  AND City NOT IN (
      SELECT DISTINCT L_City 
      FROM rets_property
      WHERE L_City IS NOT NULL
  )
ORDER BY City
LIMIT 20;


-- Debugging Exercise
-- Q: This query is supposed to count NULL values in the square footage column but it always returns 0. Why?
-- BROKEN: Count listings with missing price
SELECT COUNT(*) AS missing_prices
FROM rets_property
WHERE LM_Int2_3 = NULL; -- Bug: this will never match anything

-- Correct query:
-- Explanation:
-- NULL cannot be checked with '=' because NULL represents an unknown value.
-- The expression L_SystemPrice = NULL never evaluates to TRUE.
-- Use IS NULL to find missing values.

SELECT COUNT(*) AS missing_prices
FROM rets_property
WHERE LM_Int2_3  IS NULL;





