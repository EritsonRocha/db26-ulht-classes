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
use master;

--Just in case I need to constantly update my stuff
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