/*
=========================================================
Project: AdventureWorks Sales Performance Analysis

Objective:
Analyse AdventureWorks sales performance, identify the
key drivers of revenue, evaluate performance across
products, customers, territories and salespeople, and
provide actionable business recommendations.

Key Business Questions:
1. How has sales performance changed over time?
2. What products and product categories drive revenue?
3. Where and from whom is revenue generated?
4. How is the sales team performing against sales targets?

Author: Maryam Gholamdoust
=========================================================
*/

USE AdventureWorks2022;
GO


/* =====================================================
   01. DATA UNDERSTANDING & QUALITY CHECKS
   ===================================================== */

-- 1.1 Key table sizes
SELECT
    'SalesOrderHeader' AS TableName,
    COUNT(*) AS TotalRows
FROM Sales.SalesOrderHeader

UNION ALL
SELECT 'SalesOrderDetail', COUNT(*)
FROM Sales.SalesOrderDetail

UNION ALL
SELECT 'Customer', COUNT(*)
FROM Sales.Customer

UNION ALL
SELECT 'Product', COUNT(*)
FROM Production.Product

UNION ALL
SELECT 'Person', COUNT(*)
FROM Person.Person;


/*
Finding:
SalesOrderHeader : 31,465
SalesOrderDetail : 121,317
Customer         : 19,820
Product          : 504
Person           : 19,972
*/


-- 1.2 NULL checks for critical sales fields
SELECT
    COUNT(*) AS TotalRows,
    SUM(CASE WHEN OrderDate IS NULL THEN 1 ELSE 0 END) AS NullOrderDate,
    SUM(CASE WHEN CustomerID IS NULL THEN 1 ELSE 0 END) AS NullCustomerID,
    SUM(CASE WHEN SalesPersonID IS NULL THEN 1 ELSE 0 END) AS NullSalesPersonID,
    SUM(CASE WHEN TerritoryID IS NULL THEN 1 ELSE 0 END) AS NullTerritoryID,
    SUM(CASE WHEN SubTotal IS NULL THEN 1 ELSE 0 END) AS NullSubTotal,
    SUM(CASE WHEN TotalDue IS NULL THEN 1 ELSE 0 END) AS NullTotalDue
FROM Sales.SalesOrderHeader;


/*
Finding:
SalesPersonID contains 27,659 NULL values.
These records were retained because they represent valid
business scenarios where an order was not assigned to a salesperson.
*/


-- 1.3 Duplicate order check
SELECT
    SalesOrderID,
    COUNT(*) AS DuplicateCount
FROM Sales.SalesOrderHeader
GROUP BY SalesOrderID
HAVING COUNT(*) > 1;


/*
Finding:
No duplicate SalesOrderID values were identified.
*/


-- 1.4 Invalid date check
SELECT
    SalesOrderID,
    OrderDate,
    DueDate,
    ShipDate
FROM Sales.SalesOrderHeader
WHERE DueDate < OrderDate
   OR ShipDate < OrderDate;


/*
Finding:
No invalid order or shipping date sequences were identified.
*/


-- 1.5 Validate sales detail values
SELECT *
FROM Sales.SalesOrderDetail
WHERE OrderQty <= 0;

SELECT *
FROM Sales.SalesOrderDetail
WHERE UnitPrice < 0;

SELECT *
FROM Sales.SalesOrderDetail
WHERE UnitPriceDiscount < 0
   OR UnitPriceDiscount > 1;


/*
Finding:
No invalid quantities, negative prices or invalid discount
percentages were identified.
*/


-- 1.6 Validate LineTotal calculation
SELECT
    SalesOrderID,
    SalesOrderDetailID,
    OrderQty,
    UnitPrice,
    UnitPriceDiscount,
    LineTotal,
    OrderQty * UnitPrice * (1 - UnitPriceDiscount) AS CalculatedLineTotal
FROM Sales.SalesOrderDetail
WHERE ABS(
    LineTotal -
    (OrderQty * UnitPrice * (1 - UnitPriceDiscount))
) > 0.01;


/*
Finding:
No material differences were found between stored and
calculated LineTotal values.
*/


/* =====================================================
   02. BUSINESS QUESTION 1
   HOW HAS SALES PERFORMANCE CHANGED OVER TIME?
   ===================================================== */

-- 2.1 Overall Sales KPIs
SELECT
    SUM(SubTotal) AS TotalSales,
    COUNT(*) AS TotalOrders,
    AVG(SubTotal) AS AverageOrderValue,
    MAX(SubTotal) AS MaxOrderValue,
    MIN(SubTotal) AS MinOrderValue
FROM Sales.SalesOrderHeader;


/*
Results:
Total Sales         : $109.85M
Total Orders        : 31,465
Average Order Value : $3,491
Maximum Order Value : $163,930
Minimum Order Value : $1.37
*/


-- 2.2 Annual sales performance
SELECT
    YEAR(OrderDate) AS OrderYear,
    SUM(SubTotal) AS TotalSales,
    COUNT(*) AS TotalOrders,
    AVG(SubTotal) AS AverageOrderValue
FROM Sales.SalesOrderHeader
GROUP BY YEAR(OrderDate)
ORDER BY OrderYear;


/*
Data Coverage:
2011: May - December
2012: Full year
2013: Full year
2014: January - June

Insight:
2012 and 2013 provide the most reliable full-year comparison.
2011 and 2014 should be interpreted cautiously because they
represent partial years.
*/


-- 2.3 Monthly sales performance by year
SELECT
    YEAR(OrderDate) AS OrderYear,
    MONTH(OrderDate) AS MonthNumber,
    DATENAME(MONTH, OrderDate) AS MonthName,
    SUM(SubTotal) AS TotalSales,
    COUNT(*) AS TotalOrders,
    AVG(SubTotal) AS AverageOrderValue
FROM Sales.SalesOrderHeader
GROUP BY
    YEAR(OrderDate),
    MONTH(OrderDate),
    DATENAME(MONTH, OrderDate)
ORDER BY
    OrderYear,
    MonthNumber;


/*
Insight:
Order volume increased substantially during the second half
of 2013 while average order value declined.

This suggests that sales growth during this period was increasingly
supported by a larger number of lower-value orders.
*/


/* =====================================================
   03. BUSINESS QUESTION 2
   WHAT PRODUCTS AND CATEGORIES DRIVE REVENUE?
   ===================================================== */

-- 3.1 Top 10 products by revenue
SELECT TOP (10)
    p.Name AS ProductName,
    SUM(d.LineTotal) AS TotalSales
FROM Sales.SalesOrderDetail AS d
INNER JOIN Production.Product AS p
    ON d.ProductID = p.ProductID
GROUP BY p.Name
ORDER BY TotalSales DESC;


/*
Insight:
High-value bicycle models, particularly the Mountain-200
series, dominate the highest-revenue products.
*/


-- 3.2 Top 10 products by quantity sold
SELECT TOP (10)
    p.Name AS ProductName,
    SUM(d.OrderQty) AS TotalQuantitySold
FROM Sales.SalesOrderDetail AS d
INNER JOIN Production.Product AS p
    ON d.ProductID = p.ProductID
GROUP BY p.Name
ORDER BY TotalQuantitySold DESC;


/*
Insight:
High sales volume does not necessarily translate into high revenue.

Premium bicycles dominate revenue rankings, while accessories
and apparel dominate unit sales.
*/


-- 3.3 Sales by product category
SELECT
    pc.Name AS CategoryName,
    SUM(d.LineTotal) AS TotalSales,
    SUM(d.OrderQty) AS TotalQuantitySold
FROM Sales.SalesOrderDetail AS d
INNER JOIN Production.Product AS p
    ON d.ProductID = p.ProductID
INNER JOIN Production.ProductSubcategory AS ps
    ON p.ProductSubcategoryID = ps.ProductSubcategoryID
INNER JOIN Production.ProductCategory AS pc
    ON ps.ProductCategoryID = pc.ProductCategoryID
GROUP BY pc.Name
ORDER BY TotalSales DESC;


/*
Insight:
Bikes are the dominant revenue-generating category,
producing approximately $94.65M in sales.

Clothing and Accessories record relatively high sales volumes
but substantially lower revenue.

Recommendation:
Maintain strong availability of high-revenue bicycle models
and investigate cross-selling opportunities between bicycles
and high-volume accessories or apparel.
*/


/* =====================================================
   04. BUSINESS QUESTION 3
   WHERE AND FROM WHOM IS REVENUE GENERATED?
   ===================================================== */

-- 4.1 Top store customers
SELECT TOP (10)
    c.CustomerID,
    s.Name AS StoreName,
    SUM(h.SubTotal) AS TotalSales,
    COUNT(*) AS TotalOrders,
    AVG(h.SubTotal) AS AverageOrderValue
FROM Sales.SalesOrderHeader AS h
INNER JOIN Sales.Customer AS c
    ON h.CustomerID = c.CustomerID
INNER JOIN Sales.Store AS s
    ON c.StoreID = s.BusinessEntityID
GROUP BY
    c.CustomerID,
    s.Name
ORDER BY TotalSales DESC;


/*
Insight:
Brakes and Gears generated the highest revenue among store customers.

Most top store customers placed a similar number of orders,
indicating that differences in customer value are largely driven
by order value rather than order frequency.

Outdoor Equipment Store is particularly notable because it
generated a very high average order value despite fewer orders.
*/


-- 4.2 Territory performance
SELECT
    t.Name AS TerritoryName,
    t.CountryRegionCode AS Country,
    t.[Group] AS RegionGroup,
    SUM(h.SubTotal) AS TotalSales,
    COUNT(*) AS TotalOrders,
    AVG(h.SubTotal) AS AverageOrderValue
FROM Sales.SalesOrderHeader AS h
INNER JOIN Sales.SalesTerritory AS t
    ON h.TerritoryID = t.TerritoryID
GROUP BY
    t.Name,
    t.CountryRegionCode,
    t.[Group]
ORDER BY TotalSales DESC;


/*
Insight:
Southwest generated the highest overall sales revenue.

Australia recorded the highest number of orders but had a
relatively low average order value.

Central generated relatively high revenue from a small number
of very high-value orders.

Recommendation:
Investigate opportunities to increase average order value in
high-volume territories such as Australia, while studying the
customer and product mix driving high-value territories such
as Central.
*/


/* =====================================================
   05. BUSINESS QUESTION 4
   HOW IS THE SALES TEAM PERFORMING?
   ===================================================== */

-- 5.1 Overall salesperson performance
SELECT
    h.SalesPersonID,
    CONCAT(p.FirstName, ' ', p.LastName) AS SalesPersonName,
    SUM(h.SubTotal) AS TotalSales,
    COUNT(*) AS TotalOrders,
    AVG(h.SubTotal) AS AverageOrderValue
FROM Sales.SalesOrderHeader AS h
INNER JOIN Person.Person AS p
    ON h.SalesPersonID = p.BusinessEntityID
GROUP BY
    h.SalesPersonID,
    p.FirstName,
    p.LastName
ORDER BY TotalSales DESC;


/*
Insight:
Linda Mitchell generated the highest total sales revenue.

Jillian Carson handled the highest order volume.

Pamela Ansman-Wolfe recorded the highest average order value
despite handling relatively few orders.

Salesperson performance therefore depends on the metric used:
revenue, order volume and average order value provide different
views of performance.
*/


-- 5.2 Actual sales vs annual sales quota
WITH ActualSales AS
(
    SELECT
        SalesPersonID,
        YEAR(OrderDate) AS SalesYear,
        SUM(SubTotal) AS ActualSales
    FROM Sales.SalesOrderHeader
    WHERE SalesPersonID IS NOT NULL
    GROUP BY
        SalesPersonID,
        YEAR(OrderDate)
),

AnnualQuota AS
(
    SELECT
        BusinessEntityID AS SalesPersonID,
        YEAR(QuotaDate) AS SalesYear,
        SUM(SalesQuota) AS AnnualQuota
    FROM Sales.SalesPersonQuotaHistory
    GROUP BY
        BusinessEntityID,
        YEAR(QuotaDate)
)

SELECT
    a.SalesPersonID,
    a.SalesYear,
    a.ActualSales,
    q.AnnualQuota,
    a.ActualSales - q.AnnualQuota AS Variance,
    (a.ActualSales / q.AnnualQuota) * 100 AS AchievementPercent
FROM ActualSales AS a
INNER JOIN AnnualQuota AS q
    ON a.SalesPersonID = q.SalesPersonID
   AND a.SalesYear = q.SalesYear
ORDER BY
    a.SalesYear,
    AchievementPercent DESC;


/*
Insight:
In 2012, three salespeople met or exceeded their annual sales quotas.

In 2013, no salesperson reached 100% quota attainment.

Quota attainment therefore weakened substantially in 2013.

Further investigation is required to determine whether this
was driven by changes in target levels, territory mix,
customer mix, product mix or broader market conditions.

Note:
2011 and 2014 are partial years and should not be directly
compared with the full-year results for 2012 and 2013.
*/


/* =====================================================
   06. FINAL KEY INSIGHTS
   ===================================================== */

/*
1. Bikes are the primary revenue driver, generating approximately
   $94.65M in sales.

2. Revenue and sales volume are driven by different products.
   Premium bicycles dominate revenue, while accessories and apparel
   dominate unit sales.

3. Geographic performance differs substantially by order volume
   and order value. Southwest leads revenue, while Australia has
   high order volume but a lower average order value.

4. Customer value is not determined by order frequency alone.
   Some store customers generate substantial revenue through
   fewer, larger orders.

5. Sales quota attainment weakened in 2013.
   Three salespeople met or exceeded quota in 2012, while no
   salesperson reached 100% of annual quota in 2013.
*/


/* =====================================================
   07. FINAL BUSINESS RECOMMENDATIONS
   ===================================================== */

/*
Product Strategy:
Protect availability of high-revenue bicycle models and investigate
cross-selling opportunities with high-volume accessories and apparel.

Territory Strategy:
Investigate the customer and product mix behind high-AOV territories.
For high-volume / low-AOV markets such as Australia, explore ways to
increase basket value.

Customer Strategy:
Identify characteristics shared by high-value store customers and
consider targeted retention and account-development strategies.

Sales Strategy:
Investigate the decline in quota attainment during 2013 before
adjusting sales targets or salesperson strategy.
*/