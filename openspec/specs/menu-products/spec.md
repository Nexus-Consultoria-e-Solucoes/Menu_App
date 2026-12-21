# menu-products Specification

## Purpose

Permitir o cadastro e a manutenção dos pratos ou produtos, incluindo informações comerciais, variações, publicação e disponibilidade temporária.

## Requirements

### Requirement: Informações do produto

O sistema SHALL permitir o cadastro e edição independente de produtos com nome, descrição, preço opcional e suas mídias, no catálogo da marca. A escolha de cardápios e categorias pertence à administração de cada cardápio.

#### Scenario: Cadastro sem cardápio
- **WHEN** um admin com permissão de conteúdo compartilhado cadastra um produto
- **THEN** o produto integra o catálogo da marca sem criar vínculos com cardápios ou categorias.

#### Scenario: Consulta de um produto publicado
- **WHEN** um visitante acessa um produto publicado e disponível em um cardápio ao qual foi associado
- **THEN** ele pode visualizar seu nome, descrição e mídias, além de todos os preços informados para o contexto consultado.

### Requirement: Características alimentares

O sistema SHALL permitir associar características alimentares a um produto a partir de uma lista padronizada gerenciada pelo super admin.

#### Scenario: Características de um produto
- **WHEN** um admin com permissão de conteúdo compartilhado seleciona as características alimentares do produto
- **THEN** o produto apresenta as características selecionadas e pode ser localizado pelos filtros correspondentes.

### Requirement: Preços opcionais e variações

O sistema SHALL permitir que a marca escolha, por produto, informar o preço do produto e de todas as suas variações ou omitir todos os seus preços. Essa escolha é global para toda a marca.

#### Scenario: Produto com tamanhos diferentes
- **WHEN** o admin cadastra três tamanhos de pizza com valores diferentes
- **THEN** os três tamanhos e seus respectivos preços ficam disponíveis para configurar e consultar publicamente.

#### Scenario: Produto com variações sem preço
- **WHEN** a marca escolhe cadastrar um produto e suas variações sem preços
- **THEN** os campos monetários ficam ausentes em todos os cardápios e unidades, e todas as variações continuam consultáveis.

#### Scenario: Preços incompletos de produto publicado com preços
- **WHEN** o admin tenta publicar um produto com preços informados, mas falta o valor do produto ou de uma variação cadastrada
- **THEN** o sistema informa os valores faltantes e permite manter o item em rascunho.

### Requirement: Publicação e rascunhos

O sistema SHALL permitir manter produtos em rascunho ou publicados globalmente na marca e aplicar imediatamente alterações aos produtos publicados.

#### Scenario: Produto em rascunho
- **WHEN** o admin salva um produto em rascunho
- **THEN** o produto fica acessível para administração e permanece fora dos cardápios públicos de todas as unidades da marca.

#### Scenario: Alteração de um produto publicado
- **WHEN** o admin salva uma alteração em um produto publicado
- **THEN** a versão atualizada fica disponível ao público sem uma etapa adicional de publicação.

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

### Requirement: Indisponibilidade temporária

O sistema SHALL permitir configurar a indisponibilidade temporária de cada produto para uma combinação específica de unidade e cardápio, com opção de ocultá-lo ou apresentá-lo com indicação de indisponibilidade.

#### Scenario: Produto oculto temporariamente
- **WHEN** o restaurante configura ocultação de um produto indisponível em uma combinação de unidade e cardápio
- **THEN** o produto deixa de aparecer na navegação e nos resultados da busca pública desse contexto enquanto estiver indisponível.

#### Scenario: Acesso direto a um produto oculto temporariamente
- **WHEN** um visitante acessa diretamente a URL de um produto publicado que está temporariamente oculto em uma combinação de unidade e cardápio
- **THEN** a página continua acessível e informa que o produto está indisponível nesse contexto.

#### Scenario: Produto visível e indisponível
- **WHEN** o restaurante configura exibição de um produto indisponível em uma combinação de unidade e cardápio
- **THEN** o visitante pode visualizar o produto acompanhado do seu estado de indisponibilidade nesse contexto.

#### Scenario: Produto compartilhado entre unidades e cardápios
- **WHEN** um admin autorizado torna um produto indisponível em determinado cardápio de uma unidade
- **THEN** os demais cardápios e unidades continuam utilizando a disponibilidade configurada nos respectivos contextos.

#### Scenario: Restauração de disponibilidade
- **WHEN** um admin autorizado marca novamente como disponível um produto publicado em determinada unidade e cardápio
- **THEN** o produto volta a aparecer normalmente nesse contexto sem alterar sua publicação global.
