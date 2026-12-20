# public-seo Specification

## Purpose

Garantir que o conteúdo público seja legível no HTML entregue pelo servidor e possa ser rastreado, identificado e compartilhado por mecanismos de busca e outros crawlers.

## Requirements

### Requirement: Renderização SEO no servidor

O sistema SHALL renderizar no servidor a página inicial e todas as páginas públicas com informações relevantes para SEO, incluindo marcas de restaurantes, unidades, cardápios, categorias e produtos.

#### Scenario: Rastreamento sem JavaScript
- **WHEN** um crawler solicita uma página pública de conteúdo publicado sem executar JavaScript
- **THEN** o HTML entregue pelo servidor contém as informações públicas relevantes da página, incluindo os links e textos necessários à sua descoberta.

### Requirement: Metadados públicos

O sistema SHALL gerar automaticamente títulos, descrições, URLs canônicas, dados estruturados aplicáveis e metadados de compartilhamento para páginas públicas indexáveis, utilizando as informações do conteúdo publicado.

#### Scenario: Rastreamento de um restaurante
- **WHEN** um crawler solicita a página pública de um restaurante
- **THEN** a resposta contém metadados específicos desse restaurante, consistentes com o seu conteúdo publicado.

#### Scenario: Produto vinculado a múltiplas categorias
- **WHEN** um produto possui mais de um caminho de navegação público dentro de um mesmo cardápio
- **THEN** seus metadados indicam uma URL canônica consistente para esse contexto.

#### Scenario: Produto sem valores monetários
- **WHEN** um crawler solicita um produto cuja marca escolheu omitir preços
- **THEN** o HTML e os dados estruturados apresentam as informações publicadas sem campos ou valores de preço.

### Requirement: Descoberta de conteúdo indexável

O sistema SHALL disponibilizar sitemap dinâmico e diretivas de rastreamento para conteúdo público publicado.

#### Scenario: Conteúdo público novo
- **WHEN** um restaurante ou conteúdo indexável é publicado
- **THEN** suas URLs públicas tornam-se descobríveis por meio do sitemap e dos links da plataforma.

#### Scenario: Conteúdo administrativo ou rascunho
- **WHEN** o sitemap público é gerado
- **THEN** as páginas administrativas e os produtos em rascunho permanecem fora do conteúdo indexável.

#### Scenario: Produto temporariamente oculto em uma unidade e cardápio
- **WHEN** o sitemap é atualizado após ocultação temporária de um produto
- **THEN** a URL desse contexto fica fora do sitemap e contém uma diretiva de não indexação, preservando o acesso público direto e as demais URLs indexáveis do produto.

#### Scenario: Restauração de produto anteriormente oculto
- **WHEN** a disponibilidade de um produto publicado é restaurada em uma combinação de unidade e cardápio
- **THEN** a URL desse contexto volta ao sitemap e deixa de apresentar a diretiva de não indexação.

### Requirement: Slugs estáveis e redirecionamentos

O sistema SHALL manter os slugs de marcas, unidades, cardápios, categorias e produtos estáveis durante alterações de nome, permitindo alteração explícita por administrador autorizado e redirecionamento permanente das URLs antigas para as novas correspondentes.

#### Scenario: Alteração de nome
- **WHEN** um administrador altera o nome de uma entidade pública
- **THEN** o slug e seu endereço público permanecem estáveis.

#### Scenario: Alteração explícita de slug
- **WHEN** um administrador autorizado altera explicitamente o slug de uma entidade pública
- **THEN** seus endereços antigos redirecionam permanentemente para as novas URLs correspondentes.
