## Purpose

Permitir a organização dos produtos de cada cardápio em uma hierarquia navegável e flexível de categorias e subcategorias.

## ADDED Requirements

### Requirement: Árvore de categorias com até três níveis

O sistema SHALL permitir categorias e subcategorias em uma árvore de até três níveis por cardápio, preservando a hierarquia válida.

#### Scenario: Categoria no terceiro nível
- **WHEN** o admin cria uma subcategoria vinculada a uma categoria de segundo nível
- **THEN** a categoria é adicionada ao terceiro nível da árvore.

#### Scenario: Limite máximo de profundidade
- **WHEN** o admin tenta criar uma subcategoria no quarto nível
- **THEN** o sistema rejeita a alteração e mantém a árvore válida.

#### Scenario: Ciclo na hierarquia
- **WHEN** o admin tenta mover uma categoria para dentro de uma de suas descendentes
- **THEN** o sistema rejeita a alteração.

### Requirement: Produtos em múltiplas categorias

O sistema SHALL permitir que um produto publicado esteja vinculado a uma ou mais categorias.

#### Scenario: Produto presente em duas categorias
- **WHEN** o admin associa uma pizza a Pizzas e Vegetarianos
- **THEN** a pizza fica acessível pelas duas categorias.
