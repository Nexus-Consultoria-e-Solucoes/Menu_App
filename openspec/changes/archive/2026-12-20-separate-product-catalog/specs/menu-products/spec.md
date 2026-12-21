## MODIFIED Requirements

### Requirement: Informações do produto

O sistema SHALL permitir o cadastro e edição independente de produtos com nome, descrição, preço opcional e suas mídias, no catálogo da marca. A escolha de cardápios e categorias pertence à administração de cada cardápio.

#### Scenario: Cadastro sem cardápio
- **WHEN** um admin com permissão de conteúdo compartilhado cadastra um produto
- **THEN** o produto integra o catálogo da marca sem criar vínculos com cardápios ou categorias.

#### Scenario: Consulta de um produto publicado
- **WHEN** um visitante acessa um produto publicado e disponível em um cardápio ao qual foi associado
- **THEN** ele pode visualizar seu nome, descrição e mídias, além de todos os preços informados para o contexto consultado.

### Requirement: Dados mínimos para publicar

O sistema SHALL exigir nome, descrição e ao menos uma foto ou vídeo válido selecionado como mídia de capa para publicar um produto no catálogo da marca. Quando a marca escolher informar preços, o preço base e todos os preços base das variações devem estar preenchidos.

#### Scenario: Publicação de um produto completo
- **WHEN** um admin autorizado publica um produto com seus dados obrigatórios e uma mídia válida marcada como capa, sem vínculos com cardápios
- **THEN** o produto fica publicado no catálogo da marca e poderá ser apresentado nos cardápios e unidades correspondentes quando for associado.

#### Scenario: Produto com conteúdo incompleto
- **WHEN** um admin tenta publicar um produto sem mídia válida, sem mídia de capa marcada ou com um dos dados obrigatórios ausentes
- **THEN** o sistema informa os dados faltantes e permite preservar o produto em rascunho.

#### Scenario: Publicação de um produto sem preço
- **WHEN** o admin publica um produto com nome, descrição e mídia válida marcada como capa, escolhendo omitir todos os preços
- **THEN** o produto pode ser publicado sem valores monetários.
