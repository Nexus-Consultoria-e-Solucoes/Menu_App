## Purpose

Permitir a cada restaurante acompanhar o uso do seu cardápio público por meio de métricas agregadas de navegação e visualização do conteúdo.

## ADDED Requirements

### Requirement: Métricas de utilização

O sistema SHALL disponibilizar métricas por marca e unidade de acessos, visualizações de produtos, visualizações de categorias, origem do tráfego e tipo de dispositivo, com seleção de período. Cada visualização de página pública de um restaurante conta como um acesso; páginas de categorias e produtos também contabilizam suas métricas específicas. Os relatórios agrupam as métricas diárias em UTC.

#### Scenario: Visualizações sucessivas durante a mesma visita
- **WHEN** um visitante abre a página do restaurante, uma categoria e um produto
- **THEN** são contabilizados três acessos, uma visualização de categoria e uma visualização de produto.

#### Scenario: Consulta das métricas do restaurante
- **WHEN** um admin acessa o painel de métricas e seleciona um período
- **THEN** ele pode consultar os indicadores de navegação das unidades autorizadas no período escolhido.

#### Scenario: Visão consolidada da plataforma
- **WHEN** o super admin consulta seu painel consolidado e seleciona um período
- **THEN** ele pode consultar os indicadores de utilização da plataforma no período escolhido.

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
