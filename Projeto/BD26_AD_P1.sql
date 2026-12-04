/* =====================================================================
   Trabalho prático de avaliação contínua - Sistema de Gestão Documental (SGD)
   Ficheiro : BD26_AD_P1.sql     

   Grupo    : AD
   Elemento: Eritson Rocha - 22606645

   Etapa 1  - Exercício 5: DDL do modelo físico normalizado em 3FN.
   Etapa 1  - Exercício 6: restrições de regras de negócio (CHECK / DEFAULT),
              definidas dentro de cada CREATE TABLE e marcadas com
              "Exercício 6" nos comentários.
   ===================================================================== */


/* ---------------------------------------------------------------------
   0. BASE DE DADOS
   Apaga a base de dados se já existir (permite voltar a correr o script
   as vezes que forem precisas) e cria-a de novo.
   --------------------------------------------------------------------- */
USE BikeStores;

DROP DATABASE IF EXISTS SGD;

CREATE DATABASE SGD;

USE SGD;


/* ---------------------------------------------------------------------
   1. TABELAS DE DOMÍNIO (não dependem de nenhuma outra tabela)
   Abordagem: cada conceito "catálogo" (tipo, estado, UO, forma de
   aquisição, secretariado) tem a sua própria tabela, para o nome não se
   repetir nos documentos (3FN). Os nomes são UNIQUE onde faz sentido.
   --------------------------------------------------------------------- */

-- Tipos de documento: Fatura, Certidão, Nota informativa, ...
CREATE TABLE TipoDocumento (
    id_tipo     INT          NOT NULL,
    nome        VARCHAR(100) NOT NULL,
    CONSTRAINT PK_TipoDocumento PRIMARY KEY (id_tipo),
    CONSTRAINT UC_TipoDocumento_nome UNIQUE (nome)
);

-- Estados do workflow. e_inicial / e_final marcam o início e o fim do
-- processo (ex.: "Arquivado" tem e_final = 1).
CREATE TABLE Estado (
    id_estado   INT          NOT NULL,
    nome        VARCHAR(100) NOT NULL,
    e_inicial   BIT          NOT NULL,
    e_final     BIT          NOT NULL,
    CONSTRAINT PK_Estado PRIMARY KEY (id_estado),
    CONSTRAINT UC_Estado_nome UNIQUE (nome),
    -- Exercício 6: um estado não pode ser inicial e final ao mesmo tempo
    CONSTRAINT CHK_Estado_inicial_final CHECK (NOT (e_inicial = 1 AND e_final = 1))
);

-- Unidades Orgânicas (UO) a que os documentos se destinam
CREATE TABLE UnidadeOrganica (
    id_uo       INT          NOT NULL,
    nome        VARCHAR(100) NOT NULL,
    CONSTRAINT PK_UnidadeOrganica PRIMARY KEY (id_uo),
    CONSTRAINT UC_UnidadeOrganica_nome UNIQUE (nome)
);

-- Forma como o documento entra no SGD (email, correio, fax, digitalização...)
CREATE TABLE FormaAquisicao (
    id_forma    INT          NOT NULL,
    nome        VARCHAR(100) NOT NULL,
    CONSTRAINT PK_FormaAquisicao PRIMARY KEY (id_forma)
);

-- Secretariados onde os documentos são recebidos
CREATE TABLE Secretariado (
    id_secretariado INT          NOT NULL,
    nome            VARCHAR(100) NOT NULL,
    CONSTRAINT PK_Secretariado PRIMARY KEY (id_secretariado)
);


/* ---------------------------------------------------------------------
   2. FUNCIONÁRIOS
   Depende de UnidadeOrganica. id_superior é uma chave estrangeira para a
   própria tabela (hierarquia usada no escalonamento até ao director geral);
   é NULL para o topo da hierarquia.
   --------------------------------------------------------------------- */
CREATE TABLE Funcionario (
    id_funcionario INT          NOT NULL,
    nome           VARCHAR(100) NOT NULL,
    email          VARCHAR(150) NULL,
    telemovel      VARCHAR(20)  NULL,
    id_uo          INT          NOT NULL,
    id_superior    INT          NULL,
    CONSTRAINT PK_Funcionario PRIMARY KEY (id_funcionario),
    CONSTRAINT FK_Funcionario_UnidadeOrganica FOREIGN KEY (id_uo)
        REFERENCES UnidadeOrganica(id_uo),
    CONSTRAINT FK_Funcionario_Superior FOREIGN KEY (id_superior)
        REFERENCES Funcionario(id_funcionario)
);


/* ---------------------------------------------------------------------
   3. PADRÕES DE TRATAMENTO E CAMPOS DE REFERÊNCIA (dependem de TipoDocumento)
   - PadraoTratamento: processo pré-definido de um tipo de documento
     (cada tipo tem um ou mais padrões).
   - CampoReferencia: campos de catalogação de cada tipo de documento
     (ex.: tipo Fatura -> número, NIPC vendedor, NIF/NIPC comprador,
     data e valor total).
   --------------------------------------------------------------------- */
CREATE TABLE PadraoTratamento (
    id_padrao   INT          NOT NULL,
    nome        VARCHAR(100) NOT NULL,
    descricao   VARCHAR(255) NULL,
    id_tipo     INT          NOT NULL,
    CONSTRAINT PK_PadraoTratamento PRIMARY KEY (id_padrao),
    CONSTRAINT FK_PadraoTratamento_TipoDocumento FOREIGN KEY (id_tipo)
        REFERENCES TipoDocumento(id_tipo)
);

CREATE TABLE CampoReferencia (
    id_campo    INT          NOT NULL,
    nome        VARCHAR(100) NOT NULL,
    tipo_dado   VARCHAR(30)  NOT NULL,
    id_tipo     INT          NOT NULL,
    CONSTRAINT PK_CampoReferencia PRIMARY KEY (id_campo),
    CONSTRAINT FK_CampoReferencia_TipoDocumento FOREIGN KEY (id_tipo)
        REFERENCES TipoDocumento(id_tipo)
);


/* ---------------------------------------------------------------------
   4. REGRAS DE ENCAMINHAMENTO E AÇÕES
   - RegraEncaminhamento (depende de PadraoTratamento): valor_limite é
     opcional; por exemplo 5000.00 na regra da dupla autorização.
   - Acao (depende de RegraEncaminhamento e UnidadeOrganica): o que cada
     UO destinatária tem de fazer, com prazo opcional em dias.
   --------------------------------------------------------------------- */
CREATE TABLE RegraEncaminhamento (
    id_regra     INT           NOT NULL,
    valor_limite DECIMAL(12,2) NULL,
    id_padrao    INT           NOT NULL,
    CONSTRAINT PK_RegraEncaminhamento PRIMARY KEY (id_regra),
    CONSTRAINT FK_RegraEncaminhamento_PadraoTratamento FOREIGN KEY (id_padrao)
        REFERENCES PadraoTratamento(id_padrao),
    -- Exercício 6: o valor limite (ex.: 5000.00) não pode ser negativo
    CONSTRAINT CHK_RegraEncaminhamento_valor CHECK (valor_limite >= 0)
);

CREATE TABLE Acao (
    id_acao      INT          NOT NULL,
    descricao    VARCHAR(255) NOT NULL,
    prazo_dias   INT          NULL,
    tipo_envio   VARCHAR(20)  NOT NULL,
    id_regra     INT          NOT NULL,
    id_uo        INT          NOT NULL,
    CONSTRAINT PK_Acao PRIMARY KEY (id_acao),
    CONSTRAINT FK_Acao_RegraEncaminhamento FOREIGN KEY (id_regra)
        REFERENCES RegraEncaminhamento(id_regra),
    CONSTRAINT FK_Acao_UnidadeOrganica FOREIGN KEY (id_uo)
        REFERENCES UnidadeOrganica(id_uo),
    -- Exercício 6: o prazo, quando existe, tem de ser positivo (em dias)
    CONSTRAINT CHK_Acao_prazo CHECK (prazo_dias > 0),
    -- Exercício 6: tipo de envio só pode ter um destes valores
    CONSTRAINT CHK_Acao_tipo_envio CHECK (tipo_envio IN ('COPIA', 'NOTIFICACAO', 'VALIDACAO'))
);


/* ---------------------------------------------------------------------
   5. DOCUMENTO (tabela central)
   O tipo do documento obtém-se através do padrão de tratamento
   (Documento -> PadraoTratamento -> TipoDocumento) e o estado atual
   através do último registo do HistoricoEstado: assim a informação não
   fica guardada duas vezes (3FN).
   --------------------------------------------------------------------- */
CREATE TABLE Documento (
    id_documento    INT          NOT NULL,
    descricao       VARCHAR(255) NOT NULL,
    -- Exercício 6 (1.2 da Etapa 2): a data de criação é sempre 01-01-2020
    data_criacao    DATE         NOT NULL
        CONSTRAINT DF_Documento_data_criacao DEFAULT '2020-01-01',
    -- Exercício 6 (1.3 da Etapa 2): a data/hora de inserção é o momento da inserção
    data_insercao   DATETIME     NOT NULL
        CONSTRAINT DF_Documento_data_insercao DEFAULT GETDATE(),
    id_uo           INT          NOT NULL,
    id_forma        INT          NOT NULL,
    id_secretariado INT          NOT NULL,
    id_padrao       INT          NOT NULL,
    CONSTRAINT PK_Documento PRIMARY KEY (id_documento),
    CONSTRAINT FK_Documento_UnidadeOrganica FOREIGN KEY (id_uo)
        REFERENCES UnidadeOrganica(id_uo),
    CONSTRAINT FK_Documento_FormaAquisicao FOREIGN KEY (id_forma)
        REFERENCES FormaAquisicao(id_forma),
    CONSTRAINT FK_Documento_Secretariado FOREIGN KEY (id_secretariado)
        REFERENCES Secretariado(id_secretariado),
    CONSTRAINT FK_Documento_PadraoTratamento FOREIGN KEY (id_padrao)
        REFERENCES PadraoTratamento(id_padrao),
    -- Etapa 2 (1.1): a descrição tem de estar sempre preenchida (nem NULL nem vazia)
    CONSTRAINT CHK_Documento_descricao CHECK (descricao <> ''),
    -- Exercício 6: garante que nenhum documento tem outra data de criação
    CONSTRAINT CHK_Documento_data_criacao CHECK (data_criacao = '2020-01-01')
);


/* ---------------------------------------------------------------------
   6. TABELAS QUE DEPENDEM DE DOCUMENTO
   - ArquivoFisico: só existe para documentos em papel; relação 1:1 com
     Documento (UNIQUE em id_documento).
   - DocumentoCampo: tabela associativa N:M entre Documento e
     CampoReferencia; guarda o valor preenchido (chave composta).
   - HistoricoEstado: cada mudança de estado do documento (workflow),
     com a data/hora e o funcionário que a executou.
   --------------------------------------------------------------------- */
CREATE TABLE ArquivoFisico (
    id_arquivo          INT         NOT NULL,
    referencia_catalogo VARCHAR(50) NOT NULL,
    id_documento        INT         NOT NULL,
    CONSTRAINT PK_ArquivoFisico PRIMARY KEY (id_arquivo),
    CONSTRAINT UC_ArquivoFisico_referencia UNIQUE (referencia_catalogo),
    CONSTRAINT UC_ArquivoFisico_documento UNIQUE (id_documento),
    CONSTRAINT FK_ArquivoFisico_Documento FOREIGN KEY (id_documento)
        REFERENCES Documento(id_documento)
);

CREATE TABLE DocumentoCampo (
    id_documento INT          NOT NULL,
    id_campo     INT          NOT NULL,
    valor        VARCHAR(255) NOT NULL,
    CONSTRAINT PK_DocumentoCampo PRIMARY KEY (id_documento, id_campo),
    CONSTRAINT FK_DocumentoCampo_Documento FOREIGN KEY (id_documento)
        REFERENCES Documento(id_documento),
    CONSTRAINT FK_DocumentoCampo_CampoReferencia FOREIGN KEY (id_campo)
        REFERENCES CampoReferencia(id_campo)
);

CREATE TABLE HistoricoEstado (
    id_historico   INT      NOT NULL,
    data_hora      DATETIME NOT NULL,
    id_documento   INT      NOT NULL,
    id_estado      INT      NOT NULL,
    id_funcionario INT      NOT NULL,
    CONSTRAINT PK_HistoricoEstado PRIMARY KEY (id_historico),
    -- Um documento não pode ter duas mudanças de estado no mesmo instante;
    -- assim o "estado atual" (a mudança mais recente) é sempre único.
    CONSTRAINT UC_HistoricoEstado_documento_hora UNIQUE (id_documento, data_hora),
    CONSTRAINT FK_HistoricoEstado_Documento FOREIGN KEY (id_documento)
        REFERENCES Documento(id_documento),
    CONSTRAINT FK_HistoricoEstado_Estado FOREIGN KEY (id_estado)
        REFERENCES Estado(id_estado),
    CONSTRAINT FK_HistoricoEstado_Funcionario FOREIGN KEY (id_funcionario)
        REFERENCES Funcionario(id_funcionario)
);


/* ---------------------------------------------------------------------
   7. NOTIFICAÇÕES (dependem de HistoricoEstado e Funcionario)
   Toda a notificação nasce de um evento do workflow (id_historico); o
   documento obtém-se através dele. id_funcionario é o destinatário.
   --------------------------------------------------------------------- */
CREATE TABLE Notificacao (
    id_notificacao INT          NOT NULL,
    canal          VARCHAR(10)  NOT NULL,
    data_envio     DATETIME     NOT NULL,
    mensagem       VARCHAR(500) NOT NULL,
    id_historico   INT          NOT NULL,
    id_funcionario INT          NOT NULL,
    CONSTRAINT PK_Notificacao PRIMARY KEY (id_notificacao),
    CONSTRAINT FK_Notificacao_HistoricoEstado FOREIGN KEY (id_historico)
        REFERENCES HistoricoEstado(id_historico),
    CONSTRAINT FK_Notificacao_Funcionario FOREIGN KEY (id_funcionario)
        REFERENCES Funcionario(id_funcionario),
    -- Exercício 6: as notificações são enviadas por email ou SMS
    CONSTRAINT CHK_Notificacao_canal CHECK (canal IN ('EMAIL', 'SMS'))
);


SELECT * FROM INFORMATION_SCHEMA.TABLES

/* =====================================================================
   Universidade Lusófona - Bases de Dados 2026
   Trabalho prático de avaliação contínua - Sistema de Gestão Documental (SGD)
   Ficheiro : BD26_AD_P2.sql

   Etapa 2  - Dados (INSERT) e Listagens (SELECT).

   Como usar:
     - Executar primeiro o BD26_AD_P1.sql (cria a base de dados SGD e
        as tabelas com as restrições).
     - Executar depois este ficheiro. Também pode ser colado no fim do P1,
        de forma cumulativa: o resultado é o mesmo.
   ===================================================================== */

/* =====================================================================
   DADOS
   Ordem: primeiro as tabelas sem chaves estrangeiras e só depois as que
   dependem delas, para não haver erros de integridade referencial.
   ===================================================================== */

/* ---------------------------------------------------------------------
   2.1 - Tipos de documento (8)
   --------------------------------------------------------------------- */
INSERT INTO TipoDocumento (id_tipo, nome) VALUES
    (1, 'Fatura'),
    (2, 'Certidão'),
    (3, 'Nota informativa'),
    (4, 'Informação de suporte à gestão'),
    (5, 'Contrato'),
    (6, 'Requerimento'),
    (7, 'Ofício'),
    (8, 'Relatório');


/* ---------------------------------------------------------------------
   2.2 - Estados do workflow (7)
   e_inicial = 1: estado de entrada do documento; e_final = 1: workflow
   terminado.
   --------------------------------------------------------------------- */
INSERT INTO Estado (id_estado, nome, e_inicial, e_final) VALUES
    (1, 'Recebido', 1, 0),
    (2, 'Catalogado', 0, 0),
    (3, 'Classificado', 0, 0),
    (4, 'Encaminhado', 0, 0),
    (5, 'Em validação', 0, 0),
    (6, 'Validado', 0, 0),
    (7, 'Arquivado', 0, 1);


/* ---------------------------------------------------------------------
   2.3 - Unidades Orgânicas (8)
   --------------------------------------------------------------------- */
INSERT INTO UnidadeOrganica (id_uo, nome) VALUES
    (1, 'Direção Geral'),
    (2, 'Direção Financeira'),
    (3, 'Tesouraria'),
    (4, 'Contabilidade'),
    (5, 'Recursos Humanos'),
    (6, 'Serviços Jurídicos'),
    (7, 'Informática'),
    (8, 'Compras');

/* ---------------------------------------------------------------------
   2.4 - Funcionários (16)
   Inseridos por níveis da hierarquia: o superior tem de existir antes de
   quem depende dele (chave estrangeira para a própria tabela).
   O funcionário 1 é o director geral.
   --------------------------------------------------------------------- */
-- Nível 1 da hierarquia
INSERT INTO Funcionario (id_funcionario, nome, email, telemovel, id_uo, id_superior) VALUES
    (1, 'Carlos Mendes', 'carlos.mendes@empresa.pt', '910000001', 1, NULL);

-- Nível 2 da hierarquia
INSERT INTO Funcionario (id_funcionario, nome, email, telemovel, id_uo, id_superior) VALUES
    (2, 'Marta Sousa', 'marta.sousa@empresa.pt', '910000002', 2, 1),
    (5, 'Pedro Costa', 'pedro.costa@empresa.pt', '910000005', 5, 1),
    (6, 'Inês Ribeiro', 'ines.ribeiro@empresa.pt', '910000006', 6, 1),
    (7, 'Tiago Martins', 'tiago.martins@empresa.pt', '910000007', 7, 1),
    (8, 'Helena Pinto', 'helena.pinto@empresa.pt', '910000008', 8, 1),
    (9, 'João Silva', 'joao.silva@empresa.pt', '910000009', 1, 1);

-- Nível 3 da hierarquia
INSERT INTO Funcionario (id_funcionario, nome, email, telemovel, id_uo, id_superior) VALUES
    (3, 'Rui Lopes', 'rui.lopes@empresa.pt', '910000003', 3, 2),
    (4, 'Sofia Almeida', 'sofia.almeida@empresa.pt', '910000004', 4, 2),
    (10, 'Ana Ferreira', 'ana.ferreira@empresa.pt', '910000010', 2, 2),
    (13, 'Bruno Carvalho', 'bruno.carvalho@empresa.pt', '910000013', 5, 5),
    (14, 'Catarina Dias', 'catarina.dias@empresa.pt', '910000014', 6, 6),
    (15, 'Nuno Fernandes', 'nuno.fernandes@empresa.pt', '910000015', 7, 7),
    (16, 'Luísa Rocha', 'luisa.rocha@empresa.pt', '910000016', 8, 8);

-- Nível 4 da hierarquia
INSERT INTO Funcionario (id_funcionario, nome, email, telemovel, id_uo, id_superior) VALUES
    (11, 'Miguel Santos', 'miguel.santos@empresa.pt', '910000011', 3, 3),
    (12, 'Rita Gomes', 'rita.gomes@empresa.pt', '910000012', 4, 4);


/* ---------------------------------------------------------------------
   2.8 - Outras tabelas (todas com registos completos e coerentes)
   --------------------------------------------------------------------- */

-- Formas de aquisição
INSERT INTO FormaAquisicao (id_forma, nome) VALUES
    (1, 'Email'),
    (2, 'Correio convencional'),
    (3, 'Fax');

-- Secretariados
INSERT INTO Secretariado (id_secretariado, nome) VALUES
    (1, 'Secretariado Central'),
    (2, 'Secretariado Norte');

-- Padrões de tratamento (cada tipo de documento tem pelo menos um; a fatura tem dois)
INSERT INTO PadraoTratamento (id_padrao, nome, descricao, id_tipo) VALUES
    (1, 'Fatura até 5000 euros', 'Envio ao responsável da UO, com conhecimento à Tesouraria e à Contabilidade', 1),
    (2, 'Fatura acima de 5000 euros', 'Dupla autorização: cópia também para a Direção Financeira', 1),
    (3, 'Certidão - tratamento padrão', 'Tratamento padrão de certidões', 2),
    (4, 'Nota informativa - tratamento padrão', 'Tratamento padrão de notas informativas', 3),
    (5, 'Informação de suporte à gestão - tratamento padrão', 'Tratamento padrão de informações de suporte à gestão', 4),
    (6, 'Contrato - tratamento padrão', 'Tratamento padrão de contratos', 5),
    (7, 'Requerimento - tratamento padrão', 'Tratamento padrão de requerimentos', 6),
    (8, 'Ofício - tratamento padrão', 'Tratamento padrão de ofícios', 7),
    (9, 'Relatório - tratamento padrão', 'Tratamento padrão de relatórios', 8);

-- Regras de encaminhamento (valor_limite: valor acima do qual se aplica a dupla autorização)
INSERT INTO RegraEncaminhamento (id_regra, valor_limite, id_padrao) VALUES
    (1, NULL, 1),
    (2, 5000.00, 2);

-- Ações previstas em cada regra (tipo_envio: COPIA, NOTIFICACAO ou VALIDACAO)
INSERT INTO Acao (id_acao, descricao, prazo_dias, tipo_envio, id_regra, id_uo) VALUES
    (1, 'Receber cópia da fatura a título informativo', NULL, 'COPIA', 1, 3),
    (2, 'Receber cópia da fatura a título informativo', NULL, 'COPIA', 1, 4),
    (3, 'Validar a fatura antes do pagamento (sem limite de tempo)', NULL, 'VALIDACAO', 2, 2),
    (4, 'Receber indicação de autorização de pagamento após o visto da Direção Financeira', NULL, 'NOTIFICACAO', 2, 3),
    (5, 'Receber cópia da fatura a título informativo', NULL, 'COPIA', 2, 4);

-- Campos de referência de cada tipo de documento
--   2.6 - Fatura (tipo 1): exatamente 5 campos
--   2.7 - Certidão (tipo 2): exatamente 3 campos
INSERT INTO CampoReferencia (id_campo, nome, tipo_dado, id_tipo) VALUES
    (1, 'Número de documento', 'TEXTO', 1),
    (2, 'NIPC do vendedor', 'TEXTO', 1),
    (3, 'NIF/NIPC do comprador', 'TEXTO', 1),
    (4, 'Data da fatura', 'DATA', 1),
    (5, 'Valor total', 'VALOR', 1),
    (6, 'Número de documento', 'TEXTO', 2),
    (7, 'Nome da certidão', 'TEXTO', 2),
    (8, 'Data de expiração', 'DATA', 2);


/* ---------------------------------------------------------------------
   2.5 - Documentos (12)
   Não se indicam data_criacao nem data_insercao: aplicam-se os DEFAULT do
   P1 (01-01-2020 e momento da inserção).
   O tipo do documento resulta do padrão de tratamento escolhido.
     i)   há documentos dos 8 tipos
     ii)  há documentos em 7 estados diferentes
     iii) 4 documentos têm o workflow terminado (estado Arquivado)
     iv)  os documentos 2 e 5 estão ambos em "Em validação" (não inicial)
   --------------------------------------------------------------------- */
INSERT INTO Documento (id_documento, descricao, id_uo, id_forma, id_secretariado, id_padrao) VALUES
    (1, 'Fatura de material de escritório', 8, 1, 1, 1),
    (2, 'Fatura de equipamento informático (valor superior a 5000 euros)', 7, 1, 1, 2),
    (3, 'Certidão de inexistência de dívidas', 4, 2, 1, 3),
    (4, 'Nota informativa sobre alteração de horários', 5, 1, 2, 4),
    (5, 'Informação de suporte à gestão do orçamento', 1, 1, 1, 5),
    (6, 'Contrato de manutenção de software', 6, 1, 2, 6),
    (7, 'Requerimento de licença de férias', 5, 1, 1, 7),
    (8, 'Ofício da Câmara Municipal', 1, 2, 1, 8),
    (9, 'Relatório anual de atividades', 1, 1, 2, 9),
    (10, 'Fatura de serviços de limpeza', 8, 1, 1, 1),
    (11, 'Certidão permanente da empresa', 6, 3, 2, 3),
    (12, 'Nota informativa sobre manutenção do sistema', 7, 1, 1, 4);

-- Valores dos campos de referência preenchidos em cada documento (faturas 1, 2 e 10; certidões 3 e 11)
INSERT INTO DocumentoCampo (id_documento, id_campo, valor) VALUES
    (1, 1, 'FT 2026/101'),
    (1, 2, '500100001'),
    (1, 3, '500200001'),
    (1, 4, '2026-11-10'),
    (1, 5, '1250.00'),
    (2, 1, 'FT 2026/102'),
    (2, 2, '500100002'),
    (2, 3, '500200001'),
    (2, 4, '2026-11-12'),
    (2, 5, '7800.00'),
    (3, 6, 'CERT 2026/01'),
    (3, 7, 'Certidão de inexistência de dívidas'),
    (3, 8, '2027-11-30'),
    (10, 1, 'FT 2026/103'),
    (10, 2, '500100003'),
    (10, 3, '500200001'),
    (10, 4, '2026-11-20'),
    (10, 5, '430.50'),
    (11, 6, 'CERT 2026/02'),
    (11, 7, 'Certidão permanente'),
    (11, 8, '2027-12-31');

-- Arquivo físico: só para documentos recebidos em papel (correio convencional ou fax)
INSERT INTO ArquivoFisico (id_arquivo, referencia_catalogo, id_documento) VALUES
    (1, 'ARQ-2026-0001', 3),
    (2, 'ARQ-2026-0002', 8),
    (3, 'ARQ-2026-0003', 11);

-- Workflow: cada documento percorre os estados pela ordem
-- Recebido -> Catalogado -> Classificado -> Encaminhado -> Em validação -> Validado -> Arquivado
-- até ao seu estado atual (o último registo de cada documento).
INSERT INTO HistoricoEstado (id_historico, data_hora, id_documento, id_estado, id_funcionario) VALUES
    (1, '2026-11-16T09:00:00', 1, 1, 16),
    (2, '2026-11-16T10:00:00', 1, 2, 16),
    (3, '2026-11-16T11:00:00', 1, 3, 16),
    (4, '2026-11-16T12:00:00', 1, 4, 16),
    (5, '2026-11-16T13:00:00', 1, 5, 8),
    (6, '2026-11-16T14:00:00', 1, 6, 8),
    (7, '2026-11-16T15:00:00', 1, 7, 8),
    (8, '2026-11-17T09:00:00', 2, 1, 15),
    (9, '2026-11-17T10:00:00', 2, 2, 15),
    (10, '2026-11-17T11:00:00', 2, 3, 15),
    (11, '2026-11-17T12:00:00', 2, 4, 15),
    (12, '2026-11-17T13:00:00', 2, 5, 7),
    (13, '2026-11-18T09:00:00', 3, 1, 12),
    (14, '2026-11-18T10:00:00', 3, 2, 12),
    (15, '2026-11-18T11:00:00', 3, 3, 12),
    (16, '2026-11-18T12:00:00', 3, 4, 12),
    (17, '2026-11-18T13:00:00', 3, 5, 4),
    (18, '2026-11-18T14:00:00', 3, 6, 4),
    (19, '2026-11-18T15:00:00', 3, 7, 4),
    (20, '2026-11-19T09:00:00', 4, 1, 13),
    (21, '2026-11-19T10:00:00', 4, 2, 13),
    (22, '2026-11-19T11:00:00', 4, 3, 13),
    (23, '2026-11-19T12:00:00', 4, 4, 13),
    (24, '2026-11-19T13:00:00', 4, 5, 5),
    (25, '2026-11-19T14:00:00', 4, 6, 5),
    (26, '2026-11-20T09:00:00', 5, 1, 9),
    (27, '2026-11-20T10:00:00', 5, 2, 9),
    (28, '2026-11-20T11:00:00', 5, 3, 9),
    (29, '2026-11-20T12:00:00', 5, 4, 9),
    (30, '2026-11-20T13:00:00', 5, 5, 1),
    (31, '2026-11-21T09:00:00', 6, 1, 14),
    (32, '2026-11-21T10:00:00', 6, 2, 14),
    (33, '2026-11-21T11:00:00', 6, 3, 14),
    (34, '2026-11-21T12:00:00', 6, 4, 14),
    (35, '2026-11-22T09:00:00', 7, 1, 13),
    (36, '2026-11-22T10:00:00', 7, 2, 13),
    (37, '2026-11-22T11:00:00', 7, 3, 13),
    (38, '2026-11-23T09:00:00', 8, 1, 9),
    (39, '2026-11-23T10:00:00', 8, 2, 9),
    (40, '2026-11-23T11:00:00', 8, 3, 9),
    (41, '2026-11-23T12:00:00', 8, 4, 9),
    (42, '2026-11-23T13:00:00', 8, 5, 1),
    (43, '2026-11-23T14:00:00', 8, 6, 1),
    (44, '2026-11-23T15:00:00', 8, 7, 1),
    (45, '2026-11-24T09:00:00', 9, 1, 9),
    (46, '2026-11-24T10:00:00', 9, 2, 9),
    (47, '2026-11-24T11:00:00', 9, 3, 9),
    (48, '2026-11-24T12:00:00', 9, 4, 9),
    (49, '2026-11-24T13:00:00', 9, 5, 1),
    (50, '2026-11-24T14:00:00', 9, 6, 1),
    (51, '2026-11-25T09:00:00', 10, 1, 16),
    (52, '2026-11-26T09:00:00', 11, 1, 14),
    (53, '2026-11-26T10:00:00', 11, 2, 14),
    (54, '2026-11-26T11:00:00', 11, 3, 14),
    (55, '2026-11-26T12:00:00', 11, 4, 14),
    (56, '2026-11-26T13:00:00', 11, 5, 6),
    (57, '2026-11-26T14:00:00', 11, 6, 6),
    (58, '2026-11-26T15:00:00', 11, 7, 6),
    (59, '2026-11-27T09:00:00', 12, 1, 15),
    (60, '2026-11-27T10:00:00', 12, 2, 15);

-- Notificações enviadas por email ou SMS, a partir de mudanças de estado
INSERT INTO Notificacao (id_notificacao, canal, data_envio, mensagem, id_historico, id_funcionario) VALUES
    (1, 'EMAIL', '2026-11-16T12:00:00', 'Foi-lhe encaminhado o documento: Fatura de material de escritório.', 4, 8),
    (2, 'EMAIL', '2026-11-16T12:00:00', 'Cópia, a título informativo, do documento: Fatura de material de escritório.', 4, 3),
    (3, 'EMAIL', '2026-11-16T12:00:00', 'Cópia, a título informativo, do documento: Fatura de material de escritório.', 4, 4),
    (4, 'EMAIL', '2026-11-16T14:00:00', 'Autorização de pagamento da fatura: Fatura de material de escritório.', 6, 3),
    (5, 'EMAIL', '2026-11-17T12:00:00', 'Foi-lhe encaminhado o documento: Fatura de equipamento informático (valor superior a 5000 euros).', 11, 7),
    (6, 'EMAIL', '2026-11-17T12:00:00', 'Cópia, a título informativo, do documento: Fatura de equipamento informático (valor superior a 5000 euros).', 11, 3),
    (7, 'EMAIL', '2026-11-17T12:00:00', 'Cópia, a título informativo, do documento: Fatura de equipamento informático (valor superior a 5000 euros).', 11, 4),
    (8, 'SMS', '2026-11-17T12:00:00', 'Fatura de valor superior a 5000 euros: é necessária a sua validação antes do pagamento (Fatura de equipamento informático (valor superior a 5000 euros)).', 11, 2),
    (9, 'EMAIL', '2026-11-18T12:00:00', 'Foi-lhe encaminhado o documento: Certidão de inexistência de dívidas.', 16, 4),
    (10, 'EMAIL', '2026-11-19T12:00:00', 'Foi-lhe encaminhado o documento: Nota informativa sobre alteração de horários.', 23, 5),
    (11, 'EMAIL', '2026-11-20T12:00:00', 'Foi-lhe encaminhado o documento: Informação de suporte à gestão do orçamento.', 29, 1),
    (12, 'EMAIL', '2026-11-21T12:00:00', 'Foi-lhe encaminhado o documento: Contrato de manutenção de software.', 34, 6),
    (13, 'EMAIL', '2026-11-23T12:00:00', 'Foi-lhe encaminhado o documento: Ofício da Câmara Municipal.', 41, 1),
    (14, 'EMAIL', '2026-11-24T12:00:00', 'Foi-lhe encaminhado o documento: Relatório anual de atividades.', 48, 1),
    (15, 'EMAIL', '2026-11-26T12:00:00', 'Foi-lhe encaminhado o documento: Certidão permanente da empresa.', 55, 6);



/* =====================================================================
   LISTAGENS
   Cada listagem tem uma variável com um valor de exemplo; basta alterar o
   valor para consultar outra UO, estado, documento, dia ou ação.

   Estado atual de um documento = estado da sua mudança de estado mais
   recente (data_hora mais alta em HistoricoEstado).
   ===================================================================== */

/* ---------------------------------------------------------------------
   3.1 - Todos os documentos de uma UO, com os respetivos estados
   --------------------------------------------------------------------- */
DECLARE @uo_31 VARCHAR(100) = 'Direção Geral';

SELECT D.id_documento, D.descricao, U.nome AS uo, E.nome AS estado
FROM Documento D
INNER JOIN UnidadeOrganica U ON U.id_uo = D.id_uo
INNER JOIN HistoricoEstado H ON H.id_documento = D.id_documento
INNER JOIN Estado E ON E.id_estado = H.id_estado
WHERE U.nome = @uo_31
  AND H.data_hora = (SELECT MAX(H2.data_hora)
                     FROM HistoricoEstado H2
                     WHERE H2.id_documento = D.id_documento)
ORDER BY D.id_documento;


/* ---------------------------------------------------------------------
   3.2 - Todos os documentos num determinado estado, com as respetivas UO
   --------------------------------------------------------------------- */
DECLARE @estado_32 VARCHAR(100) = 'Em validação';

SELECT D.id_documento, D.descricao, E.nome AS estado, U.nome AS uo
FROM Documento D
INNER JOIN UnidadeOrganica U ON U.id_uo = D.id_uo
INNER JOIN HistoricoEstado H ON H.id_documento = D.id_documento
INNER JOIN Estado E ON E.id_estado = H.id_estado
WHERE E.nome = @estado_32
  AND H.data_hora = (SELECT MAX(H2.data_hora)
                     FROM HistoricoEstado H2
                     WHERE H2.id_documento = D.id_documento)
ORDER BY D.id_documento;


/* ---------------------------------------------------------------------
   3.3 - "Workflow" completo de um documento (por ordem cronológica)
   --------------------------------------------------------------------- */
DECLARE @documento_33 INT = 1;

SELECT D.id_documento, D.descricao, H.data_hora, E.nome AS estado, F.nome AS executado_por
FROM HistoricoEstado H
INNER JOIN Documento D ON D.id_documento = H.id_documento
INNER JOIN Estado E ON E.id_estado = H.id_estado
INNER JOIN Funcionario F ON F.id_funcionario = H.id_funcionario
WHERE D.id_documento = @documento_33
ORDER BY H.data_hora;


/* ---------------------------------------------------------------------
   3.4 - Todos os documentos entrados num determinado dia
   O dia de exemplo é o de hoje, porque a data de inserção é o
   momento em que o script insere os documentos.
   --------------------------------------------------------------------- */
DECLARE @dia_34 DATE = CAST(GETDATE() AS DATE);

SELECT D.id_documento, D.descricao, D.data_insercao
FROM Documento D
WHERE CAST(D.data_insercao AS DATE) = @dia_34
ORDER BY D.id_documento;


/* ---------------------------------------------------------------------
   3.5 - Todos os documentos entrados num determinado dia, com o estado
         atual e a UO
   --------------------------------------------------------------------- */
DECLARE @dia_35 DATE = CAST(GETDATE() AS DATE);

SELECT D.id_documento, D.descricao, D.data_insercao, E.nome AS estado_atual, U.nome AS uo
FROM Documento D
INNER JOIN UnidadeOrganica U ON U.id_uo = D.id_uo
INNER JOIN HistoricoEstado H ON H.id_documento = D.id_documento
INNER JOIN Estado E ON E.id_estado = H.id_estado
WHERE CAST(D.data_insercao AS DATE) = @dia_35
  AND H.data_hora = (SELECT MAX(H2.data_hora)
                     FROM HistoricoEstado H2
                     WHERE H2.id_documento = D.id_documento)
ORDER BY D.id_documento;


/* ---------------------------------------------------------------------
   3.6 - Todas as notificações associadas a um documento
   Documento de exemplo: 2 (fatura acima de 5000 euros)
   --------------------------------------------------------------------- */
DECLARE @documento_36 INT = 2;

SELECT D.id_documento, D.descricao, N.id_notificacao, N.canal, N.data_envio, N.mensagem, F.nome AS destinatario
FROM Notificacao N
INNER JOIN HistoricoEstado H ON H.id_historico = N.id_historico
INNER JOIN Documento D ON D.id_documento = H.id_documento
INNER JOIN Funcionario F ON F.id_funcionario = N.id_funcionario
WHERE D.id_documento = @documento_36
ORDER BY N.id_notificacao;


/* ---------------------------------------------------------------------
   3.7 - Todas as notificações associadas a uma ação (mudança de estado)
   Ação de exemplo: id_historico 11 (o documento 2 passou a "Encaminhado")
   --------------------------------------------------------------------- */
DECLARE @historico_37 INT = 11;

SELECT H.id_historico, D.descricao AS documento, E.nome AS novo_estado, N.id_notificacao, N.canal, N.mensagem, F.nome AS destinatario
FROM Notificacao N
INNER JOIN HistoricoEstado H ON H.id_historico = N.id_historico
INNER JOIN Documento D ON D.id_documento = H.id_documento
INNER JOIN Estado E ON E.id_estado = H.id_estado
INNER JOIN Funcionario F ON F.id_funcionario = N.id_funcionario
WHERE H.id_historico = @historico_37
ORDER BY N.id_notificacao;
