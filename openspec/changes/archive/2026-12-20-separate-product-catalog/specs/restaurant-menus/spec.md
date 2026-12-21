## MODIFIED Requirements

### Requirement: Compartilhamento de produtos

O sistema SHALL permitir que o admin com permissão de conteúdo compartilhado selecione, na administração de cada cardápio, os produtos existentes no catálogo da marca e as categorias desse cardápio a que pertencem. O mesmo produto pode integrar diferentes cardápios da marca.

#### Scenario: Composição de um cardápio
- **WHEN** o admin seleciona um produto do catálogo e o associa a uma categoria do cardápio em edição
- **THEN** o produto passa a integrar o cardápio nessa categoria.

#### Scenario: Reutilização de um produto
- **WHEN** o admin inclui um produto existente em outro cardápio do restaurante
- **THEN** o mesmo produto passa a integrar ambos os cardápios, com suas categorias administradas por cardápio.

#### Scenario: Remoção de um vínculo de categoria
- **WHEN** o admin remove um produto de uma categoria do cardápio
- **THEN** ele permanece no cardápio caso esteja em qualquer outra categoria ou em Destaques.

#### Scenario: Remoção completa de um produto do cardápio
- **WHEN** o admin remove o último vínculo de categoria de um produto, incluindo Destaques, respeitando os requisitos de publicação do cardápio
- **THEN** o produto deixa de integrar o cardápio, e suas configurações de preços específicos e disponibilidade nesse cardápio são removidas. O produto continua no catálogo da marca e em seus outros cardápios.

## ADDED Requirements

### Requirement: Configurações contextuais na edição do cardápio

O sistema SHALL permitir administrar os preços específicos por cardápio, as sobrescritas por unidade e cardápio e a disponibilidade contextual dos produtos na edição do cardápio, respeitando as permissões existentes de conteúdo compartilhado e de cada unidade.

#### Scenario: Configuração contextual de produto
- **WHEN** um administrador autorizado altera o preço específico ou a disponibilidade de um produto na edição do cardápio
- **THEN** a alteração é aplicada ao produto no contexto selecionado, mantendo os preços base no cadastro independente do produto.
