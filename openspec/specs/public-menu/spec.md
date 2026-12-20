# public-menu Specification

## Purpose

Permitir que visitantes consultem informações dos restaurantes e que naveguem pelos seus cardápios e produtos publicados por meio de URLs compartilháveis.

## Requirements

### Requirement: Página pública por restaurante

O sistema SHALL disponibilizar uma página pública no domínio da plataforma identificada pelo slug individual da marca do restaurante.

#### Scenario: Abertura direta do link
- **WHEN** um visitante acessa a URL pública de uma marca ativa
- **THEN** ele pode consultar o perfil da marca, selecionar uma unidade e acessar os respectivos cardápios.

### Requirement: Navegação pública sem login obrigatório

O sistema SHALL disponibilizar o conteúdo publicado de cardápios, categorias e produtos a clientes autenticados e visitantes anônimos.

#### Scenario: Abertura de um prato
- **WHEN** um visitante acessa a página de um prato pelo cardápio
- **THEN** ele pode ver suas informações, mídias, variações e preços informados sem precisar de uma conta.

#### Scenario: Prato sem preço informado
- **WHEN** o visitante acessa a listagem ou a página de um produto sem preços
- **THEN** a interface apresenta o produto e suas variações omitindo inteiramente o campo de preço.

### Requirement: Busca e filtros no cardápio

O sistema SHALL permitir buscar produtos pelo nome e descrição, navegar pelas categorias e filtrar por características alimentares cadastradas pelo restaurante.

#### Scenario: Busca com filtro alimentar
- **WHEN** um visitante consulta o cardápio com uma palavra de busca e seleciona uma característica alimentar
- **THEN** o resultado inclui produtos do contexto atual que correspondem à busca e ao filtro aplicado.

#### Scenario: Busca ou filtro a partir de Destaques
- **WHEN** um visitante pesquisa um termo ou aplica um filtro alimentar estando em Destaques
- **THEN** são considerados os produtos públicos visíveis de todo o cardápio, mesmo aqueles que não foram selecionados em Destaques.

### Requirement: Experiência em dispositivos móveis

O sistema SHALL adaptar suas páginas públicas a telas de celulares, tablets e computadores.

#### Scenario: Acesso por celular
- **WHEN** o visitante abre um cardápio em um dispositivo móvel
- **THEN** as informações e controles de navegação ficam disponíveis em um layout responsivo.

### Requirement: Feed de produtos por categoria

O sistema SHALL oferecer um feed imersivo com um produto em foco por vez e navegação fixa de categorias no topo. A abertura normal do cardápio seleciona Destaques, ou a primeira categoria com produtos visíveis caso todos os destaques estejam ocultos no contexto da unidade. O movimento vertical percorre os produtos da categoria selecionada ou os resultados de busca e filtros ativos.

#### Scenario: Entrada no cardápio
- **WHEN** o visitante abre o cardápio sem selecionar uma categoria
- **THEN** se houver produtos visíveis em Destaques, a categoria é selecionada e seu primeiro produto aparece em foco com a mídia de entrada, nome, descrição e preços informados.

#### Scenario: Destaques ocultos em uma unidade
- **WHEN** o visitante abre o cardápio em uma unidade onde todos os produtos selecionados em Destaques estão temporariamente ocultos
- **THEN** o sistema seleciona a primeira categoria com produtos visíveis conforme a ordem de categorias do cardápio.

#### Scenario: Cardápio sem produtos visíveis
- **WHEN** o visitante abre o cardápio em uma unidade onde nenhuma categoria possui produtos visíveis
- **THEN** é apresentado um estado vazio de cardápio sem produtos visíveis.

#### Scenario: Rolagem vertical do feed
- **WHEN** o visitante rola verticalmente o cardápio com uma categoria selecionada
- **THEN** o foco passa ao produto anterior ou seguinte dessa categoria, exibindo a mídia de entrada do produto alcançado.

#### Scenario: Troca de categoria
- **WHEN** o visitante escolhe outra categoria no topo
- **THEN** o feed passa a exibir os produtos da categoria escolhida, mantendo disponível a navegação superior.

#### Scenario: Produto com indisponibilidade contextual
- **WHEN** o produto está oculto temporariamente no contexto do cardápio e unidade consultados
- **THEN** ele não aparece no feed dessa unidade e cardápio.

### Requirement: Mídia imersiva com navegação sobreposta

O sistema SHALL apresentar a mídia do produto em foco desde o limite superior da área do feed, com marca e categorias horizontais sobrepostas à foto ou ao vídeo em uma camada translúcida. A navegação permanece legível e acessível durante a rolagem sem reservar uma faixa opaca acima da mídia.

#### Scenario: Foto ou vídeo em destaque
- **WHEN** o visitante consulta um produto em foco em um celular ou computador
- **THEN** a mídia preenche a área do feed e permanece visível atrás da navegação fixa superior, cujos controles de categoria apresentam estados visuais distintos.

#### Scenario: Alternância de mídias e categorias
- **WHEN** o visitante troca a mídia ou a categoria selecionada
- **THEN** os controles superiores permanecem sobrepostos à nova mídia e disponíveis para navegação.

#### Scenario: Controles de vídeo
- **WHEN** a mídia em foco é um vídeo
- **THEN** os controles translúcidos de áudio e reprodução aparecem sobre o vídeo sem deslocar seu enquadramento.

### Requirement: Navegação horizontal pelas mídias

O sistema SHALL permitir que o visitante percorra as mídias do produto em foco por movimento horizontal ou pelos controles de anterior e próximo, mantendo o produto e a categoria selecionados.

#### Scenario: Navegação entre mídias do produto
- **WHEN** o visitante usa o controle de mídia anterior ou próxima de um produto com várias fotos ou vídeos
- **THEN** a mídia exibida muda dentro do mesmo produto e a categoria e o produto em foco são preservados.

### Requirement: Drawer de detalhes do produto

O sistema SHALL apresentar o nome e a descrição do produto em formato de legenda no feed. A ação de detalhes abre um drawer inferior em telas móveis e um drawer lateral esquerdo em desktop, contendo descrição completa, características alimentares, variações e preços informados do produto.

#### Scenario: Consulta das informações e variações
- **WHEN** o visitante navega por um produto no feed
- **THEN** ele tem acesso ao nome, descrição, características, variações e valores informados, respeitando a disponibilidade e as regras de preços opcionais do contexto.

#### Scenario: Legenda do produto durante a navegação por mídias
- **WHEN** o visitante alterna entre fotos e vídeos de um produto
- **THEN** a descrição do produto permanece apresentada como legenda do item em foco.

#### Scenario: Detalhes em dispositivo móvel
- **WHEN** o visitante abre os detalhes do produto em um celular
- **THEN** o drawer abre a partir da parte inferior e apresenta as informações completas do produto em foco.

#### Scenario: Detalhes em desktop
- **WHEN** o visitante abre os detalhes do produto em um computador
- **THEN** o drawer abre a partir do lado esquerdo e apresenta as informações completas do produto em foco.

#### Scenario: Fechamento dos detalhes
- **WHEN** o visitante fecha o drawer de detalhes
- **THEN** retorna ao mesmo produto no feed e à posição correspondente de sua galeria.

### Requirement: Reprodução do vídeo em foco

O sistema SHALL iniciar automaticamente e sem som a reprodução da mídia de vídeo em destaque no feed, com controle para o visitante ativar o áudio. Vídeos fora de foco permanecem pausados.

#### Scenario: Vídeo que entra em foco
- **WHEN** o visitante alcança um produto ou uma mídia cuja apresentação atual é um vídeo
- **THEN** o vídeo começa a reproduzir sem áudio, quando o navegador permite, e o controle de áudio fica disponível.

#### Scenario: Saída de foco durante uma reprodução
- **WHEN** o visitante troca de produto ou de mídia enquanto um vídeo está sendo reproduzido
- **THEN** o vídeo anterior é pausado.

### Requirement: Idioma e moeda da primeira release

O sistema SHALL disponibilizar as interfaces em português do Brasil e registrar e exibir preços em reais (BRL) na primeira release.

#### Scenario: Exibição de valores
- **WHEN** um visitante consulta um produto com preço informado
- **THEN** o valor é apresentado com formatação monetária adequada ao real brasileiro.
