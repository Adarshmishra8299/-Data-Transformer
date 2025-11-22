/***********************************************************
 * data_transformer_full.sql
 * Safe drop + create tables + sample data + queries
 * Target: MySQL 8.x
 ***********************************************************/

-- ---------------------------
-- 0) SAFELY DROP EXISTING TABLES (handles FK dependency)
-- ---------------------------
-- Temporarily disable FK checks so we can drop in any order (safe for dev/test only)
SET FOREIGN_KEY_CHECKS = 0;

DROP TABLE IF EXISTS Assignments;
DROP TABLE IF EXISTS Orders;
DROP TABLE IF EXISTS Customers;
DROP TABLE IF EXISTS Employees;

SET FOREIGN_KEY_CHECKS = 1;

-- ---------------------------
-- 1) CREATE TABLES
-- ---------------------------
-- CUSTOMERS
CREATE TABLE Customers (
    CustomerID INT PRIMARY KEY,
    FirstName VARCHAR(50),
    LastName VARCHAR(50),
    Email VARCHAR(150),
    RegistrationDate DATE
);

-- EMPLOYEES
CREATE TABLE Employees (
    EmployeeID INT PRIMARY KEY,
    FirstName VARCHAR(50),
    LastName VARCHAR(50),
    Department VARCHAR(50),
    HireDate DATE,
    Salary DECIMAL(12,2)
);

-- ORDERS
CREATE TABLE Orders (
    OrderID INT PRIMARY KEY,
    CustomerID INT,
    OrderDate DATE,
    TotalAmount DECIMAL(12,2),
    CONSTRAINT fk_orders_customers FOREIGN KEY (CustomerID) REFERENCES Customers(CustomerID)
);

-- OPTIONAL: Example child table that referenced Employees previously in your DB
-- (This models the 'assignments' table seen in your error message)
CREATE TABLE Assignments (
    AssignmentID INT PRIMARY KEY,
    EmployeeID INT,
    ProjectName VARCHAR(100),
    AssignedDate DATE,
    CONSTRAINT fk_assignments_employees FOREIGN KEY (EmployeeID) REFERENCES Employees(EmployeeID)
);

-- ---------------------------
-- 2) INSERT SAMPLE DATA
-- ---------------------------
INSERT INTO Customers (CustomerID, FirstName, LastName, Email, RegistrationDate) VALUES
(1, 'John', 'Doe', 'john.doe@email.com', '2022-03-15'),
(2, 'Jane', 'Smith', 'jane.smith@email.com', '2021-11-02');

INSERT INTO Employees (EmployeeID, FirstName, LastName, Department, HireDate, Salary) VALUES
(1, 'Mark', 'Johnson', 'Sales', '2020-01-15', 50000.00),
(2, 'Susan', 'Lee', 'HR', '2021-03-20', 55000.00);

INSERT INTO Orders (OrderID, CustomerID, OrderDate, TotalAmount) VALUES
(101, 1, '2023-07-01', 150.50),
(102, 2, '2023-07-03', 200.75),
(103, 1, '2023-08-10', 1200.00); -- extra row to show >1000 case

INSERT INTO Assignments (AssignmentID, EmployeeID, ProjectName, AssignedDate) VALUES
(1, 1, 'Q3 Sales Push', '2023-07-15'),
(2, 2, 'HR Onboarding', '2023-07-20');

-- ---------------------------
-- 3) QUERIES (as per your assignment)
-- Run each block as needed
-- ---------------------------

/* 1) INNER JOIN: Retrieve all orders with customer details where orders exist */
SELECT O.OrderID, O.OrderDate, O.TotalAmount, C.CustomerID, C.FirstName, C.LastName
FROM Orders O
INNER JOIN Customers C ON O.CustomerID = C.CustomerID;

/* 2) LEFT JOIN: Retrieve all customers and their corresponding orders (if any) */
SELECT C.CustomerID, C.FirstName, C.LastName, O.OrderID, O.TotalAmount
FROM Customers C
LEFT JOIN Orders O ON C.CustomerID = O.CustomerID;

/* 3) RIGHT JOIN: Retrieve all orders and their corresponding customers (if any) */
SELECT O.OrderID, O.TotalAmount, C.CustomerID, C.FirstName, C.LastName
FROM Orders O
LEFT JOIN Customers C ON O.CustomerID = C.CustomerID; 
-- Note: RIGHT JOIN equivalent achieved as MySQL supports RIGHT JOIN but LEFT is clearer.

/* 4) FULL OUTER JOIN: MySQL workaround using UNION of LEFT and RIGHT */
SELECT C.CustomerID, C.FirstName, O.OrderID, O.TotalAmount
FROM Customers C
LEFT JOIN Orders O ON C.CustomerID = O.CustomerID
UNION
SELECT C.CustomerID, C.FirstName, O.OrderID, O.TotalAmount
FROM Customers C
RIGHT JOIN Orders O ON C.CustomerID = O.CustomerID;

/* 5) Subquery: Customers who placed orders with TotalAmount > average order amount */
SELECT DISTINCT C.CustomerID, C.FirstName, C.LastName
FROM Customers C
WHERE C.CustomerID IN (
    SELECT O.CustomerID
    FROM Orders O
    WHERE O.TotalAmount > (SELECT AVG(TotalAmount) FROM Orders)
);

/* 6) Subquery: Employees with salary above average */
SELECT E.EmployeeID, E.FirstName, E.LastName, E.Salary
FROM Employees E
WHERE E.Salary > (SELECT AVG(Salary) FROM Employees);

/* 7) Extract year and month from OrderDate */
SELECT OrderID, OrderDate, YEAR(OrderDate) AS OrderYear, MONTH(OrderDate) AS OrderMonth
FROM Orders;

/* 8) Difference in days between two dates (order date and current date) */
SELECT OrderID, OrderDate, DATEDIFF(CURDATE(), OrderDate) AS DaysSinceOrder
FROM Orders;

/* 9) Format the OrderDate to DD-MMM-YYYY */
SELECT OrderID, OrderDate, DATE_FORMAT(OrderDate, '%d-%b-%Y') AS FormattedOrderDate
FROM Orders;

/* 10) Concatenate FirstName + LastName to form FullName */
SELECT CustomerID, CONCAT(FirstName, ' ', LastName) AS FullName
FROM Customers;

/* 11) Replace part of string e.g., replace 'John' with 'Jonathan' (shows result only) */
SELECT CustomerID, REPLACE(FirstName, 'John', 'Jonathan') AS ReplacedFirstName
FROM Customers;

/* 12) Convert FirstName to UPPER and LastName to lower */
SELECT CustomerID, UPPER(FirstName) AS First_UPPER, LOWER(LastName) AS Last_lower
FROM Customers;

/* 13) Trim extra spaces from the Email field */
-- (If you had leading/trailing spaces in email; TRIM will remove them)
SELECT CustomerID, TRIM(Email) AS TrimmedEmail
FROM Customers;

/* 14) Calculate running total of TotalAmount for each order (window function) */
SELECT OrderID, OrderDate, TotalAmount,
       SUM(TotalAmount) OVER (ORDER BY OrderDate, OrderID) AS RunningTotal
FROM Orders
ORDER BY OrderDate, OrderID;

/* 15) Rank orders based on TotalAmount using RANK() */
SELECT OrderID, TotalAmount,
       RANK() OVER (ORDER BY TotalAmount DESC) AS AmountRank
FROM Orders
ORDER BY AmountRank;

/* 16) Assign discount based on TotalAmount */
SELECT OrderID, TotalAmount,
       CASE
         WHEN TotalAmount > 1000 THEN '10%' 
         WHEN TotalAmount > 500 THEN '5%' 
         ELSE '0%'
       END AS DiscountRate,
       CASE
         WHEN TotalAmount > 1000 THEN ROUND(TotalAmount * 0.10,2)
         WHEN TotalAmount > 500 THEN ROUND(TotalAmount * 0.05,2)
         ELSE 0.00
       END AS DiscountAmount
FROM Orders;

/* 17) Categorize employees' salaries as High, Medium or Low */
SELECT EmployeeID, FirstName, LastName, Salary,
       CASE
         WHEN Salary > 60000 THEN 'High'
         WHEN Salary >= 40000 THEN 'Medium'
         ELSE 'Low'
       END AS SalaryCategory
FROM Employees;

/* Extra: Show assignments with employee names (example of join) */
SELECT A.AssignmentID, A.ProjectName, A.AssignedDate, E.EmployeeID, E.FirstName, E.LastName
FROM Assignments A
JOIN Employees E ON A.EmployeeID = E.EmployeeID;

/***********************************************************
 * End of script
 ***********************************************************/
