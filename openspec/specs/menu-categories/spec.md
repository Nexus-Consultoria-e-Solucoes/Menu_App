# menu-categories Specification

## Purpose

Permitir a organização dos produtos de cada cardápio em uma hierarquia navegável e flexível de categorias e subcategorias.

## Requirements

### Requirement: Árvore de categorias com até dois níveis

O sistema SHALL permitir categorias principais e subcategorias em uma árvore de até dois níveis por cardápio, preservando a hierarquia válida.

#### Scenario: Subcategoria no segundo nível
- **WHEN** o admin cria uma subcategoria vinculada a uma categoria principal
- **THEN** a categoria é adicionada ao segundo nível da árvore.

#### Scenario: Categoria no terceiro nível
- **WHEN** o admin tenta criar uma subcategoria vinculada a uma categoria de segundo nível
- **THEN** o sistema rejeita o cadastro.

#### Scenario: Limite máximo de profundidade
- **WHEN** o admin tenta mover uma categoria de forma a exceder dois níveis
- **THEN** o sistema rejeita a alteração e mantém a árvore válida.

#### Scenario: Ciclo na hierarquia
- **WHEN** o admin tenta mover uma categoria para dentro de uma de suas descendentes
- **THEN** o sistema rejeita a alteração.

#### Scenario: Migração de categoria de terceiro nível
- **WHEN** uma categoria de terceiro nível existe antes da migração
- **THEN** ela passa ao segundo nível sob a mesma categoria principal, preservando sua identidade, vínculos de produtos e endereço.

### Requirement: Produtos em múltiplas categorias

O sistema SHALL permitir que um produto publicado esteja vinculado a uma ou mais categorias.

#### Scenario: Produto presente em duas categorias
- **WHEN** o admin associa uma pizza a Pizzas e Vegetarianos
- **THEN** a pizza fica acessível pelas duas categorias.

### Requirement: Categoria Destaques

O sistema SHALL disponibilizar a categoria Destaques em cada cardápio, apresentá-la na navegação superior e selecioná-la na abertura normal do cardápio, respeitando o tratamento de indisponibilidade do contexto público. O admin com permissão de conteúdo compartilhado seleciona e ordena por cardápio os produtos que compõem essa categoria obrigatória para publicação.

#### Scenario: Destaques na navegação
- **WHEN** o visitante acessa o cardápio público
- **THEN** a categoria Destaques está disponível na navegação superior e pode ser selecionada durante a consulta.

#### Scenario: Acesso direto a uma categoria
- **WHEN** o visitante acessa a URL de outra categoria específica do cardápio
- **THEN** os produtos correspondentes à categoria solicitada ficam disponíveis conforme as regras de publicação e disponibilidade.

#### Scenario: Seleção e ordenação de Destaques
- **WHEN** o admin com permissão de conteúdo compartilhado seleciona dois ou mais produtos do cardápio para Destaques e altera sua ordem
- **THEN** os produtos visíveis em Destaques são apresentados na ordem configurada para esse cardápio.

#### Scenario: Destaques de cardápios distintos
- **WHEN** um produto pertence a dois cardápios da marca e é selecionado para Destaques de um deles
- **THEN** a seleção e a ordem de Destaques do outro cardápio são administradas independentemente.

#### Scenario: Migração de cardápio publicado existente
- **WHEN** um cardápio já publicado possui produtos publicados e nenhuma seleção de Destaques na migração para o feed
- **THEN** o primeiro produto publicado na ordem atual do cardápio é selecionado em Destaques e pode ser substituído pelo admin.
