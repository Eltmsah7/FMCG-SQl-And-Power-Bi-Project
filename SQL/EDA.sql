-- 1. What is the overall sales, margin, discount, and return performance by year?
SELECT
    YEAR(Date_Key) AS Sales_Year,
    COUNT(*) AS Total_Transactions,
    SUM(Quantity_Cases) AS Total_Cases_Sold,
    SUM(Qty_Returned) AS Total_Cases_Returned,
    CAST(SUM(Qty_Returned) * 100.0 / NULLIF(SUM(Quantity_Cases), 0) AS DECIMAL(5,2)) AS Return_Rate_Pct,
    CAST(SUM(Gross_Sales) AS DECIMAL(18,2)) AS Total_Gross_Sales,
    CAST(SUM(Discount_Amount) AS DECIMAL(18,2)) AS Total_Discounts,
    CAST(SUM(Discount_Amount) * 100.0 / NULLIF(SUM(Gross_Sales), 0) AS DECIMAL(5,2)) AS Avg_Discount_Pct,
    CAST(SUM(Net_Sales) AS DECIMAL(18,2)) AS Total_Net_Sales,
    CAST(SUM(COGS) AS DECIMAL(18,2)) AS Total_COGS,
    CAST(SUM(Net_Sales - COGS) AS DECIMAL(18,2)) AS Gross_Profit,
    CAST(SUM(Net_Sales - COGS) * 100.0 / NULLIF(SUM(Net_Sales), 0) AS DECIMAL(5,2)) AS Gross_Margin_Pct
FROM Fact_Sales
GROUP BY YEAR(Date_Key)
ORDER BY Sales_Year;


-- 2. How do sales, margins, discounts, and wrong-order returns compare across order channels?
SELECT
    Order_Source,
    COUNT(*) AS Total_Txns,
    CAST(SUM(Net_Sales) AS DECIMAL(18,2)) AS Total_Net_Sales,
    CAST(SUM(Discount_Amount) * 100.0 / NULLIF(SUM(Gross_Sales), 0) AS DECIMAL(5,2)) AS Avg_Discount_Pct,
    CAST(SUM(Net_Sales - COGS) * 100.0 / NULLIF(SUM(Net_Sales), 0) AS DECIMAL(5,2)) AS Gross_Margin_Pct,
    CAST(SUM(Qty_Returned) * 100.0 / NULLIF(SUM(Quantity_Cases), 0) AS DECIMAL(5,2)) AS Total_Return_Rate_Pct,
    SUM(CASE WHEN Return_Reason = 'Wrong Order' THEN 1 ELSE 0 END) AS Wrong_Order_Txns
FROM Fact_Sales
GROUP BY Order_Source
ORDER BY Total_Net_Sales DESC;


-- 3. Are monthly sales targets aligned with actual daily sales run rates?
;WITH Monthly_Sales_Report AS (
    SELECT
        DATETRUNC(MONTH, Date_Key) AS First_Of_Month,
        SUM(Net_Sales) AS Net_Sales,
        COUNT(DISTINCT Date_Key) AS Active_Days
    FROM Fact_Sales
    GROUP BY DATETRUNC(MONTH, Date_Key)
),
Monthly_Targets AS (
    SELECT
        Target_Month,
        SUM(Target_Amount_EGP) AS Total_Target
    FROM Fact_Targets
    GROUP BY Target_Month
)
SELECT
    t.Target_Month,
    CAST(ms.Net_Sales AS DECIMAL(18,2)) AS Actual_Net_Sales,
    CAST(t.Total_Target AS DECIMAL(18,2)) AS Total_Target,
    CAST(ms.Net_Sales - t.Total_Target AS DECIMAL(18,2)) AS Target_Variance,
    CAST((ms.Net_Sales * 100.0) / NULLIF(t.Total_Target, 0) AS DECIMAL(6,2)) AS Achievement_Pct,
    ms.Active_Days,
    CAST(ms.Net_Sales / NULLIF(ms.Active_Days, 0) AS DECIMAL(18,2)) AS Avg_Daily_Sales,
    CAST(t.Total_Target / NULLIF(ms.Active_Days, 0) AS DECIMAL(18,2)) AS Avg_Daily_Target
FROM Monthly_Targets t
LEFT JOIN Monthly_Sales_Report ms
    ON t.Target_Month = ms.First_Of_Month
ORDER BY Achievement_Pct ASC;


-- 4. Which promotions drive direct gross losses, and at what discount level do margins turn negative?
SELECT
    p.Promo_Key,
    p.Promo_Name,
    p.Promo_Objective,
    CAST(p.Discount_Percentage * 100.0 AS DECIMAL(5,2)) AS Discount_Pct,
    COUNT(*) AS Total_Txns,
    SUM(CASE WHEN f.COGS > f.Net_Sales THEN 1 ELSE 0 END) AS Loss_Making_Txns,
    CAST(SUM(f.Net_Sales) AS DECIMAL(18,2)) AS Total_Net_Sales,
    CAST(SUM(f.Net_Sales - f.COGS) AS DECIMAL(18,2)) AS Net_Gross_Profit,
    CAST(SUM(f.Net_Sales - f.COGS) * 100.0 / NULLIF(SUM(f.Net_Sales), 0) AS DECIMAL(5,2)) AS Gross_Margin_Pct,
    CAST(SUM(CASE WHEN f.COGS > f.Net_Sales THEN f.Net_Sales - f.COGS ELSE 0 END) AS DECIMAL(18,2)) AS Direct_Loss_EGP
FROM Fact_Sales f
INNER JOIN Dim_Promotions p
    ON f.Promo_Key = p.Promo_Key
GROUP BY
    p.Promo_Key,
    p.Promo_Name,
    p.Promo_Objective,
    p.Discount_Percentage
ORDER BY Direct_Loss_EGP ASC, Gross_Margin_Pct ASC;


-- 5. Are promotions staying within their planned timelines and approved budgets?
SELECT
    p.Promo_Key,
    p.Promo_Name,
    MIN(f.Date_Key) AS First_Applied_Date,
    MAX(f.Date_Key) AS Last_Applied_Date,
    COUNT(DISTINCT DATETRUNC(MONTH, f.Date_Key)) AS Active_Months,
    CAST(p.Promo_Budget AS DECIMAL(18,2)) AS Approved_Budget,
    CAST(SUM(f.Discount_Amount) AS DECIMAL(18,2)) AS Actual_Discount_Spend,
    CAST(SUM(f.Discount_Amount) - p.Promo_Budget AS DECIMAL(18,2)) AS Budget_Overrun_EGP,
    CAST(SUM(f.Discount_Amount) / NULLIF(p.Promo_Budget, 0) AS DECIMAL(10,2)) AS Budget_Multiple_X
FROM Fact_Sales f
INNER JOIN Dim_Promotions p
    ON f.Promo_Key = p.Promo_Key
WHERE p.Promo_Key <> 1
GROUP BY
    p.Promo_Key,
    p.Promo_Name,
    p.Promo_Budget
ORDER BY Budget_Multiple_X DESC;


-- 6. Were promo discounts applied accurately, was Min_Qty enforced, and is this across all salesmen and channels?
SELECT
    COUNT(*) AS Total_Promo_Txns,
    SUM(CASE WHEN f.Discount_Amount = 0 THEN 1 ELSE 0 END) AS Zero_Discount_Txns,
    SUM(CASE WHEN ABS(f.Discount_Amount - (f.Gross_Sales * p.Discount_Percentage)) > 0.05 THEN 1 ELSE 0 END) AS Discount_Rate_Mismatch,
    SUM(CASE WHEN f.Quantity_Cases < p.Min_Qty_To_Apply THEN 1 ELSE 0 END) AS Min_Qty_Violations,
    COUNT(DISTINCT f.Salesman_Key) AS Distinct_Salesmen,
    COUNT(DISTINCT f.Order_Source) AS Distinct_Channels
FROM Fact_Sales f
INNER JOIN Dim_Promotions p
    ON f.Promo_Key = p.Promo_Key
WHERE f.Promo_Key <> 1;


-- 7. Are salesmen logging remote check-ins (>500m), and how does GPS distance impact strike rate, duration, and OOS?
;WITH Visit_GPS_Tiers AS (
    SELECT
        CASE
            WHEN GPS_Distance_Check_Meters <= 100 THEN '1. Valid GPS (<= 100m)'
            WHEN GPS_Distance_Check_Meters <= 500 THEN '2. Warning GPS (101-500m)'
            ELSE '3. High Risk / Ghost (> 500m)'
        END AS GPS_Tier,
        TRIM(Is_Ordered) AS Is_Ordered_Clean,
        Visit_Duration_Minutes,
        OOS_Items_Count
    FROM Fact_Visits
)
SELECT
    GPS_Tier,
    COUNT(*) AS Total_Visits,
    CAST(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER() AS DECIMAL(5,2)) AS Visit_Share_Pct,
    CAST(SUM(CASE WHEN Is_Ordered_Clean = 'Yes' THEN 1 ELSE 0 END) * 100.0 / COUNT(*) AS DECIMAL(5,2)) AS Strike_Rate_Pct,
    CAST(AVG(CAST(Visit_Duration_Minutes AS FLOAT)) AS DECIMAL(5,2)) AS Avg_Duration_Min,
    CAST(AVG(CAST(OOS_Items_Count AS FLOAT)) AS DECIMAL(5,2)) AS Avg_OOS_Items
FROM Visit_GPS_Tiers
GROUP BY GPS_Tier
ORDER BY GPS_Tier;


-- 8. How do brands compare in normalized market share, pricing, availability, and shelf space efficiency?
SELECT
    Brand_Name,
    CAST(AVG(Competitor_Price) AS DECIMAL(10,2)) AS Avg_Price_EGP,
    CAST(SUM(CASE WHEN TRIM(Availability_Status) = 'Yes' THEN 1 ELSE 0 END) * 100.0 / COUNT(*) AS DECIMAL(5,2)) AS Availability_Pct,
    CAST(AVG(Norm_Volume_Share) AS DECIMAL(5,2)) AS Avg_Volume_Share_Pct,
    CAST(AVG(Norm_Value_Share) AS DECIMAL(5,2)) AS Avg_Value_Share_Pct,
    CAST(AVG(Norm_Shelf_Share) AS DECIMAL(5,2)) AS Avg_Shelf_Share_Pct,
    CAST(AVG(Norm_Value_Share) - AVG(Norm_Shelf_Share) AS DECIMAL(5,2)) AS Value_vs_Shelf_Gap,
    CAST(AVG(Norm_Value_Share) / NULLIF(AVG(Norm_Shelf_Share), 0) AS DECIMAL(5,2)) AS Shelf_Efficiency_Index
FROM Fact_Market_Share
GROUP BY Brand_Name
ORDER BY Avg_Value_Share_Pct DESC;

