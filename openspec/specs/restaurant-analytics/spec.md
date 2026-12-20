# restaurant-analytics Specification

## Purpose

Permitir a cada restaurante acompanhar o uso do seu cardápio público por meio de métricas agregadas de navegação e visualização do conteúdo.

## Requirements

### Requirement: Métricas de utilização

O sistema SHALL disponibilizar métricas por marca e unidade de acessos, visualizações de produtos, visualizações de categorias, tempo médio em foco por produto, origem do tráfego e tipo de dispositivo, com seleção de período. A abertura de uma página pública do restaurante conta como acesso. Os relatórios agrupam as métricas diárias em UTC.

#### Scenario: Visualizações sucessivas durante a mesma visita
- **WHEN** um visitante abre a página do restaurante, uma categoria e um produto
- **THEN** são contabilizados três acessos, uma visualização de categoria e uma visualização de produto.

#### Scenario: Consulta das métricas do restaurante
- **WHEN** um admin acessa o painel de métricas e seleciona um período
- **THEN** ele pode consultar os indicadores de navegação das unidades autorizadas no período escolhido.

#### Scenario: Visão consolidada da plataforma
- **WHEN** o super admin consulta seu painel consolidado e seleciona um período
- **THEN** ele pode consultar os indicadores de utilização da plataforma no período escolhido.

### Requirement: Visualizações no feed

O sistema SHALL contabilizar cada categoria selecionada e cada produto que entra em foco no feed como visualização específica, inclusive no carregamento inicial. Os movimentos internos do feed preservam a contagem do acesso original à página.

#### Scenario: Navegação no mesmo feed
- **WHEN** o visitante abre o cardápio em Destaques, percorre dois produtos e seleciona outra categoria com um produto em foco
- **THEN** a abertura do cardápio conta como um acesso, cada categoria selecionada conta como visualização de categoria e cada produto que entra em foco conta como visualização de produto.

#### Scenario: Troca de mídia de um produto
- **WHEN** o visitante navega entre vídeos e fotos mantendo o mesmo produto em foco
- **THEN** a navegação das mídias continua associada à mesma visualização de produto.

### Requirement: Tempo médio de visualização de produto

O sistema SHALL medir o tempo durante o qual cada produto permanece em foco com a página visível, abrangendo fotos, vídeos e as demais informações do produto. O relatório SHALL apresentar o tempo médio por produto no período e contexto autorizados.

#### Scenario: Permanência no produto
- **WHEN** um visitante mantém um produto em foco por dez segundos em uma página visível antes de navegar para outro
- **THEN** a visualização do primeiro produto contribui com dez segundos para a apuração do tempo médio.

#### Scenario: Página oculta
- **WHEN** o visitante deixa a página em segundo plano durante o período em que um produto permanece em foco
- **THEN** o tempo em que a página fica oculta não contribui para a métrica de visualização do produto.

#### Scenario: Tempo médio agregado
- **WHEN** há visualizações mensuradas de um produto com duração de cinco e quinze segundos no período e contexto autorizados
- **THEN** o painel apresenta tempo médio de dez segundos por visualização mensurada do produto.

### Requirement: Isolamento de métricas

O sistema SHALL restringir o acesso administrativo aos dados analíticos de acordo com a marca vinculada ao usuário e suas unidades autorizadas.

#### Scenario: Acesso à página geral da marca sem unidade
- **WHEN** o super admin ou um admin da marca com permissão de conteúdo compartilhado consulta as métricas gerais da marca
- **THEN** o painel permite consultar também os acessos sem unidade selecionada, respeitando as permissões das demais métricas.

#### Scenario: Visualização das métricas de outro restaurante
- **WHEN** um admin solicita métricas de um restaurante diferente do seu vínculo
- **THEN** o sistema rejeita o acesso.

#### Scenario: Métricas de unidade não autorizada
- **WHEN** um admin solicita métricas de uma unidade da mesma marca para a qual não possui autorização
- **THEN** o sistema rejeita o acesso.

### Requirement: Retenção de eventos brutos

O sistema SHALL manter eventos brutos de analytics por 30 dias, preservando suas métricas agregadas após esse período.

#### Scenario: Eventos com mais de 30 dias
- **WHEN** um evento ultrapassa o período de retenção de 30 dias
- **THEN** seus indicadores consolidados permanecem disponíveis e o evento bruto é removido após consolidação.
