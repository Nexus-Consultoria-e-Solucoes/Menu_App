## Why

Oferecer a restaurantes um cardápio digital gratuito, personalizado e acessível por uma URL pública, estruturando a plataforma para receber módulos comerciais adicionais em futuras releases. O conteúdo público deve ser legível por mecanismos de busca e outros crawlers desde a primeira versão.

## What Changes

- Disponibilizar um portal de super admin para cadastrar marcas de restaurantes, suas unidades e controlar as funcionalidades habilitadas por marca. Os pagamentos serão administrados externamente pelo proprietário da plataforma.
- Disponibilizar um portal administrativo para cada marca. Cada marca pode ter vários admins e cada admin é vinculado a uma única marca, com acesso individualmente concedido às suas unidades. A edição de conteúdo compartilhado exige permissão adicional concedida pelo super admin.
- Permitir que o público navegue no cardápio, consulte preços e comentários sem login. Oferecer uma conta de cliente opcional para a consulta e obrigatória para curtir e publicar comentários.
- Permitir vários cardápios compartilhados pela marca, com rascunho e publicação próprios, associação às unidades, preços por cardápio e unidade e horários independentes. Cardápios sem programação ficam disponíveis em todos os horários. Cardápios fora do horário ficam ocultos da navegação, mas suas URLs permanecem acessíveis. Cada árvore de categorias terá até três níveis e um produto poderá pertencer a várias categorias. A navegação oferecerá busca por nome e descrição e filtros por características alimentares padronizadas.
- Permitir produtos com nome, descrição, preço opcional, várias fotos, vários vídeos e escolha de mídia de capa, além de variações com preços individuais. Para cada produto, a marca escolhe informar todos os preços ou omiti-los integralmente, incluindo suas variações. Os contextos de cardápio e unidade podem alterar os valores dos produtos com preços informados. Todos os visitantes podem consultar os preços informados. A ausência de preço é apresentada pela omissão do valor.
- Apresentar o cardápio em um único modelo de feed visual imersivo inspirado em publicações e Reels, com um produto em foco, navegação de categorias no topo, Destaques selecionada por padrão, rolagem vertical de produtos e navegação horizontal pelas fotos e vídeos de cada produto. Os destaques são selecionados e ordenados pelo admin por cardápio e são obrigatórios para a publicação. Detalhes e comentários abrem em drawers distintos, inferiores no celular e laterais esquerdos no desktop.
- Permitir curtidas e comentários vinculados ao produto compartilhado da marca, com contadores públicos. Clientes autenticados podem desfazer suas curtidas e remover seus próprios comentários. O super admin e admins da marca com permissão de conteúdo compartilhado podem moderar os comentários.
- A publicação ou rascunho será global na marca. A indisponibilidade temporária será controlada por unidade e cardápio, permitindo ocultar o produto da navegação e busca ou exibi-lo como indisponível. O endereço direto de um produto temporariamente oculto continuará acessível, com indicação de indisponibilidade e exclusão temporária do sitemap e da indexação. As alterações em produtos publicados terão efeito imediato.
- Disponibilizar o cadastro de nome, descrição, logo, capa, endereço, horário, contatos e redes sociais da marca e seus estabelecimentos físicos. Os admins serão convidados pelo super admin para definir suas senhas. Clientes utilizarão autenticação opcional por e-mail e senha.
- Permitir a escolha de logo, capa, cores e fontes por restaurante, aplicados à identidade visual das páginas públicas e do feed.
- Disponibilizar páginas públicas com renderização no servidor (SSR), URLs indexáveis e metadados automáticos a partir do conteúdo de marcas, unidades, cardápios, categorias e produtos. Os slugs permanecem estáveis ao editar nomes, com alterações explícitas e redirecionamentos permanentes dos endereços antigos. A alteração do slug da marca é exclusiva do super admin.
- Disponibilizar na página inicial um diretório público pesquisável por nome, cidade e tipo de cozinha, com resultados individuais por unidade. Os tipos de cozinha serão mantidos pelo super admin e cada marca poderá selecionar várias opções.
- Permitir ao super admin configurar limites de quantidade e tamanho de mídia, com armazenamento e entrega dos arquivos originais nos formatos aceitos.
- Disponibilizar métricas de acessos, visualizações de pratos e categorias, tempo médio de permanência em foco por prato, origem do tráfego e dispositivos, com painel administrativo por escopo autorizado e visão consolidada para super admin, filtráveis por período.
- Oferecer interface em português do Brasil e preços em reais (BRL) na primeira release, preparando a arquitetura para outros idiomas e moedas.

## Capabilities

### New Capabilities

- `restaurant-management` — Cadastro e administração de estabelecimentos e seus perfis.
- `restaurant-units` — Gestão de unidades físicas da marca, seleção de cardápios e localização.
- `authentication-access-control` — Autenticação, vínculos dos admins, permissões e isolamento de dados por restaurante.
- `feature-management` — Habilitação individual dos módulos da plataforma.
- `restaurant-menus` — Cardápios distintos por estabelecimento, horários e compartilhamento de produtos.
- `menu-categories` — Organização hierárquica e associação dos produtos a categorias.
- `menu-products` — Cadastro, variações, preços, disponibilidade e conteúdo dos produtos.
- `menu-media` — Gestão das fotos e vídeos dos produtos.
- `menu-engagement` — Curtidas, comentários e moderação administrativa de produtos.
- `restaurant-customization` — Personalização visual dos estabelecimentos.
- `restaurant-discovery` — Diretório público pesquisável de restaurantes.
- `public-menu` — Consulta pública de restaurantes e cardápios sem autenticação obrigatória.
- `public-seo` — Renderização no servidor, indexabilidade e metadados das páginas públicas.
- `restaurant-analytics` — Métricas de utilização individuais por estabelecimento.

### Modified Capabilities

Nenhuma. Este é o primeiro conjunto de capacidades da plataforma.

## Impact

- Aplicação web Next.js com TypeScript hospedada na Vercel e Supabase para PostgreSQL, autenticação e armazenamento de mídias.
- Portal do super admin, portal administrativo do restaurante e páginas públicas.
- Persistência de dados, autenticação, armazenamento de mídia e coleta de analytics por restaurante.
- A Release 2.0 incluirá o módulo de chamadas de garçons. Seu comportamento será especificado em uma mudança própria.

## Estado do planejamento

As regras de negócio originais da Release 1.0 e a revisão do cardápio para feed imersivo foram implementadas e verificadas localmente. As decisões confirmadas da revisão estão registradas no projeto técnico e nas especificações. A proposta visual foi aprovada antes da implementação. A implantação e a verificação em ambiente hospedado serão realizadas na change `deploy-menu-app-release`, conforme autorização do usuário.
