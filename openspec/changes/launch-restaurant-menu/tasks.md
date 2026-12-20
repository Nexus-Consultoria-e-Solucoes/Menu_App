## 1. Fundação da aplicação

- [x] 1.1 Criar o projeto Next.js com App Router, TypeScript, Tailwind CSS, npm, código em `src/`, lint e scripts de desenvolvimento, verificação e build.
- [x] 1.2 Inicializar a pasta Supabase e configurar a instância local para desenvolvimento e testes com Docker, incluindo as variáveis de ambiente para banco, autenticação e armazenamento.
- [x] 1.3 Definir os grupos de rotas públicas, administrativas e super admin, a organização por domínios e o tratamento comum de erros.
- [x] 1.4 Definir a camada de tradução para pt-BR, formatação de BRL e tratamento consistente de fuso horário por unidade.
- [x] 1.5 Inicializar o Git local na branch `master` e configurar o versionamento do código e das migrações.

## 2. Dados, identidade e permissões

- [x] 2.1 Criar migrações para marcas, histórico de slugs, unidades físicas, usuários, associações administrativas e permissões de conteúdo compartilhado.
- [x] 2.2 Criar os registros e a verificação de funcionalidades por marca, incluindo a disponibilidade do cardápio gratuito.
- [x] 2.3 Implementar autenticação SSR, cadastro opcional de clientes por e-mail e senha, recuperação de senha, login e saída.
- [x] 2.4 Implementar convite de administradores, vínculo com uma marca e acesso explícito a unidades e conteúdo compartilhado.
- [x] 2.5 Configurar RLS, permissões de Storage, restrições relacionais e índices; verificar isolamento de dados e revogação de acessos contra operações indevidas.

## 3. Design e experiência do usuário

- [x] 3.1 Utilizar a pesquisa de UX documentada como referência e definir os fluxos completos de visitantes, admins e super admin.
- [x] 3.2 Utilizar o GPT-6.3 Astra para desenvolver propostas visuais originais e protótipos mobile-first do diretório, marca, unidade, cardápio e detalhe do produto.
- [x] 3.3 Utilizar o GPT-6.3 Astra para desenvolver as propostas visuais dos portais administrativos, considerando navegação por escopo e cadastro de restaurantes, produtos e funcionalidades.
- [x] 3.4 Definir componentes acessíveis, tipografia, tokens de tema, modelos de layout, estados vazios, carregamento, erros, indisponibilidade e apresentação de preços opcionais.
- [x] 3.5 Conferir a experiência em telas móveis e desktop, incluindo navegação por teclado, contraste e controles de toque.

## 4. Portal do super admin

- [x] 4.1 Implementar cadastro, edição, ativação e suspensão de marcas e unidades, com administração de slugs e redirecionamentos.
- [ ] 4.2 Implementar convite e gestão dos administradores, atribuição de unidades e permissão adicional de conteúdo compartilhado.
- [x] 4.3 Implementar painel de habilitação individual de módulos comerciais por marca.
- [x] 4.4 Implementar gestão das taxonomias de tipos de cozinha e características alimentares.
- [x] 4.5 Implementar a configuração de limites de mídia e acompanhamento técnico do consumo.

## 5. Catálogo e portal administrativo do restaurante

- [x] 5.1 Criar migrações para cardápios, horários, relações por unidade, árvore de categorias e vínculos entre produtos, cardápios e categorias.
- [x] 5.2 Criar migrações para produtos, variações, escolha global de fornecer todos os preços ou nenhum, preços em centavos, sobrescritas numéricas por cardápio e pela combinação unidade/cardápio e características alimentares.
- [ ] 5.3 Implementar o perfil de marca e unidade, personalização de logo, capa, cores, fontes e layouts.
- [x] 5.4 Implementar gerenciamento de cardápios, rascunhos e publicação, seleção por unidade, programação de horários e disponibilidade permanente quando não houver programação.
- [x] 5.5 Implementar gestão da árvore de categorias de até três níveis, ordenação, movimentação e vinculação de produtos a várias categorias.
- [x] 5.6 Implementar cadastro e edição dos produtos compartilhados, variações, preços base opcionais, sobrescritas exclusivamente numéricas em produtos com preços e publicação imediata ou em rascunho.
- [x] 5.7 Implementar disponibilidade temporária por combinação de unidade, cardápio e produto, com opções de ocultar ou sinalizar indisponibilidade e publicação global independente.
- [x] 5.8 Verificar a distinção entre alterações permitidas de conteúdo compartilhado e configurações restritas à unidade do administrador.

## 6. Mídias

- [x] 6.1 Criar o modelo de arquivos originais e limites de armazenamento.
- [x] 6.2 Implementar upload direto autenticado, com verificação do tipo, tamanho, quantidade, escopo da marca e suporte a upload retomável de vídeo.
- [x] 6.3 Implementar a galeria administrativa, seleção da mídia de capa e entrega pública dos arquivos originais conforme a publicação do produto.
- [x] 6.4 Validar formatos, tamanhos dos arquivos, carregamento sob demanda e funcionamento em conexões móveis.

## 8. Diretório e cardápio público SSR

- [x] 8.1 Implementar a página inicial SSR com diretório de unidades, busca por nome e filtros por cidade e tipo de cozinha.
- [x] 8.2 Implementar páginas SSR de marcas, seleção de unidade, perfis, horários, contatos e cardápios visíveis.
- [x] 8.3 Implementar páginas SSR de cardápios, categorias e produtos, incluindo acesso direto a cardápios associados fora do horário.
- [x] 8.4 Implementar navegação por categorias, busca de produtos por nome e descrição e filtros alimentares.
- [x] 8.5 Implementar renderização de mídias, variações, estados de indisponibilidade e preços informados, omitindo o campo de preço para produtos sem valores, com personalização visual por marca.
- [x] 8.6 Gerar metadados automáticos, dados estruturados para informações locais e cardápio, URLs canônicas, Open Graph, sitemap e diretivas de rastreamento, aplicando e removendo a exclusão de indexação de produtos temporariamente ocultos conforme seu estado contextual.
- [x] 8.7 Garantir SSR a cada requisição sem cache de dados públicos inicialmente.

## 9. Analytics

- [x] 9.1 Modelar eventos e dimensões de marca, unidade, cardápio, categoria, produto, origem, dispositivo e período.
- [x] 9.2 Implementar coleta validada, deduplicação, distinção de crawlers quando identificáveis e agregação dos eventos.
- [x] 9.3 Implementar painel de métricas dos restaurantes e consultas por período dentro do escopo autorizado.
- [x] 9.4 Implementar visão consolidada para super admin e verificações de isolamento de métricas.

## 10. Verificação da Release 1.0 e implantação

- [ ] 10.1 Conferir os cenários funcionais de todas as especificações do OpenSpec, incluindo permissões por unidade e evolução dos preços contextuais.
- [x] 10.2 Verificar o HTML das rotas públicas sem executar JavaScript, metadados, canonical, sitemap, redirecionamentos e omissão dos valores dos produtos sem preço.
- [ ] 10.3 Validar responsividade, acessibilidade, navegação móvel, tempo de carregamento e Core Web Vitals.
- [x] 10.4 Verificar políticas RLS, Storage, rotas e ações administrativas utilizando contas de super admin, admins com escopos distintos, clientes e visitantes anônimos.
- [x] 10.5 Validar uploads concorrentes, limites de mídia, recuperação de falhas, consistência de publicação e consultas de catálogo e analytics.
- [ ] 10.6 Criar o repositório privado `menu-app`, conectar o projeto Supabase hospedado ao GitHub para implantar migrações da branch `master` e criar o projeto Vercel na publicação. Configurar domínio, e-mail de autenticação, observabilidade e acompanhamento de custos conforme as decisões do usuário.
- [ ] 10.7 Realizar ensaio de publicação e validação do aplicativo em ambiente implantado antes da disponibilidade pública.
- [ ] 10.8 Validar a mudança OpenSpec final e arquivá-la após implementação e verificação dos requisitos.
