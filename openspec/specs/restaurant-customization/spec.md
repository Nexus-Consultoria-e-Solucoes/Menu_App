# restaurant-customization Specification

## Purpose

Permitir que cada estabelecimento adapte a identidade visual e o modelo de apresentação do seu conteúdo público à sua marca.

## Requirements

### Requirement: Tema visual individual

O sistema SHALL permitir configurar logo, capa, uma combinação tipográfica predefinida selecionada pelo design e uma entre 20 combinações fixas de cores por restaurante, organizadas em cores dominante, secundária e de destaque conforme a proporção visual 60/30/10.

#### Scenario: Alteração de identidade visual
- **WHEN** o admin seleciona uma combinação de cores ou altera a fonte do estabelecimento
- **THEN** as páginas públicas do estabelecimento utilizam essas configurações visuais.

#### Scenario: Escolha de paleta
- **WHEN** o admin abre a configuração visual do restaurante
- **THEN** o sistema disponibiliza as 20 combinações fixas de cores para escolha e prévia.

### Requirement: Fontes Lexend e Poppins

O sistema SHALL oferecer como combinação tipográfica padrão Poppins para títulos e Lexend para textos e descrições, entregando os arquivos de fonte pelo próprio aplicativo. Guia de bairro, Vitrine contemporânea e Carta clássica permanecem disponíveis como combinações alternativas selecionáveis.

#### Scenario: Fonte disponível no celular
- **WHEN** um visitante abre um cardápio configurado com Lexend e Poppins em um dispositivo sem essas fontes instaladas
- **THEN** o aplicativo fornece as fontes para renderizar a tipografia configurada.

#### Scenario: Cardápio sem escolha tipográfica explícita
- **WHEN** o visitante abre um cardápio cuja marca não selecionou uma combinação tipográfica específica
- **THEN** o cardápio utiliza Poppins nos títulos e Lexend nos textos e descrições.

### Requirement: Modelo de apresentação do cardápio

O sistema SHALL utilizar o feed imersivo de produtos como modelo único de apresentação pública do cardápio, respeitando as cores, fontes e demais configurações de identidade visual da marca.

#### Scenario: Abertura de qualquer cardápio
- **WHEN** um visitante abre um cardápio publicado de qualquer restaurante
- **THEN** a apresentação pública utiliza o feed imersivo de produtos e a identidade visual configurada pela marca.

#### Scenario: Uma marca anteriormente configurada com outro layout
- **WHEN** um cardápio de uma marca com configuração visual anterior é consultado após a revisão
- **THEN** ele utiliza o feed imersivo e preserva as configurações de identidade visual da marca.
