CREATE DATABASE aula7
CREATE SCHEMA "Loja"

--Verificação
SELECT * FROM sys.schemas WHERE name NOT LIKE 'db%'
SELECT * FROM INFORMATION_SCHEMA.TABLES

USE aula7

-- Creating the parent table
CREATE TABLE Loja.customers (
 CustomerID INT PRIMARY KEY,
 Name NVARCHAR(50),
 Email NVARCHAR(50) 
);

SELECT * from Loja.customers

-- Creating the child table with a foreign key reference
CREATE TABLE Loja.orders (
    OrderID INT PRIMARY KEY,
    OrderDate DATE,
    CustomerID INT,
    FOREIGN KEY (CustomerID) REFERENCES Loja.customers(CustomerID)
);

SELECT * from Loja.orders

--Adicionar customers
INSERT INTO Loja.customers 
VALUES
    (1, 'Rafaela Menezes', 'tenhofome@gmail.com'),
    (2, 'Catarina Afonso', 'esfomeado@gmail.com');

--Adicionar orders
INSERT INTO Loja.orders
VALUES
    (101, '2026-10-22', 1),
    (102, '2026-10-24', 2);

--Testar clientes que não existia mas agora existe, pois criei um novo
INSERT INTO Loja.customers 
VALUES
    (500, 'João Gomes', 'aulas7@gmail.com'),
    (600, 'João Costa', 'aulas77@gmail.com');

INSERT INTO Loja.orders
VALUES(103, '2026-10-25', 500);

SELECT * FROM Loja.customers
SELECT * FROM Loja.orders

--Introdução ao JOIN
SELECT O.orderID, C.name, C.CustomerID, O.CustomerID, O.OrderDate FROM Loja.orders O
LEFT JOIN Loja.customers C ON O.CustomerID=C.CustomerID

SELECT O.orderID, C.name, C.CustomerID, O.CustomerID, O.OrderDate FROM Loja.orders O
RIGHT JOIN Loja.customers C ON O.CustomerID=C.CustomerID

--Usar JOIN no BikeStores
USE BikeStores

SELECT * FROM production.categories c RIGHT JOIN production.products p ON c.category_id=p.category_id
