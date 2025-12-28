SELECT TOP 5 
    C.CustomerID, 
    C.Name AS CustomerName, 
    SUM(S.TotalAmount) AS TotalSpent
FROM dbo.Customer C
JOIN dbo.SalesOrder S ON C.CustomerID = S.CustomerID
GROUP BY C.CustomerID, C.Name
ORDER BY TotalSpent DESC;

SELECT 
    S.SupplierID, 
    S.Name AS SupplierName, 
    COUNT(DISTINCT POD.ProductID) AS ProductCount
FROM dbo.Supplier S
JOIN dbo.PurchaseOrder PO ON S.SupplierID = PO.SupplierID
JOIN dbo.PurchaseOrderDetail POD ON PO.OrderID = POD.OrderID
GROUP BY S.SupplierID, S.Name
HAVING COUNT(DISTINCT POD.ProductID) > 10
ORDER BY ProductCount DESC;

SELECT 
    P.ProductID, 
    P.Name AS ProductName, 
    SUM(SOD.Quantity) AS TotalOrderQuantity
FROM dbo.Product P
JOIN dbo.SalesOrderDetail SOD ON P.ProductID = SOD.ProductID
WHERE P.ProductID NOT IN (
    SELECT DISTINCT ProductID 
    FROM dbo.ReturnDetail
)
GROUP BY P.ProductID, P.Name
ORDER BY TotalOrderQuantity DESC;

SELECT 
    C.CategoryID, 
    C.Name AS CategoryName, 
    P.Name AS ProductName, 
    P.Price
FROM dbo.Category C
JOIN dbo.Product P ON C.CategoryID = P.CategoryID
WHERE P.Price = (
    SELECT MAX(Price)
    FROM dbo.Product SubP
    WHERE SubP.CategoryID = C.CategoryID
)
ORDER BY C.CategoryID;


SELECT 
    S.ShipmentID,
    L.Name AS WarehouseName,
    E.Name AS ManagerName,
    P.Name AS ProductName,
    SD.Quantity AS QuantityShipped,
    S.TrackingNumber
FROM dbo.Shipment S
JOIN dbo.Warehouse W ON S.WarehouseID = W.WarehouseID
JOIN dbo.Location L ON W.LocationID = L.LocationID
JOIN dbo.Employee E ON W.ManagerID = E.EmployeeID
JOIN dbo.ShipmentDetail SD ON S.ShipmentID = SD.ShipmentID
JOIN dbo.Product P ON SD.ProductID = P.ProductID
ORDER BY S.ShipmentID;

WITH RankedOrders AS (
    SELECT 
        C.CustomerID,
        C.Name AS CustomerName,
        SO.OrderID,
        SO.TotalAmount,
        RANK() OVER (PARTITION BY SO.CustomerID ORDER BY SO.TotalAmount DESC) AS OrderRank
    FROM dbo.Customer C
    JOIN dbo.SalesOrder SO ON C.CustomerID = SO.CustomerID
)
SELECT 
    CustomerID,
    CustomerName,
    OrderID,
    TotalAmount
FROM RankedOrders
WHERE OrderRank <= 3
ORDER BY CustomerName, TotalAmount DESC;


SELECT 
    P.ProductID,
    P.Name AS ProductName,
    SO.OrderID,
    SO.OrderDate,
    SOD.Quantity,
    LAG(SOD.Quantity) OVER (PARTITION BY P.ProductID ORDER BY SO.OrderDate) AS PrevQuantity,
    LEAD(SOD.Quantity) OVER (PARTITION BY P.ProductID ORDER BY SO.OrderDate) AS NextQuantity
FROM dbo.Product P
JOIN dbo.SalesOrderDetail SOD ON P.ProductID = SOD.ProductID
JOIN dbo.SalesOrder SO ON SOD.OrderID = SO.OrderID
ORDER BY P.ProductID, SO.OrderDate;

CREATE VIEW dbo.vw_CustomerOrderSummary AS
SELECT 
    C.CustomerID,
    C.Name AS CustomerName,
    COUNT(SO.OrderID) AS TotalOrders,
    SUM(ISNULL(SO.TotalAmount, 0)) AS TotalAmountSpent,
    MAX(SO.OrderDate) AS LastOrderDate
FROM dbo.Customer C
LEFT JOIN dbo.SalesOrder SO ON C.CustomerID = SO.CustomerID
GROUP BY C.CustomerID, C.Name;
GO

CREATE OR ALTER PROCEDURE dbo.sp_GetSupplierSales
    @SupplierID INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT 
        S.SupplierID,
        S.Name AS SupplierName,
        SUM(SOD.TotalAmount) AS TotalSalesRevenue
    FROM dbo.Supplier S
    JOIN dbo.PurchaseOrder PO ON S.SupplierID = PO.SupplierID
    JOIN dbo.PurchaseOrderDetail POD ON PO.OrderID = POD.OrderID
    JOIN dbo.Product P ON POD.ProductID = P.ProductID
    JOIN dbo.SalesOrderDetail SOD ON P.ProductID = SOD.ProductID
    WHERE S.SupplierID = @SupplierID
    GROUP BY S.SupplierID, S.Name;

    IF @@ROWCOUNT = 0
    BEGIN
        PRINT 'No sales found for Supplier ID: ' + CAST(@SupplierID AS VARCHAR(10));
    END
END
GO