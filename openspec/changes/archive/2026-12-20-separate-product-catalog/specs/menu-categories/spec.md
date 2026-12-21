## RENAMED Requirements

- FROM: `### Requirement: Árvore de categorias com até três níveis`
- TO: `### Requirement: Árvore de categorias com até dois níveis`

## MODIFIED Requirements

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
