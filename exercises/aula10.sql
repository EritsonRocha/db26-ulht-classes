USE BikeStores

GO
CREATE PROCEDURE GetCategoryById @CategoryID INT 
AS
BEGIN
    -- Select the category with the specified CategoryID
    SELECT * 
    FROM production.categories 
    WHERE category_id= @CategoryID
END;

GO
ALTER PROCEDURE GetCategoryById @CategoryID INT
AS 
BEGIN
    -- Select the category with the specified CategoryID
    SELECT * 
    FROM production.categories 
    WHERE category_id= @CategoryID
END;

EXEC GetCategoryById @CategoryID = 1;

Use BikeStores

CREATE PROC getAllTables @BD NVARCHAR(255)
AS
SELECT TABLE_SCHEMA, TABLE_NAME, TABLE_CATALOG
FROM INFORMATION_SCHEMA.TABLES
WHERE
TABLE_TYPE = 'BASE TABLE' AND TABLE_CATALOG = @BD;
GO

EXEC getAllTables @BD = 'BikeStores';

--Exemplo de functions
CREATE FUNCTION CalculateSquare(@InputNumber INT)
RETURNS INT
AS
BEGIN
DECLARE @SquareResult INT

SET @SquareResult = @InputNumber * @InputNumber

RETURN @SquareResult
END;

--Segundo momento: Chamada de função
DECLARE @InputValue INT = 5
DECLARE @Result INT

SET @Result = 0
SELECT @Result = dbo.CalculateSquare(@InputValue)
PRINT 'The square of ' + CAST(@InputValue AS VARCHAR) + ' is: ' + CAST(@Result AS VARCHAR)

--Outro Exemplo de buscar tabela de production.categories
CREATE FUNCTION getCategoryTable(@TargerTable NVARCHAR(50))
RETURNS TABLE
AS
RETURN
(
    SELECT category_name FROM production.categories WHERE category_name = @TargerTable
);

--Alterei para buscar a tabela de production.categories e production.products com join
ALTER FUNCTION getCategoryTable(@CategoryName NVARCHAR(50))
RETURNS TABLE
AS
RETURN
(
    SELECT c.category_id,
        c.category_name,
        p.product_id,
        p.product_name,
        p.list_price 
        FROM production.categories c INNER JOIN production.products p
        ON c.category_id = p.category_id 
        WHERE category_name = @CategoryName
);

SELECT * FROM dbo.getCategoryTable('Cruisers Bicycles');

--Exercício1
SELECT 
    name AS ProcedureName,
    SCHEMA_NAME(schema_id) AS SchemaName,
    create_date,
    modify_date
FROM sys.objects
WHERE type = 'P'
ORDER BY name;

--Exercício 2 é o alter procedure getCategoryTable que já foi feito acima.

--Exercício 3 Criar uma função que lista funções existentes
CREATE FUNCTION ListFunctions()
RETURNS TABLE
AS
RETURN
(
    SELECT
        name AS FunctionName,
        SCHEMA_NAME(schema_id) AS SchemaName,
        create_date,
        modify_date
    FROM sys.objects
    WHERE type IN ('FN', 'IF', 'TF')
);

--Chamara a função ListFunctions
SELECT * FROM dbo.ListFunctions();

use BikeStores

SELECT * from INFORMATION_SCHEMA.TABLES