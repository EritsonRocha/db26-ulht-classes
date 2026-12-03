--Aluno: Eritson Rocha
--Numero: 22606645
--Turma: 1
--Horário: 10:00h
--Caso de estudo: Traduções

CREATE SCHEMA a22606645;
GO

CREATE TABLE a22606645.Livro (
    ISBN CHAR(13) NOT NULL,
    Titulo NVARCHAR(200) NOT NULL,
    Autor NVARCHAR (150) NOT NULL,
    Editora NVARCHAR (100) NULL,
    DataPublicacao  DATE          NOT NULL,
    CONSTRAINT PK_Livro PRIMARY KEY (ISBN),
    CONSTRAINT CK_Livro_ISBN CHECK (LEN(ISBN) = 13 AND ISBN NOT LIKE '%[^0-9]%')
);

ALTER TABLE a22606645.Livro
ADD IdiomaOriginal NVARCHAR(50) NOT NULL
    CONSTRAINT DF_Livro_IdiomaOriginal DEFAULT N'Português';

CREATE TABLE a22606645.Tradutor (
    IdTradutor     INT IDENTITY(1,1) NOT NULL,
    Nome           NVARCHAR(150) NOT NULL,
    Nacionalidade  NVARCHAR(50)  NULL,
    Email          NVARCHAR(150) NULL,
    CONSTRAINT PK_Tradutor PRIMARY KEY (IdTradutor)
);

CREATE TABLE a22606645.Traducao (
    IdTraducao  INT IDENTITY(1,1) NOT NULL,
    ISBN        CHAR(13)     NOT NULL,
    IdTradutor  INT          NOT NULL,
    Idioma      NVARCHAR(50) NOT NULL,
    CONSTRAINT PK_Traducao PRIMARY KEY (IdTraducao),
    CONSTRAINT UQ_Traducao_Livro_Idioma UNIQUE (ISBN, Idioma),
    CONSTRAINT FK_Traducao_Livro FOREIGN KEY (ISBN)
        REFERENCES a22606645.Livro (ISBN)
        ON UPDATE CASCADE
        ON DELETE CASCADE,
    CONSTRAINT FK_Traducao_Tradutor FOREIGN KEY (IdTradutor)
        REFERENCES a22606645.Tradutor (IdTradutor)
);
GO

-- Q1 Demonstrar que as entidades foram criadas
SELECT TABLE_SCHEMA, TABLE_NAME, TABLE_TYPE
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_SCHEMA = 'a22606645'

-- Q2 Inserir pelo menos 2 registos em cada tabela
INSERT INTO a22606645.Livro (ISBN, Titulo, Autor, Editora, IdiomaOriginal, DataPublicacao)
VALUES ('9789722004049', N'Memorial do Convento', N'José Saramago',   N'Caminho',          N'Português', '1982-10-01'),
    ('9789722003707', N'Os Maias',             N'Eça de Queirós',  N'Livros do Brasil', N'Português', '1888-06-01');

INSERT INTO a22606645.Tradutor (Nome, Nacionalidade, Email)
VALUES
    (N'Ana Ribeiro',  N'Portuguesa', N'ana.ribeiro@mail.pt'),   -- Id 1
    (N'John Smith',   N'Inglesa',    N'john.smith@mail.uk'),    -- Id 2
    (N'Marie Dubois', N'Francesa',   N'marie.dubois@mail.fr');  -- Id 3

INSERT INTO a22606645.Traducao (ISBN, IdTradutor, Idioma)
VALUES
    ('9789722004049', 2, N'Inglês'),     -- Memorial do Convento: 4 traduções
    ('9789722004049', 3, N'Francês'),
    ('9789722003707', 1, N'Inglês');  

-- Q2 (0.5) Listar todos os dados inseridos
SELECT * FROM a22606645.Livro;
SELECT * FROM a22606645.Tradutor;
SELECT * FROM a22606645.Traducao;

-- Q2 (0.5) Traduções de um livro, com tradutor e idioma, sem identificadores
SELECT L.Titulo, L.Autor, T.Nome AS Tradutor, TR.Idioma
FROM a22606645.Traducao TR
INNER JOIN a22606645.Livro    L ON L.ISBN = TR.ISBN
INNER JOIN a22606645.Tradutor T ON T.IdTradutor = TR.IdTradutor
WHERE L.ISBN = '9789722004049'
ORDER BY TR.Idioma;

-- Q2 (1.0) Livros que não têm traduções
SELECT L.Titulo, L.Autor, L.DataPublicacao
FROM a22606645.Livro L
LEFT JOIN a22606645.Traducao TR ON TR.ISBN = L.ISBN
WHERE TR.ISBN IS NULL;

-- Q3 Adicionar data
ALTER TABLE a22606645.Traducao
ADD DataTraducao DATE NULL;
GO

-- 3.2 Preencher uma data diferente para cada tradução
UPDATE a22606645.Traducao SET DataTraducao = '1987-03-15'
WHERE ISBN = '9789722004049' AND Idioma = N'Inglês';

UPDATE a22606645.Traducao SET DataTraducao = '1989-09-01'
WHERE ISBN = '9789722004049' AND Idioma = N'Francês';

UPDATE a22606645.Traducao SET DataTraducao = '1965-02-01'
WHERE ISBN = '9789722003707' AND Idioma = N'Inglês';

-- 3.3 Tornar o campo obrigatório
ALTER TABLE a22606645.Traducao
ALTER COLUMN DataTraducao DATE NOT NULL;
GO

-- 3.4 Função que devolve a data de publicação de um livro
CREATE FUNCTION a22606645.fn_DataPublicacao (@ISBN CHAR(13))
RETURNS DATE
AS
BEGIN
    RETURN (SELECT DataPublicacao FROM a22606645.Livro WHERE ISBN = @ISBN);
END;
GO

-- 3.5 Regra: data de tradução >= data de publicação do livro
ALTER TABLE a22606645.Traducao
ADD CONSTRAINT CK_Traducao_Data
    CHECK (DataTraducao >= a22606645.fn_DataPublicacao(ISBN));
GO

-- Q3 (0.5) Listar todos os dados da tabela alterada
SELECT * FROM a22606645.Traducao;

-- Q3 (0.5) Conteúdo integral de um livro, com a data de cada tradução
SELECT L.ISBN, L.Titulo, L.Autor, L.Editora, L.IdiomaOriginal, L.DataPublicacao,
       T.Nome AS Tradutor, TR.Idioma, TR.DataTraducao
FROM a22606645.Livro L
INNER JOIN a22606645.Traducao TR ON TR.ISBN = L.ISBN
INNER JOIN a22606645.Tradutor T  ON T.IdTradutor = TR.IdTradutor
WHERE L.ISBN = '9789722004049'
ORDER BY TR.DataTraducao;

--Q4 - Livro errado!
BEGIN TRY
    UPDATE a22606645.Livro
    SET ISBN = '9789722004056'
    WHERE ISBN = '9789722004049';

     PRINT 'ISBN alterado com sucesso (traduções atualizadas em cascata).';

END TRY
BEGIN CATCH
    PRINT 'Erro ao alterar o ISBN';
END CATCH

-- Q4 (0.5) Listar as traduções desse livro após a alteração do código
SELECT TR.ISBN, L.Titulo, T.Nome AS Tradutor, TR.Idioma, TR.DataTraducao
FROM a22606645.Traducao TR
INNER JOIN a22606645.Livro    L ON L.ISBN = TR.ISBN
INNER JOIN a22606645.Tradutor T ON T.IdTradutor = TR.IdTradutor
WHERE TR.ISBN = '9789722004056'
ORDER BY TR.Idioma;

--Q5, apagar
/* ============================================================
   Q5 (1.0) Apagar um livro com traduções associadas
   (com controlo de erros e mensagens amigáveis)
   ============================================================ */
DECLARE @ISBN CHAR(13) = '9789722004056';   -- Memorial do Convento (ISBN alterado na Q4)

ELSE
BEGIN
    BEGIN TRY
        BEGIN TRANSACTION;

        DELETE FROM a22606645.Livro
        WHERE ISBN = @ISBN;      -- as traduções são apagadas em cascata

        COMMIT TRANSACTION;
        PRINT 'Livro ' + @ISBN + ' e respetivas traduções apagados com sucesso.';
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        PRINT 'Não foi possível apagar o livro ' + @ISBN + '. Motivo: ' + ERROR_MESSAGE();
    END CATCH;
END;
GO

-- Q5 (0.5) Listar as traduções existentes, para demonstrar que o livro não está traduzido
SELECT L.Titulo, T.Nome AS Tradutor, TR.Idioma, TR.DataTraducao
FROM a22606645.Traducao TR
INNER JOIN a22606645.Livro    L ON L.ISBN = TR.ISBN
INNER JOIN a22606645.Tradutor T ON T.IdTradutor = TR.IdTradutor;

-- Q6
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT INTO a22606645.Livro VALUES
        ('9789722037221', N'A Cidade e as Serras', N'Eça de Queirós', N'Livros do Brasil', N'Português', '1901-01-01');
    INSERT INTO a22606645.Traducao (ISBN, IdTradutor, Idioma, DataTraducao) VALUES
        ('9789722037221', 2, N'Inglês',  '1955-06-01'),
        ('9789722037221', 3, N'Francês', '1960-03-15');
    COMMIT;
    PRINT 'Livro e traduções inseridos.';
END TRY
BEGIN CATCH
    ROLLBACK;
    PRINT 'Erro: nada foi inserido.';
END CATCH;

SELECT L.Titulo, T.Nome AS Tradutor, TR.Idioma, TR.DataTraducao
FROM a22606645.Livro L
JOIN a22606645.Traducao TR ON TR.ISBN = L.ISBN
JOIN a22606645.Tradutor T  ON T.IdTradutor = TR.IdTradutor
WHERE L.ISBN = '9789722037221';

-- Q7 (1.0 + bónus 1.0) Apagar todos os dados numa só instrução, com controlo de erros
BEGIN TRY
    EXEC('DELETE FROM a22606645.Traducao;
          DELETE FROM a22606645.Tradutor;
          DELETE FROM a22606645.Livro;');
    PRINT 'Todos os dados foram apagados.';
END TRY
BEGIN CATCH
    PRINT 'Erro ao apagar os dados.';
END CATCH;

-- Q7 (1.0) Mostrar que as tabelas estão vazias
SELECT * FROM a22606645.Livro;
SELECT * FROM a22606645.Tradutor;
SELECT * FROM a22606645.Traducao;
GO

-- Q8 (1.0 + bónus 1.0) Apagar as tabelas e o schema numa só instrução, com controlo de erros
BEGIN TRY
    EXEC('DROP TABLE a22606645.Traducao, a22606645.Tradutor, a22606645.Livro;
          DROP FUNCTION a22606645.fn_DataPublicacao;
          DROP SCHEMA a22606645;');
    PRINT 'Tabelas e schema apagados.';
END TRY
BEGIN CATCH
    PRINT 'Erro ao apagar as tabelas/schema.';
END CATCH;