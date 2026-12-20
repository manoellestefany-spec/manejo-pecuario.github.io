-- =========================================================================
-- PROJETO PRÁTICO: SISTEMA DE MANEJO PECUÁRIO
-- ARQUIVO: script-ddl.sql (Definição e Evolução da Estrutura - DDL)
-- =========================================================================

--Começo apagando o banco se ele já existir para não dar erro quando eu rodar tudo de novo
DROP DATABASE IF EXISTS manejopecuario;
CREATE DATABASE manejopecuario;
USE manejopecuario;

-- ---------------------------------------------------------------------------------------------
-- 1. TABELA PASTO
-- Aqui eu guardo as áreas físicas da fazenda.
-- Coloquei UNIQUE no nome para não cadastrar dois pasto iguais e CHECK para
-- garantir que ninguém coloque uma areá negativa ou zerada.
-- ---------------------------------------------------------------------------------------------
CREATE TABLE pasto (
  id_pasto INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  nome_pasto VARCHAR(100) NOT NULL UNIQUE,
  area_hectares DECIMAL(10,2) NOT NULL CHECK (area_hectares > 0),
  tipo_capim VARCHAR(50) NOT NULL
);

-- --------------------------------------------------------------------------------------------
-- 2. TABELA LOTE (Apliquei a 3FN aqui!)
-- Para não ficar repetindo o tipo de capim e o tamanho do pasto em todo lote,
-- eu só coloquei o id_pasto como chave estrangeira.
-- Usei ON DELETE RESTRICT  para impedir que alguém apague um pasto sem querer se 
-- ainda tiver algum lote lá dentro.
-- --------------------------------------------------------------------------------------------
CREATE TABLE lote (
  id_lote INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  nome_lote VARCHAR(100) NOT NULL UNIQUE,
  capacidade_maxima INT UNSIGNED NOT NULL CHECK (capacidade_maxima > 0),
  id_pasto INT UNSIGNED NOT NULL,
  CONSTRAINT fk_lote_pasto FOREIGN KEY (id_pasto) REFERENCES pasto(id_pasto) ON DELETE RESTRICT
);

-- ---------------------------------------------------------------------------------------------
-- 3. TABELA VENDA
-- Guarda as informações gerais de venda (data, quem comprou e o valor total).
-- ---------------------------------------------------------------------------------------------
CREATE TABLE venda (
  id_venda INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  data_venda DATE NOT NULL,
  comprador VARCHAR(150) NOT NULL,
  valor_total_transacao DECIMAL(12,2) NOT NULL CHECK (valor_total_transacao >= 0)
);

-- ---------------------------------------------------------------------------------------------
-- 4. TABELA ANIMAL (Principal tabela do Sistema - 1FN e 3FN)
-- O brinco é UNIQUE porque cada boi tem o seu número próprio.
-- O id_lote é obrigatório (todo boi tem que estar em algum lote), mas o
-- id_venda aceita NULL porque enquanto o boi está vivo na fazenda ele ainda
-- não foi vendido.
-- Tirei pesagens e vacinas daqui para não criar colunas repetidas (1FN).
-- ----------------------------------------------------------------------------------------------
CREATE TABLE animal (
  id_animal INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  brinco_identificacao VARCHAR(50) NOT NULL UNIQUE,
  data_nascimento DATE NOT NULL,
  sexo CHAR(1) NOT NULL CHECK (sexo IN ('M', 'F')),
  raca VARCHAR(50) NOT NULL,
  status_animal VARCHAR(20) NOT NULL DEFAULT 'Ativo' CHECK (status_animal IN ('Ativo', 'Vendido', 'Morto')),
  id_lote INT UNSIGNED NOT NULL,
  id_venda INT UNSIGNED NULL,
  CONSTRAINT fk_animal_lote FOREIGN KEY (id_lote) REFERENCES lote(id_lote),
  CONSTRAINT fk_animal_venda FOREIGN KEY (id_venda) REFERENCES venda(id_venda)
);

-- -----------------------------------------------------------------------------------------------
-- 5. TABELA PESAGEM (Solução da 1FN)
-- Como o mesmo boi passa várias vezes na balaça, criei essa tabela separada
-- para guardar todo o histórico sem misturar vários pesos numa mesma célula.
-- Usei ON DELETE CASCADE: se o boi for apagado, as pesagens dele vão junto.
-- -----------------------------------------------------------------------------------------------
CREATE TABLE pesagem (
  id_pesagem INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  data_pesagem DATE NOT NULL,
  peso_kg DECIMAL(6,2) NOT NULL CHECK (peso_kg > 0),
  id_animal INT UNSIGNED NOT NULL,
  CONSTRAINT fk_pesagem_animal FOREIGN KEY (id_animal) REFERENCES animal(id_animal) ON DELETE CASCADE
);

-- -----------------------------------------------------------------------------------------------
-- 6. TABELA VACINA
-- Funciona como um catálogo dos remédios/vacinas disponíveis na fazenda.
-- -----------------------------------------------------------------------------------------------
CREATE TABLE vacina (
  id_vacina INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  nome_vacina VARCHAR(100) NOT NULL UNIQUE,
  fabricante VARCHAR(100) NOT NULL,
  periodo_validade_dias INT UNSIGNED NOT NULL CHECK (periodo_validade_dias > 0)
);

-- -----------------------------------------------------------------------------------------------
-- 7. TABELA APLICACAO_VACINA (Solução da 2FN para relação N:N)
-- Um boi toma várias vacinas e uma vacina serve pra vários bois.
-- Essa tabela associativa resolve isso e guarda a data e a dose exata
-- daquele momento da vacinação (atributos que só pertencem ao evento).
-- ------------------------------------------------------------------------------------------------
CREATE TABLE aplicacao_vacina (
  id_aplicacao INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  data_aplicacao DATE NOT NULL,
  dose_ml DECIMAL(5,2) NOT NULL CHECK (dose_ml > 0),
  id_animal INT UNSIGNED NOT NULL,
  id_vacina INT UNSIGNED NOT NULL,
  CONSTRAINT fk_aplicacao_animal FOREIGN KEY (id_animal) REFERENCES animal(id_animal) ON DELETE CASCADE,
  CONSTRAINT fk_aplicacao_vacina FOREIGN KEY (id_vacina) REFERENCES vacina(id_vacina)
);

-- ---------------------------------------------------------------------------------------------------
-- 8. TABELA OBITO (Relação 1:1)
-- Nem todo boi morre na fazenda (muitos são vendidos).
-- Coloquei UNIQUE na chave estrangeira id_animal para garantir que o mesmo
-- boi não possa ter mais de um óbito cadastrado.
-- ----------------------------------------------------------------------------------------------------
CREATE TABLE obito (
  id_obito INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  data_obito DATE NOT NULL,
  motivo VARCHAR(255) NOT NULL,
  observacao_veterinaria VARCHAR(255) DEFAULT 'Sem observações adicionais',
  id_animal INT UNSIGNED NOT NULL UNIQUE,
  CONSTRAINT fk_obito_animal FOREIGN KEY (id_animal) REFERENCES animal(id_animal) ON DELETE CASCADE
);

-- =========================================================================
-- ETAPA 1: EVOLUÇÃO DA ESTRUTURA DO BANCO (ALTER TABLE)
-- Depois que o sistema começou a rodar, surgiram novas necessidades:
-- =========================================================================

-- Na tabela pasto: adicionei status_pasto com DEFAULT 'Disponível' para não
-- quebrar os pastos já cadastrados, e aumentei nome_pasto pra caber nomes
-- mais completos (como o de isolamento e quarentena).
ALTER TABLE pasto
  ADD COLUMN status_pasto VARCHAR(20) NOT NULL DEFAULT 'Disponível'
    CHECK (status_pasto IN ('Disponível', 'Em Descanso', 'Manutenção')),
  MODIFY COLUMN nome_pasto VARCHAR(150) NOT NULL;

-- Na tabela venda: o financeiro pediu pra registrar como o comprador pagou
-- e um campo de observação pro romaneio de embarque.
ALTER TABLE venda
  ADD COLUMN forma_pagamento VARCHAR(30) NOT NULL DEFAULT 'PIX / Transferência'
    CHECK (forma_pagamento IN ('PIX / Transferência', 'Boleto 30 Dias', 'À Vista', 'Cheque')),
  ADD COLUMN observacao_comercial VARCHAR(255) DEFAULT 'Venda padrão de rebanho';
