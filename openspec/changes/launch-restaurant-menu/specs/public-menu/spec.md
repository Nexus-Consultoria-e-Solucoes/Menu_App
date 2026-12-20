## Purpose

Permitir que visitantes consultem informações dos restaurantes e que naveguem pelos seus cardápios e produtos publicados por meio de URLs compartilháveis.

## ADDED Requirements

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

### Requirement: Experiência em dispositivos móveis

O sistema SHALL adaptar suas páginas públicas a telas de celulares, tablets e computadores.

#### Scenario: Acesso por celular
- **WHEN** o visitante abre um cardápio em um dispositivo móvel
- **THEN** as informações e controles de navegação ficam disponíveis em um layout responsivo.

### Requirement: Idioma e moeda da primeira release

O sistema SHALL disponibilizar as interfaces em português do Brasil e registrar e exibir preços em reais (BRL) na primeira release.

#### Scenario: Exibição de valores
- **WHEN** um visitante consulta um produto com preço informado
- **THEN** o valor é apresentado com formatação monetária adequada ao real brasileiro.
