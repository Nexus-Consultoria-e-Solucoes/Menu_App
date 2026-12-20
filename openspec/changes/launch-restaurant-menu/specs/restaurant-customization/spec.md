## Purpose

Permitir que cada estabelecimento adapte a identidade visual e o modelo de apresentação do seu conteúdo público à sua marca.

## ADDED Requirements

### Requirement: Tema visual individual

O sistema SHALL permitir configurar logo, capa, uma combinação tipográfica predefinida selecionada pelo design e uma entre 20 combinações fixas de cores por restaurante, organizadas em cores dominante, secundária e de destaque conforme a proporção visual 60/30/10.

#### Scenario: Alteração de identidade visual
- **WHEN** o admin seleciona uma combinação de cores ou altera a fonte do estabelecimento
- **THEN** as páginas públicas do estabelecimento utilizam essas configurações visuais.

#### Scenario: Escolha de paleta
- **WHEN** o admin abre a configuração visual do restaurante
- **THEN** o sistema disponibiliza as 20 combinações fixas de cores para escolha e prévia.

### Requirement: Modelos de layout

O sistema SHALL oferecer três modelos de layout selecionáveis por restaurante: Lista ilustrada, Galeria e Carta textual.

#### Scenario: Seleção de outro layout
- **WHEN** o admin seleciona um dos modelos de layout disponíveis
- **THEN** a apresentação pública do restaurante utiliza o novo modelo.
