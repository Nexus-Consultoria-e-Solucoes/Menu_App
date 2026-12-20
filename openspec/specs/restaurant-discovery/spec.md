# restaurant-discovery Specification

## Purpose

Disponibilizar um diretório público de restaurantes da plataforma e permitir que visitantes descubram estabelecimentos por nome, cidade e tipo de cozinha.

## Requirements

### Requirement: Diretório de restaurantes

O sistema SHALL disponibilizar na página inicial uma seleção navegável de unidades ativas de marcas de restaurantes, exibindo a marca, o endereço de cada unidade e o respectivo link público.

#### Scenario: Acesso à página inicial
- **WHEN** um visitante acessa a página inicial da plataforma
- **THEN** ele pode descobrir estabelecimentos disponíveis e acessar seus perfis públicos.

### Requirement: Busca e filtros de restaurantes

O sistema SHALL permitir buscar restaurantes pelo nome e filtrar os resultados por cidade e tipo de cozinha.

#### Scenario: Busca por nome
- **WHEN** o visitante pesquisa pelo nome de um restaurante
- **THEN** o diretório apresenta os estabelecimentos compatíveis com a pesquisa.

#### Scenario: Combinação de filtros
- **WHEN** o visitante seleciona cidade e tipo de cozinha
- **THEN** os resultados apresentam restaurantes que atendem aos filtros selecionados.

#### Scenario: Marca com várias unidades
- **WHEN** duas unidades da mesma marca atendem aos filtros selecionados
- **THEN** cada unidade aparece como um resultado individual, com seu endereço e identificação da marca.

### Requirement: Tipos de cozinha

O sistema SHALL permitir ao super admin gerenciar uma lista de tipos de cozinha e permitir que cada marca selecione uma ou mais opções aplicáveis.

#### Scenario: Seleção de tipos de cozinha
- **WHEN** um admin autorizado associa dois tipos de cozinha à marca
- **THEN** os estabelecimentos da marca podem ser encontrados por ambos os tipos na busca pública.
