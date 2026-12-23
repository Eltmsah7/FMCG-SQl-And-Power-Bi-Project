-- Data Cleaning  On Fact_Sales
-- Check the Duplicates 
Select 
	Transaction_ID,
	COUNT(*) As Transaction_count
from Fact_Sales 
Group by Transaction_ID 
having COUNT(*) > 1 
order by Transaction_count desc



with duplicates As
(
Select		
	*,
	ROW_NUMBER() Over(
		partition by Transaction_ID ,
					 Date_Key,
					 Store_Key,
					 Product_Key,
					 Salesman_Key,
					 Promo_Key,
					 Order_Source,
					 Quantity_Cases,
					 Qty_Returned,
					 Return_Reason,
					 Gross_Sales,
					 Discount_Amount,
					 Net_Sales,
					 COGS
		Order by (Select Null)
	) as row_number_dupli
from Fact_Sales 
)
Select 
	COUNT(*)  as DuplicateRowsCount
from duplicates
Where row_number_dupli >1

-- If all rows show RepeatCount = 2, then exactly 20,000 records are duplicated twice.
	
SELECT
    Transaction_ID, Date_Key, Store_Key, Product_Key,
    Salesman_Key, Promo_Key, Order_Source, Quantity_Cases,
    Qty_Returned, Return_Reason, Gross_Sales,
    Discount_Amount, Net_Sales, COGS,
    COUNT(*) AS RepeatCount
FROM Fact_Sales
GROUP BY
    Transaction_ID, Date_Key, Store_Key, Product_Key,
    Salesman_Key, Promo_Key, Order_Source, Quantity_Cases,
    Qty_Returned, Return_Reason, Gross_Sales,
    Discount_Amount, Net_Sales, COGS
HAVING COUNT(*) > 1
ORDER BY RepeatCount DESC;

-- Delete The duplicates 
BEGIN TRANSACTION

;WITH duplicates AS
(
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY
                Transaction_ID,
                Date_Key,
                Store_Key,
                Product_Key,
                Salesman_Key,
                Promo_Key,
                Order_Source,
                Quantity_Cases,
                Qty_Returned,
                Return_Reason,
                Gross_Sales,
                Discount_Amount,
                Net_Sales,
                COGS
            ORDER BY (SELECT NULL)   
            
 /* Using (SELECT NULL) because SQL Server throws an error for
constant values (like NULL or 1) in window function ORDER BY clauses.*/        
        
        ) AS row_number_dupli
    FROM Fact_Sales
)
DELETE FROM duplicates
WHERE row_number_dupli > 1;



COMMIT TRANSACTION


-- To check again the Duplicates 

Select
    Transaction_ID,
    COUNT(*) as Row_Counts 
from Fact_Sales
Group by Transaction_ID 
having  COUNT(*)  > 1


-- Check NULL values across all columns in Fact_Sales (Single Table Scan)

SELECT 'Transaction_ID' as Column_name, SUM(CASE WHEN Transaction_ID IS NULL THEN 1 ELSE 0 END ) as null_values FROM Fact_Sales
UNION ALL
SELECT 'Date_Key' as Column_name, SUM(CASE WHEN Date_Key IS NULL THEN 1 ELSE 0 END ) as null_values FROM Fact_Sales
UNION ALL
SELECT 'Store_Key' as Column_name, SUM(CASE WHEN Store_Key IS NULL THEN 1 ELSE 0 END ) as null_values FROM Fact_Sales
UNION ALL
SELECT 'Product_Key' as Column_name, SUM(CASE WHEN Product_Key IS NULL THEN 1 ELSE 0 END ) as null_values FROM Fact_Sales
UNION ALL
SELECT 'Salesman_Key' as Column_name, SUM(CASE WHEN Salesman_Key IS NULL THEN 1 ELSE 0 END ) as null_values FROM Fact_Sales
UNION ALL 
SELECT 'Promo_Key' as Column_name, SUM(CASE WHEN Promo_Key IS NULL THEN 1 ELSE 0 END ) as null_values FROM Fact_Sales
UNION ALL
SELECT 'Order_Source' as Column_name, SUM(CASE WHEN Order_Source IS NULL THEN 1 ELSE 0 END ) as null_values FROM Fact_Sales
UNION ALL
SELECT 'Quantity_Cases' as Column_name, SUM(CASE WHEN Quantity_Cases IS NULL THEN 1 ELSE 0 END ) as null_values FROM Fact_Sales
UNION ALL
SELECT 'Qty_Returned' as Column_name, SUM(CASE WHEN Qty_Returned IS NULL THEN 1 ELSE 0 END ) as null_values FROM Fact_Sales
UNION ALL 
SELECT 'Return_Reason' as Column_name, SUM(CASE WHEN Return_Reason IS NULL THEN 1 ELSE 0 END ) as null_values FROM Fact_Sales
UNION ALL
SELECT 'Gross_Sales' as Column_name, SUM(CASE WHEN Gross_Sales IS NULL THEN 1 ELSE 0 END ) as null_values FROM Fact_Sales
UNION ALL
SELECT 'Discount_Amount' as Column_name, SUM(CASE WHEN Discount_Amount IS NULL THEN 1 ELSE 0 END ) as null_values FROM Fact_Sales
UNION ALL 
SELECT 'Net_Sales' as Column_name, SUM(CASE WHEN Net_Sales IS NULL THEN 1 ELSE 0 END ) as null_values FROM Fact_Sales
UNION ALL 
SELECT 'COGS' as Column_name, SUM(CASE WHEN COGS IS NULL THEN 1 ELSE 0 END ) as null_values FROM Fact_Sales


-- Dive into return Reason 
-- Check if the null in return reason means no return     (means no return)
select   
    Return_Reason ,
    Qty_Returned
from Fact_Sales
WHERE Qty_Returned = 0

-- update the null values to No Returned 
update Fact_Sales
set Return_Reason = 'No Return'
where Qty_Returned = 0 
and Return_Reason is null

-- Check The Update 

Select 
    Return_Reason,
    COUNT(*) As Status_Count
from Fact_Sales
Group by Return_Reason
order by Status_Count desc

-- Business Logic & Financial Integrity Checks 
SELECT 'Total_Rows' AS Check_Name, COUNT(*) AS Rows_Count FROM Fact_Sales
UNION ALL
SELECT 'Formula_Mismatch (Gross - Discount != Net)', COUNT(*) FROM Fact_Sales WHERE ABS((Gross_Sales - Discount_Amount) - Net_Sales) > 0.01
UNION ALL
SELECT 'Invalid_Qty_Sold (<= 0)', COUNT(*) FROM Fact_Sales WHERE Quantity_Cases <= 0
UNION ALL
SELECT 'Negative_Qty_Returned (< 0)', COUNT(*) FROM Fact_Sales WHERE Qty_Returned < 0
UNION ALL
SELECT 'Invalid_Gross_Sales (<= 0)', COUNT(*) FROM Fact_Sales WHERE Gross_Sales <= 0
UNION ALL
SELECT 'Negative_Net_Sales (< 0)', COUNT(*) FROM Fact_Sales WHERE Net_Sales < 0
UNION ALL
SELECT 'Invalid_COGS (<= 0)', COUNT(*) FROM Fact_Sales WHERE COGS <= 0
UNION ALL
SELECT 'Returned_More_Than_Sold', COUNT(*) FROM Fact_Sales WHERE Qty_Returned > Quantity_Cases
UNION ALL
SELECT 'Negative_Discount (< 0)', COUNT(*) FROM Fact_Sales WHERE Discount_Amount < 0
UNION ALL
SELECT 'Discount_Exceeds_Gross', COUNT(*) FROM Fact_Sales WHERE Discount_Amount > Gross_Sales
UNION ALL
SELECT 'Selling_Below_Cost (COGS > Net_Sales)', COUNT(*) FROM Fact_Sales WHERE COGS > Net_Sales;

-- Validation Check: Verify that no records where Qty_Returned > Quantity_Cases are mislabeled as 'No Return'.
select 
*
from Fact_Sales
where Qty_Returned > Quantity_Cases
and Return_Reason like 'N%'

/*
Investigation: Break down the 2,091 rows where Qty_Returned exceeds Quantity_Cases by Return_Reason.
Measures min/max excess cases (Qty_Returned - Quantity_Cases) to rule out extreme data entry anomalies.
Finding: Evenly distributed across Expired (713), Damaged (702), and Wrong Order (676), with a 1 to 8 case difference.
Decision: Retain rows as valid FMCG prior-invoice returns 
calculate Return Rate at an aggregated level (SUM/SUM) in reporting.
*/

SELECT
    Return_Reason,
    COUNT(*) AS Rows_Count,
    MIN(Qty_Returned - Quantity_Cases) AS Min_Diff,
    MAX(Qty_Returned - Quantity_Cases) AS Max_Diff
FROM Fact_Sales
WHERE Qty_Returned > Quantity_Cases
GROUP BY Return_Reason
ORDER BY Rows_Count DESC;

select top 10 *
from Fact_Sales


-- Investigation: Diagnose why COGS exceeds Net_Sales (13,638 rows)
-- Separates pricing/cost errors (COGS > Gross_Sales) from heavy discount/promotion losses.
SELECT
    CASE
        WHEN COGS > Gross_Sales THEN '1. Pricing/COGS Error (COGS > Gross)'
        WHEN Promo_Key IS NOT NULL AND Discount_Amount > 0 THEN '2. Promo-Driven Loss (Heavy Discount)'
        ELSE '3. Non-Promo Discount Loss'
    END AS Loss_Type,
    COUNT(*) AS Rows_Count,
    CAST(AVG((Discount_Amount * 100.0) / NULLIF(Gross_Sales, 0)) AS DECIMAL(10,2)) AS Avg_Discount_Pct,
    CAST(SUM(Net_Sales - COGS) AS DECIMAL(18,2)) AS Total_Gross_Loss
FROM Fact_Sales
WHERE COGS > Net_Sales
GROUP BY
    CASE
        WHEN COGS > Gross_Sales THEN '1. Pricing/COGS Error (COGS > Gross)'
        WHEN Promo_Key IS NOT NULL AND Discount_Amount > 0 THEN '2. Promo-Driven Loss (Heavy Discount)'
        ELSE '3. Non-Promo Discount Loss'
    END
ORDER BY Rows_Count DESC
-- Finding: 100% of the 13,638 negative-margin rows are Promo-Driven (0 pricing/COGS errors, 0 non-promo losses).
-- Average discount on these transactions is 28.32%, generating a direct gross loss of -360,707.10.
-- Decision: Retain all rows as valid business data; flag for deep-dive analysis in the Trade Promotion Effectiveness report.



-- Text Hygiene Check: Verified zero leading, trailing, or double spaces using DATALENGTH (0 rows affected).
with Cleaning As (
Select 
DATALENGTH(Order_Source) AS Before_Cleaning_O,
DATALENGTH(TRIM(Order_Source)) As After_Cleaning_O,
DATALENGTH(Return_Reason) AS Before_Cleaning_R,
DATALENGTH(TRIM(Return_Reason)) As After_Cleaning_R
from Fact_Sales
)
Select 
Before_Cleaning_O - After_Cleaning_O as Diff_O,
Before_Cleaning_R - After_Cleaning_R As Diff_R
from Cleaning
Where  Before_Cleaning_O - After_Cleaning_O > 0
Or Before_Cleaning_R - After_Cleaning_R > 0



-- date cleaning
Select 
MAX(Date_Key) as Last_Order,
MIN(Date_Key) AS First_order,
COUNT(Distinct Date_Key) as Unique_days
from Fact_Sales


-- Diagnose all date string formats stored inside Date_Key
SELECT
    CASE
        WHEN Date_Key LIKE '[0-9][0-9]/[0-9][0-9]/[0-9][0-9][0-9][0-9]' THEN 'DD/MM/YYYY (or MM/DD/YYYY)'
        WHEN Date_Key LIKE '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]' THEN 'YYYY-MM-DD'
        WHEN Date_Key LIKE '[0-9][0-9]-[0-9][0-9]-[0-9][0-9][0-9][0-9]' THEN 'DD-MM-YYYY'
        WHEN Date_Key LIKE '[0-9][0-9][0-9][0-9]/[0-9][0-9]/[0-9][0-9]' THEN 'YYYY/MM/DD'
        ELSE 'Other Format (Length: ' + CAST(LEN(Date_Key) AS VARCHAR) + ')'
    END AS Date_Format_Pattern,
    COUNT(*) AS Rows_Count,
    COUNT(DISTINCT Date_Key) AS Unique_Values,
    MIN(Date_Key) AS Sample_1,
    MAX(Date_Key) AS Sample_2
FROM Fact_Sales
GROUP BY
    CASE
        WHEN Date_Key LIKE '[0-9][0-9]/[0-9][0-9]/[0-9][0-9][0-9][0-9]' THEN 'DD/MM/YYYY (or MM/DD/YYYY)'
        WHEN Date_Key LIKE '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]' THEN 'YYYY-MM-DD'
        WHEN Date_Key LIKE '[0-9][0-9]-[0-9][0-9]-[0-9][0-9][0-9][0-9]' THEN 'DD-MM-YYYY'
        WHEN Date_Key LIKE '[0-9][0-9][0-9][0-9]/[0-9][0-9]/[0-9][0-9]' THEN 'YYYY/MM/DD'
        ELSE 'Other Format (Length: ' + CAST(LEN(Date_Key) AS VARCHAR) + ')'
    END
ORDER BY Rows_Count DESC;


-- Pre-check: Confirm 100% of slash-formatted dates parse cleanly as DD/MM/YYYY (Style 103)
SELECT COUNT(*) AS Failed_Conversions
FROM [dbo].[Fact_Sales]
WHERE Date_Key LIKE '__/__/____'
  AND TRY_CONVERT(DATE, Date_Key, 103) IS NULL;
/*
ÈíáÝ Úáì ßá ÇáÊæÇÑíÎ Çááí ãßÊæÈÉ ÈÇáÓáÇÔ (/)¡ æíÌÑøÈ íÞÑÃåÇ Úáì ÅäåÇ (íæã / ÔåÑ / ÓäÉ) —
æÃí ÊÇÑíÎ ãÇ íäÝÚÔ íÊÞÑÃ ßÏå (Òí ÊÇÑíÎ ãÞáæÈ Ýíå ÔåÑ 25¡ Ãæ ÊÇÑíÎ ãÓÊÍíá Òí 30 ÝÈÑÇíÑ)
ÈíÚÏøåæáß æíÞæáß Ýíå ßÇã æÇÍÏ ÈÇíÙ.
*/

-- Execute date standardization inside an uncommitted transaction
BEGIN TRANSACTION;

UPDATE Fact_Sales
SET Date_Key = CONVERT(VARCHAR(10), CONVERT(DATE, Date_Key, 103), 23)
WHERE Date_Key LIKE '__/__/____'



-- Verify date standardization: expect 2023-01-01 to 2026-04-01, 1,187 unique days, and 0 slash formats
SELECT
    MIN(Date_Key) AS First_Order,
    MAX(Date_Key) AS Last_Order,
    COUNT(DISTINCT Date_Key) AS Unique_Days,
    SUM(CASE WHEN Date_Key LIKE '__/__/____' THEN 1 ELSE 0 END) AS Remaining_Slash_Dates
FROM Fact_Sales


-- Check exact table names and data types of all Key columns across the database
SELECT
    TABLE_NAME,
    COLUMN_NAME,
    DATA_TYPE,
    CHARACTER_MAXIMUM_LENGTH
FROM INFORMATION_SCHEMA.COLUMNS
WHERE COLUMN_NAME LIKE '%Key%'
ORDER BY TABLE_NAME, COLUMN_NAME;  
-- fact_sales ---> Date_key is varchar 

-- Convert Date_Key from VARCHAR(20) to DATE NOT NULL to align with Fact_Market_Share and optimize Time Intelligence/Joins
ALTER TABLE Fact_Sales
ALTER COLUMN Date_Key DATE NOT NULL;

-- Verify updated data type
SELECT COLUMN_NAME, DATA_TYPE, IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = 'Fact_Sales'
  AND COLUMN_NAME = 'Date_Key'


--  Monthly distribution & active selling days (detect missing or partial months)
SELECT
    YEAR(Date_Key) AS Sales_Year,
    MONTH(Date_Key) AS Sales_Month,
    COUNT(*) AS Rows_Count,
    COUNT(DISTINCT Date_Key) AS Active_Days
FROM Fact_Sales
GROUP BY YEAR(Date_Key), MONTH(Date_Key)
ORDER BY Sales_Year, Sales_Month;
/*ÚáÔÇä ÇÊÇßÏ Çä ãÝíÔ Çí ÔåÑ ãÝÞæÏ Ýí Çí Óäå*/


-- Check 2: Referential Integrity (Orphan Keys Check across Dimension tables)
SELECT 'Orphan_Store_Keys' AS Check_Name, COUNT(*) AS Orphan_Count
FROM Fact_Sales f
LEFT JOIN Dim_Stores d ON f.Store_Key = d.Store_Key
WHERE d.Store_Key IS NULL

UNION ALL

SELECT 'Orphan_Product_Keys', COUNT(*)
FROM Fact_Sales f
LEFT JOIN Dim_Products d ON f.Product_Key = d.Product_Key
WHERE d.Product_Key IS NULL

UNION ALL

SELECT 'Orphan_Salesman_Keys', COUNT(*)
FROM Fact_Sales f
LEFT JOIN Dim_Salesmen d ON f.Salesman_Key = d.Salesman_Key
WHERE d.Salesman_Key IS NULL

UNION ALL

SELECT 'Orphan_Promo_Keys', COUNT(*)
FROM Fact_Sales f
LEFT JOIN Dim_Promotions d ON f.Promo_Key = d.Promo_Key
WHERE f.Promo_Key IS NOT NULL
  AND d.Promo_Key IS NULL;
-- Referential Integrity Check: Verified 0 orphan keys across Dim_Stores, Dim_Products, Dim_Salesmen, and Dim_Promotions.
-- Fact_Sales Cleaning & Validation


-- data cleaning on Fact_Visits

-- Check The Duplicates 
Select 
    Visit_ID,
    COUNT(*) as Total_rows
From Fact_Visits
Group By Visit_ID
Having  COUNT(*) > 1  -- there are no duplicates 


-- Check logical duplicates (same Salesman + Store + Date)
SELECT COUNT(*) AS Duplicate_Visit_Combos
FROM (
    SELECT Date_Key, Store_Key, Salesman_Key
    FROM Fact_Visits
    GROUP BY Date_Key, Store_Key, Salesman_Key
    HAVING COUNT(*) > 1
) t  --  111 Visit Duplicated 

-- Inspect sample duplicate visits side-by-side to compare duration, GPS, order status, and visit type
WITH Dup_Visits AS (
    SELECT
        *,
        COUNT(*) OVER (PARTITION BY Date_Key, Store_Key, Salesman_Key) AS Visit_Count
    FROM Fact_Visits
)
SELECT TOP 30 *
FROM Dup_Visits
WHERE Visit_Count > 1
ORDER BY Date_Key, Store_Key, Salesman_Key, Visit_ID;


-- Count how many duplicate combos are exact copies across all visit attributes
SELECT COUNT(*) AS Exact_Duplicate_Combos
FROM (
    SELECT
        Date_Key, Store_Key, Salesman_Key,
        Is_Ordered, OOS_Items_Count, Visit_Duration_Minutes,
        GPS_Distance_Check_Meters, Visit_Type
    FROM Fact_Visits
    GROUP BY
        Date_Key, Store_Key, Salesman_Key,
        Is_Ordered, OOS_Items_Count, Visit_Duration_Minutes,
        GPS_Distance_Check_Meters, Visit_Type
    HAVING COUNT(*) > 1
) t
-- Duplicate Check: Found 111 same-day (Date, Store, Salesman) revisit combos, but 0 exact duplicates across visit attributes.
-- Decision: Retain all records as legitimate same-day follow-up visits (re-verify after Date_Key standardization).



-- Check NULL counts across all columns in Fact_Visits (Vertical Format)
SELECT 'Visit_ID' AS Column_Name, COUNT(*) AS Null_Count FROM Fact_Visits WHERE Visit_ID IS NULL
UNION ALL
SELECT 'Date_Key', COUNT(*) FROM Fact_Visits WHERE Date_Key IS NULL
UNION ALL
SELECT 'Store_Key', COUNT(*) FROM Fact_Visits WHERE Store_Key IS NULL
UNION ALL
SELECT 'Salesman_Key', COUNT(*) FROM Fact_Visits WHERE Salesman_Key IS NULL
UNION ALL
SELECT 'Is_Ordered', COUNT(*) FROM Fact_Visits WHERE Is_Ordered IS NULL
UNION ALL
SELECT 'OOS_Items_Count', COUNT(*) FROM Fact_Visits WHERE OOS_Items_Count IS NULL
UNION ALL
SELECT 'Visit_Duration_Minutes', COUNT(*) FROM Fact_Visits WHERE Visit_Duration_Minutes IS NULL
UNION ALL
SELECT 'GPS_Distance_Check_Meters', COUNT(*) FROM Fact_Visits WHERE GPS_Distance_Check_Meters IS NULL
UNION ALL
SELECT 'Visit_Type', COUNT(*) FROM Fact_Visits WHERE Visit_Type IS NULL;


-- Diagnose date string formats 
SELECT
    CASE
        WHEN Date_Key LIKE '[0-9][0-9]/[0-9][0-9]/[0-9][0-9][0-9][0-9]' THEN 'DD/MM/YYYY (or MM/DD/YYYY)'
        WHEN Date_Key LIKE '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]' THEN 'YYYY-MM-DD'
        WHEN Date_Key LIKE '[0-9][0-9]-[0-9][0-9]-[0-9][0-9][0-9][0-9]' THEN 'DD-MM-YYYY'
        WHEN Date_Key LIKE '[0-9][0-9][0-9][0-9]/[0-9][0-9]/[0-9][0-9]' THEN 'YYYY/MM/DD'
        ELSE 'Other Format (Length: ' + CAST(LEN(Date_Key) AS VARCHAR) + ')'
    END AS Date_Format_Pattern,
    COUNT(*) AS Rows_Count,
    COUNT(DISTINCT Date_Key) AS Unique_Values,
    MIN(Date_Key) AS Sample_1,
    MAX(Date_Key) AS Sample_2
FROM Fact_Visits
GROUP BY
    CASE
        WHEN Date_Key LIKE '[0-9][0-9]/[0-9][0-9]/[0-9][0-9][0-9][0-9]' THEN 'DD/MM/YYYY (or MM/DD/YYYY)'
        WHEN Date_Key LIKE '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]' THEN 'YYYY-MM-DD'
        WHEN Date_Key LIKE '[0-9][0-9]-[0-9][0-9]-[0-9][0-9][0-9][0-9]' THEN 'DD-MM-YYYY'
        WHEN Date_Key LIKE '[0-9][0-9][0-9][0-9]/[0-9][0-9]/[0-9][0-9]' THEN 'YYYY/MM/DD'
        ELSE 'Other Format (Length: ' + CAST(LEN(Date_Key) AS VARCHAR) + ')'
    END
ORDER BY Rows_Count DESC;

-- update the date datatype to date instade of varchar
ALTER TABLE Fact_Visits
ALTER COLUMN Date_Key DATE NOT NULL

--  Numeric Range Check (MIN / MAX)
SELECT
    MIN(OOS_Items_Count) AS Min_OOS,
    MAX(OOS_Items_Count) AS Max_OOS,
    MIN(Visit_Duration_Minutes) AS Min_Duration,
    MAX(Visit_Duration_Minutes) AS Max_Duration,
    MIN(GPS_Distance_Check_Meters) AS Min_GPS,
    MAX(GPS_Distance_Check_Meters) AS Max_GPS
FROM Fact_Visits


--  Business Logic Anomalies 
SELECT 'Invalid_Is_Ordered' AS Check_Name, COUNT(*) AS Issue_Count FROM Fact_Visits WHERE Is_Ordered NOT IN (0, 1)
UNION ALL
SELECT 'Negative_OOS', COUNT(*) FROM Fact_Visits WHERE OOS_Items_Count < 0
UNION ALL
SELECT 'Zero_Or_Negative_Duration', COUNT(*) FROM Fact_Visits WHERE Visit_Duration_Minutes <= 0
UNION ALL
SELECT 'Extreme_Duration_Over_4Hrs', COUNT(*) FROM Fact_Visits WHERE Visit_Duration_Minutes > 240
UNION ALL
SELECT 'Negative_GPS', COUNT(*) FROM Fact_Visits WHERE GPS_Distance_Check_Meters < 0
UNION ALL
SELECT 'High_GPS_Over_500m', COUNT(*) FROM Fact_Visits WHERE GPS_Distance_Check_Meters > 500;

-- Text Hygiene & Categorical Consistency
SELECT COUNT(*) AS Dirty_Spaces_Visit_Type
FROM Fact_Visits
WHERE DATALENGTH(Visit_Type) > DATALENGTH(TRIM(Visit_Type))
   OR Visit_Type LIKE '%  %';

SELECT Visit_Type, COUNT(*) AS Rows_Count
FROM Fact_Visits
GROUP BY Visit_Type
ORDER BY Rows_Count DESC


-- update the data Type 
alter table Fact_Visits
alter column Is_Ordered char(10)


-- replace all 0 and 1 in is order with yes and no 
update Fact_Visits
set Is_Ordered = 'Yes'
Where Is_Ordered = 1

update Fact_Visits
set Is_Ordered = 'No'
Where Is_Ordered = '0'


-- Check if is_order is updated or not 
Select 
    Is_Ordered,
    COUNT(*) as Order_Dist
from Fact_Visits 
Group by Is_Ordered


-- Referential Integrity (Orphan Keys)
SELECT 'Orphan_Store_Keys' AS Check_Name, COUNT(*) AS Orphan_Count
FROM Fact_Visits v
LEFT JOIN Dim_Stores s ON v.Store_Key = s.Store_Key
WHERE s.Store_Key IS NULL
UNION ALL
SELECT 'Orphan_Salesman_Keys', COUNT(*)
FROM Fact_Visits v
LEFT JOIN Dim_Salesmen sm ON v.Salesman_Key = sm.Salesman_Key
WHERE sm.Salesman_Key IS NULL


-- data cleaning on Fact_Market_Share

-- Check Thr Data Types
select 
*
from INFORMATION_SCHEMA.COLUMNS
where TABLE_NAME = 'Fact_Market_Share'


-- Check NULL values across all columns in Fact_Market_Share (Single Table Scan)

SELECT 'Date Key' as Column_name, SUM(CASE WHEN Date_Key IS NULL THEN 1 ELSE 0 END ) as null_values FROM Fact_Market_Share
UNION ALL
SELECT 'Region key' as Column_name, SUM(CASE WHEN Region_Key IS NULL THEN 1 ELSE 0 END ) as null_values FROM Fact_Market_Share
UNION ALL
SELECT 'Brand name' as Column_name, SUM(CASE WHEN Brand_Name IS NULL THEN 1 ELSE 0 END ) as null_values FROM Fact_Market_Share
UNION ALL
SELECT 'Volume_Share_Percentage' as Column_name, SUM(CASE WHEN Volume_Share_Percentage IS NULL THEN 1 ELSE 0 END ) as null_values FROM Fact_Market_Share
UNION ALL
SELECT 'Value_Share_Percentage' as Column_name, SUM(CASE WHEN Value_Share_Percentage IS NULL THEN 1 ELSE 0 END ) as null_values FROM Fact_Market_Share
UNION ALL 
SELECT 'Competitor_Price' as Column_name, SUM(CASE WHEN Competitor_Price IS NULL THEN 1 ELSE 0 END ) as null_values FROM Fact_Market_Share
UNION ALL
SELECT 'Availability_Status' as Column_name, SUM(CASE WHEN Availability_Status IS NULL THEN 1 ELSE 0 END ) as null_values FROM Fact_Market_Share
UNION ALL
SELECT 'Shelf_Space_Share' as Column_name, SUM(CASE WHEN Shelf_Space_Share IS NULL THEN 1 ELSE 0 END ) as null_values FROM Fact_Market_Share


-- Check The Duplicates 
Select 
    COUNT(*) AS Row_Counts ,
    Date_Key,
    Region_Key,
    Brand_Name,
    Volume_Share_Percentage,
    Value_Share_Percentage,
    Competitor_Price,
    Availability_Status,
    Shelf_Space_Share
    from Fact_Market_Share
Group by
    Date_Key,
    Region_Key,
    Brand_Name,
    Volume_Share_Percentage,
    Value_Share_Percentage,
    Competitor_Price,
    Availability_Status,
    Shelf_Space_Share
Having COUNT(*) > 1
-- There are No Duplicates 


-- -- Check Grain / Logical Duplicates (Date + Region + Brand)
Select 
    Date_Key,
    Region_Key,
    Brand_Name,
    Count(*) as Row_counts 
from Fact_Market_Share
Group by 
    Date_Key,
    Region_Key,
    Brand_Name
Having Count(*) > 1
-- Finding: 0 duplicate combinations found (table grain is strictly unique per Date + Region + Brand).


-- 100% Share Rule Check: Verify if combined brand shares per (Date + Region) sum to 100%
;With Region_Shares AS 
(
select 
    Date_Key,
    Region_Key,
    SUM(Volume_Share_Percentage) as Total_Volume_Share ,
    SUM(Value_Share_Percentage) as Total_Value_Share ,
    SUM(Shelf_Space_Share) As Total_Shelf_Share
from Fact_Market_Share
Group by Date_Key,Region_Key
)
    Select 
    MIN(Total_Shelf_Share) as Min_Shelf,
    MAX(Total_Shelf_Share) as Max_shelf,
    MIN(Total_Value_Share) as Min_value,
    MAX(Total_Value_Share) as max_value,
    MIN(Total_Volume_Share) as Min_Volume,
    MAX(Total_Volume_Share) as Max_Volume
From Region_Shares
-- Finding: Totals range from 53.39% to 227.65% (Volume), 55.45% to 238.52% (Value), and 79.30% to 292.50% (Shelf).
-- Decision: Shares were logged independently per brand; requires normalization (Brand Share / Region-Day Total * 100) in reporting layer.


--  Availability Consistency Check: Verify if Availability_Status = 'No' rows have zero share/shelf values
select 
    Availability_Status,
    COUNT(*) as Total_Rows,
    MIN(Volume_Share_Percentage) as min_volume,
    MAX(Volume_Share_Percentage) as max_Volume,
    MIN(Shelf_Space_Share) as min_shelf,
    MAX(Shelf_Space_Share) as max_Shelf,
    MIN(Value_Share_Percentage) as min_value,
    MAX(Value_Share_Percentage) as max_value
from Fact_Market_Share
Group by Availability_Status
-- Finding: 1,010 'No' rows (~10%) carry active Volume (2.02%–39.83%) and Shelf (5.00%–49.90%) shares, identical in range to 'Yes' rows (8,790).
-- Decision: Flagged as a data quality contradiction (status recorded independently); retain raw rows and handle in final cleaning/reporting view.



-- Brand Distribution & Competitor Pricing Check: Verify distinct brand names, row balance, and price boundaries
-- Finding: 7 clean brands with no spelling anomalies; Competitor_Price strictly bounded between 10.00 and 30.00 (no zeros/negatives).
-- Decision: Retain all records; brand catalog and pricing values are technically clean.
SELECT
    Brand_Name,
    COUNT(*)              AS Total_Rows,
    MIN(Competitor_Price) AS Min_Price,
    MAX(Competitor_Price) AS Max_Price
FROM Fact_Market_Share
GROUP BY Brand_Name
ORDER BY Brand_Name


--  Temporal & Geographic Coverage Check: Inspect reporting period, date frequency, and active regions
-- Finding: Covers 2023-01-01 to 2026-04-01 across 40 distinct dates (40 consecutive months) and 35 distinct regions (40 x 35 x 7 = 9,800 rows).
-- Decision: Confirmed complete monthly snapshot matrix with zero missing month-region-brand combinations.
SELECT
    MIN(Date_Key)              AS First_Date,
    MAX(Date_Key)              AS Last_Date,
    COUNT(DISTINCT Date_Key)   AS Dates_Count,
    COUNT(DISTINCT Region_Key) AS Regions_Count
FROM Fact_Market_Share


--  Referential Integrity Check (Orphan Region Keys): Verify all Region_Key values exist in Dim_Geography
-- Finding: 0 orphan Region_Key records found (100% match against the 35 regions in Dim_Geography).
SELECT
    COUNT(*) AS Orphan_Region_Keys
FROM Fact_Market_Share f
LEFT JOIN Dim_Geography g
    ON g.Region_Key = f.Region_Key
WHERE g.Region_Key IS NULL


--  Monthly Snapshot Day Check: Confirm all 40 reporting dates consistently fall on Day 1 of each month
-- Finding: Verify that Day_Num = 1 accounts for all 9,800 rows (consistent start-of-month grain).
SELECT
    DAY(Date_Key) AS Day_Num,
    COUNT(*)      AS Rows_Count
FROM Fact_Market_Share
GROUP BY DAY(Date_Key)



-- Schema Enhancement: Add normalized share columns to preserve raw data while enabling 100%-capped reporting
ALTER TABLE Fact_Market_Share
ADD
    Norm_Volume_Share  DECIMAL(5,2),
    Norm_Value_Share   DECIMAL(5,2),
    Norm_Shelf_Share   DECIMAL(5,2)


-- Share Normalization (Uncommitted Transaction): Rescale Volume, Value, and Shelf shares to sum to 100% per (Date + Region)
    BEGIN TRANSACTION;

;WITH Region_Shares AS
(
select 
    Date_Key,
    Region_Key,
    SUM(Volume_Share_Percentage) as Total_Volume_Share ,
    SUM(Value_Share_Percentage) as Total_Value_Share ,
    SUM(Shelf_Space_Share) As Total_Shelf_Share
from Fact_Market_Share
Group by Date_Key,Region_Key
)
UPDATE f
SET
    f.Norm_Volume_Share = ROUND((f.Volume_Share_Percentage * 100.0) / rs.Total_Volume_Share, 2),
    f.Norm_Value_Share  = ROUND((f.Value_Share_Percentage * 100) / rs.Total_Value_Share , 2), 
    f.Norm_Shelf_Share  = ROUND((f.Shelf_Space_Share * 100) / rs.Total_Shelf_Share , 2)
FROM Fact_Market_Share f
INNER JOIN Region_Shares rs
    ON f.Date_Key   = rs.Date_Key
   AND f.Region_Key = rs.Region_Key;
-- Note: Availability_Status = 'No' rows (1,010 rows) are retained in normalization and flagged as a Data Quality recommendation.


-- Verify Normalized Shares: confirm every (Date + Region) sums to ~100% and 0 NULLs exist before COMMIT
;WITH Normalized_Shares AS
(
    SELECT
        Date_Key,
        Region_Key,
        SUM(Norm_Volume_Share) AS Total_Norm_Volume,
        SUM(Norm_Value_Share)  AS Total_Norm_Value,
        SUM(Norm_Shelf_Share)  AS Total_Norm_Shelf,
        SUM(
            CASE
                WHEN Norm_Volume_Share IS NULL
                  OR Norm_Value_Share  IS NULL
                  OR Norm_Shelf_Share  IS NULL THEN 1
                ELSE 0
            END
        ) AS Null_Rows
    FROM Fact_Market_Share
    GROUP BY Date_Key, Region_Key
)
SELECT
    MIN(Total_Norm_Volume) AS Min_Norm_Volume,
    MAX(Total_Norm_Volume) AS Max_Norm_Volume,
    MIN(Total_Norm_Value)  AS Min_Norm_Value,
    MAX(Total_Norm_Value)  AS Max_Norm_Value,
    MIN(Total_Norm_Shelf)  AS Min_Norm_Shelf,
    MAX(Total_Norm_Shelf)  AS Max_Norm_Shelf,
    SUM(Null_Rows)         AS Total_Null_Rows
FROM Normalized_Shares;
-- Finding: All 3 normalized metrics strictly range between 99.98% and 100.02% (expected rounding variance across 7 brands) with 0 NULLs.


-- Finalize Normalization Update
COMMIT TRANSACTION;

-- Fact_Targets Cleaning 

Select top 10 * from Fact_Targets

select 
DATA_TYPE,
IS_NULLABLE,
COLUMN_NAME
from INFORMATION_SCHEMA.COLUMNS
Where TABLE_NAME = 'Fact_Targets'



--  Comprehensive Profile Check: Row count, NULLs, coverage, date range, and target boundaries
SELECT
    COUNT(*)  AS Total_Rows,
    SUM(CASE WHEN Salesman_Key IS NULL THEN 1 ELSE 0 END) AS Null_Salesman,
    SUM(CASE WHEN Target_Month IS NULL THEN 1 ELSE 0 END) AS Null_Month,
    SUM(CASE WHEN Target_Amount_EGP IS NULL THEN 1 ELSE 0 END) AS Null_Amount,
    COUNT(DISTINCT Salesman_Key) AS Distinct_Salesmen,
    COUNT(DISTINCT Target_Month) AS Distinct_Months,
    MIN(Target_Month) AS First_Month,
    MAX(Target_Month) AS Last_Month,
    MIN(Target_Amount_EGP) AS Min_Target,
    MAX(Target_Amount_EGP) AS Max_Target
FROM Fact_Targets


--  Grain / Logical Duplicate Check: Ensure each salesman has only 1 target per month
SELECT
    Salesman_Key,
    Target_Month,
    COUNT(*) AS Row_Count
FROM Fact_Targets
GROUP BY
    Salesman_Key,
    Target_Month
HAVING COUNT(*) > 1

-- Referential Integrity Check: Verify all Salesman_Key values exist in Dim_Salesmen
SELECT
    COUNT(*) AS Orphan_Salesman_Keys
FROM Fact_Targets t
LEFT JOIN Dim_Salesmen s
    ON t.Salesman_Key = s.Salesman_Key
WHERE s.Salesman_Key IS NULL




