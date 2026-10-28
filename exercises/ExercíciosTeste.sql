CREATE DATABASE Datawarehouse
USE Datawarehouse


--Criar clientes e pedidos
CREATE TABLE Clientes (
    ClienteID INT PRIMARY KEY,
    Nome VARCHAR(100),
    Email VARCHAR(100)
);

CREATE TABLE Pedidos (
    PedidoID INT PRIMARY KEY,
    ClienteID INT,
    DataPedido DATE,
    FOREIGN KEY (ClienteID) REFERENCES Clientes(ClienteID)
);

--Criar departamentos e funcionários
CREATE TABLE Departamentos (
    DepartamentoID INT PRIMARY KEY,
    Nome VARCHAR (100),
)

CREATE TABLE Funcionarios (
    FuncionarioID INT PRIMARY KEY,
    Nome VARCHAR(100),
    DepartamentoID INT,
    FOREIGN KEY (DepartamentoID) REFERENCES Departamentos(DepartamentoID)
)

--Criar cursos e alunos
CREATE TABLE Cursos (
    CursoID INT PRIMARY KEY,
    Nome VARCHAR(100)
);

CREATE TABLE Matriculas (
    AlunoID INT,
    CursoID INT,
    FOREIGN KEY (CursoID) REFERENCES Cursos(CursoID)
);

USE BikeStores
--Exercícios da semana 5
SELECT product_name, brand_name FROM production.products p INNER JOIN production.brands b ON p.brand_id=b.brand_id

SELECT product_name, category_name, list_price FROM production.products p INNER JOIN production.categories c ON p.category_id=c.category_id

SELECT
    p.product_name,
    SUM(oi.quantity) AS quantidade_total_encomendada
FROM production.products p
INNER JOIN sales.order_items oi
    ON p.product_id = oi.product_id
GROUP BY p.product_id, p.product_name;