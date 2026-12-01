CREATE TABLE Customers (
  CustomerID TEXT NOT NULL PRIMARY KEY,
  FirstOrderDate DATE NOT NULL,
  CohortCode TEXT NOT NULL CHECK (CohortCode IN ('legacy', 'aug-new', 'sep-new'))
);

CREATE TABLE Products (
  ProductID TEXT NOT NULL PRIMARY KEY,
  ProductName TEXT NOT NULL,
  CategoryID TEXT NOT NULL CHECK (CategoryID IN ('electronics', 'home')),
  CategoryName TEXT NOT NULL,
  StandardUnitCostCents INTEGER NOT NULL CHECK (StandardUnitCostCents >= 0)
);

CREATE TABLE Regions (
  RegionID TEXT NOT NULL PRIMARY KEY CHECK (RegionID IN ('west', 'east')),
  RegionName TEXT NOT NULL,
  CountryCode TEXT NOT NULL CHECK (CountryCode = 'US')
);

CREATE TABLE Orders (
  OrderLineID TEXT NOT NULL PRIMARY KEY,
  OrderID TEXT NOT NULL,
  LineNumber INTEGER NOT NULL CHECK (LineNumber > 0),
  CustomerID TEXT NOT NULL REFERENCES Customers,
  ProductID TEXT NOT NULL REFERENCES Products,
  RegionID TEXT NOT NULL REFERENCES Regions,
  OrderDate DATE NOT NULL,
  OrderStatus TEXT NOT NULL CHECK (OrderStatus IN ('fulfilled', 'canceled')),
  Channel TEXT NOT NULL CHECK (Channel IN ('online', 'store')),
  Quantity INTEGER NOT NULL CHECK (Quantity > 0),
  ReturnedQuantity INTEGER NOT NULL CHECK (ReturnedQuantity BETWEEN 0 AND Quantity),
  Currency TEXT NOT NULL CHECK (Currency = 'USD'),
  GrossSalesCents INTEGER NOT NULL CHECK (GrossSalesCents >= 0),
  DiscountCents INTEGER NOT NULL CHECK (DiscountCents BETWEEN 0 AND GrossSalesCents),
  RefundCents INTEGER NOT NULL CHECK (RefundCents BETWEEN 0 AND GrossSalesCents - DiscountCents),
  CostCents INTEGER NOT NULL CHECK (CostCents >= 0),
  CostReversalCents INTEGER NOT NULL CHECK (CostReversalCents BETWEEN 0 AND CostCents),
  UNIQUE (OrderID, LineNumber)
);

CREATE INDEX OrdersByDate ON Orders (OrderDate);

CREATE TABLE InventorySnapshots (
  SnapshotDate DATE NOT NULL,
  ProductID TEXT NOT NULL REFERENCES Products,
  RegionID TEXT NOT NULL REFERENCES Regions,
  OnHandQuantity INTEGER NOT NULL CHECK (OnHandQuantity >= 0),
  UnitCostCents INTEGER NOT NULL CHECK (UnitCostCents >= 0),
  InventoryValueCents INTEGER NOT NULL CHECK (InventoryValueCents = OnHandQuantity * UnitCostCents),
  Currency TEXT NOT NULL CHECK (Currency = 'USD'),
  PRIMARY KEY (SnapshotDate, ProductID, RegionID)
);

CREATE VIEW RetailSales AS
SELECT date(o.OrderDate, 'start of month') AS Period,
       o.OrderID, o.CustomerID, o.ProductID, o.RegionID,
       o.GrossSalesCents - o.DiscountCents - o.RefundCents AS NetRevenueCents,
       o.CostCents - o.CostReversalCents AS NetCOGSCents,
       CASE WHEN date(c.FirstOrderDate, 'start of month') = date(o.OrderDate, 'start of month')
            THEN 'new' ELSE 'returning' END AS CustomerSegment
FROM Orders o
JOIN Customers c ON c.CustomerID = o.CustomerID
WHERE o.OrderStatus = 'fulfilled' AND o.Currency = 'USD';

CREATE VIEW RetailRegionalRevenue AS
SELECT CAST(s.Period AS TEXT) AS Period,
       CAST(r.RegionName AS TEXT) AS Region,
       CAST(SUM(s.NetRevenueCents) / 100.0 AS REAL) AS Revenue
FROM RetailSales s
JOIN Regions r ON r.RegionID = s.RegionID
WHERE s.Period IN ('2026-08-01', '2026-09-01')
GROUP BY s.Period, r.RegionID;

CREATE VIEW RetailScorecard AS
WITH sales AS (
  SELECT Period,
         SUM(NetRevenueCents) AS RevenueCents,
         SUM(NetCOGSCents) AS COGSCents,
         COUNT(DISTINCT OrderID) AS OrderCount,
         COUNT(DISTINCT CustomerID) AS CustomerCount
  FROM RetailSales
  WHERE Period BETWEEN '2026-07-01' AND '2026-09-01'
  GROUP BY Period
), inventory AS (
  SELECT SnapshotDate,
         CASE WHEN COUNT(*) = (SELECT COUNT(*) FROM Products) * (SELECT COUNT(*) FROM Regions)
              THEN SUM(InventoryValueCents) END AS InventoryCents
  FROM InventorySnapshots
  WHERE Currency = 'USD'
  GROUP BY SnapshotDate
), monthly AS (
  SELECT s.Period,
         s.RevenueCents / 100.0 AS Revenue,
         (s.RevenueCents - s.COGSCents) / 100.0 AS Profit,
         s.OrderCount AS Orders,
         s.RevenueCents / (100.0 * NULLIF(s.OrderCount, 0)) AS AOV,
         s.COGSCents / NULLIF((b.InventoryCents + e.InventoryCents) / 2.0, 0.0) AS Turnover,
         100.0 * (s.CustomerCount - p.CustomerCount) / NULLIF(p.CustomerCount, 0) AS Growth
  FROM sales s
  LEFT JOIN sales p ON p.Period = date(s.Period, '-1 month')
  LEFT JOIN inventory b ON b.SnapshotDate = date(s.Period, '-1 day')
  LEFT JOIN inventory e ON e.SnapshotDate = date(s.Period, '+1 month', '-1 day')
), comparison AS (
  SELECT cur.Revenue, prev.Revenue AS PreviousRevenue,
         cur.Profit, prev.Profit AS PreviousProfit,
         cur.Orders, prev.Orders AS PreviousOrders,
         cur.AOV, prev.AOV AS PreviousAOV,
         cur.Turnover, prev.Turnover AS PreviousTurnover,
         cur.Growth, prev.Growth AS PreviousGrowth
  FROM monthly cur CROSS JOIN monthly prev
  WHERE cur.Period = '2026-09-01' AND prev.Period = '2026-08-01'
)
SELECT CAST('Revenue' AS TEXT) AS Metric,
       CAST(Revenue AS REAL) AS Actual, CAST(1000000 AS REAL) AS Target,
       CAST(PreviousRevenue AS REAL) AS Previous,
       CAST('Retail Operations Lead' AS TEXT) AS Owner, CAST('Financial' AS TEXT) AS Category
FROM comparison
UNION ALL SELECT 'Profit', Profit, 280000.0, PreviousProfit, 'Finance Lead', 'Financial' FROM comparison
UNION ALL SELECT 'AOV', AOV, 1000.0, PreviousAOV, 'Merchandising Lead', 'Financial' FROM comparison
UNION ALL SELECT 'Customer Growth', Growth, 5.0, PreviousGrowth, 'Customer Growth Lead', 'Customer' FROM comparison
UNION ALL SELECT 'Orders', Orders, 1000.0, PreviousOrders, 'Commerce Lead', 'Customer' FROM comparison
UNION ALL SELECT 'Inventory Turnover', Turnover, 1.30, PreviousTurnover, 'Inventory Planning Lead', 'Operations' FROM comparison;
