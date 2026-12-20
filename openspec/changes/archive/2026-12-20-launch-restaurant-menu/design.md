## Context

O projeto é uma plataforma nova, destinada a marcas de restaurantes com uma ou mais unidades físicas. O cardápio digital gratuito é o primeiro módulo. A Release 2.0 acrescentará chamadas de garçons, que serão especificadas em uma mudança própria.

O desenho aprovado utiliza Next.js, TypeScript, Vercel e Supabase (PostgreSQL, Auth e Storage). As especificações desta mudança descrevem os comportamentos públicos e administrativos.

O nome público provisório da plataforma é Menu App.

## Goals / Non-Goals

### Objetivos

- Entregar um cardápio público gratuito, responsivo, personalizado e rastreável por bots, com navegação por unidades, cardápios, categorias e produtos.
- Suportar marcas com catálogo compartilhado, diferentes unidades físicas, preços contextualizados e administradores com permissões granulares.
- Permitir que o super admin gerencie estabelecimentos, administradores, limites de mídia, taxonomias e módulos habilitados.
- Garantir isolamento de dados, consistência dos preços opcionais, disponibilidade do conteúdo publicado e métricas por estabelecimento.
- Preparar a habilitação de módulos para as releases seguintes.

### Escopo de releases posteriores

- Chamadas de garçons e seus fluxos operacionais (Release 2.0).
- Novos módulos comerciais com requisitos definidos em mudanças próprias.

Os pagamentos referentes à contratação de módulos são recebidos externamente pelo proprietário da plataforma. O produto gerencia a habilitação de funcionalidades.

## Decisions

### 1. Aplicação web e organização

- Uma aplicação Next.js com App Router e TypeScript, dependências gerenciadas pelo npm e código organizado em `src/`, separa rotas públicas, portal de super admin e portal administrativo da marca por grupos de rotas. Tailwind CSS sustenta as interfaces. A lógica de negócio mantém módulos correspondentes às capacidades OpenSpec.
- As páginas públicas que apresentam informações úteis para SEO utilizam SSR. Os componentes de interação no navegador atendem a busca, filtros, galerias e controles administrativos, preservando o conteúdo público no HTML do servidor.
- A aplicação usa APIs do servidor e serviços de domínio para operações administrativas e públicas sensíveis. O Supabase fornece autenticação, persistência relacional e armazenamento. As migrações SQL versionadas representam o modelo de dados.
- O idioma inicial é pt-BR. Os textos da interface ficarão centralizados para permitir tradução futura. Valores monetários serão armazenados em centavos inteiros, com código de moeda BRL, e formatados de acordo com a localidade. Horários utilizam o fuso IANA da unidade física.

### 2. Modelo conceitual e isolamento

| Entidade | Relações e responsabilidade |
| --- | --- |
| Marcas (`restaurants`) | Slug único, perfil compartilhado, personalização e situação. |
| Histórico de slugs | Associação permanente dos endereços antigos à marca; evita reutilização que quebre redirecionamentos. |
| Unidades (`restaurant_units`) | Marca, slug local, endereço, coordenadas, cidade, horários e contatos. |
| Usuários e admins | Identidade única do Supabase Auth por e-mail, perfil público separado e vínculo único do admin com uma marca, permissão de conteúdo compartilhado e associação explícita às unidades autorizadas. |
| Módulos e vínculos | Catálogo de módulos e habilitações individuais por marca. |
| Cardápios | Marca, slug e horários de disponibilidade. |
| Cardápios por unidade | Associação habilitada ou desabilitada entre um cardápio da marca e uma unidade física, preservando preços e disponibilidade configurados em futuras reativações. |
| Categorias | Cardápio, identificador, categoria pai opcional e ordem. Admite até três níveis e a categoria obrigatória Destaques por cardápio, com seleção ordenada de produtos. |
| Produtos, variações e mídias | Catálogo compartilhado da marca, configuração de preços opcionais por produto, variações, características alimentares e estados de publicação. |
| Produtos por cardápio e categoria | Relações que permitem reutilizar o produto em vários cardápios e categorizá-lo diversas vezes. |
| Preços contextuais | Quando informados, preços base e sobrescritas numéricas por cardápio e unidade, inclusive por variação. |
| Disponibilidade de produtos | Estado de disponibilidade por combinação de unidade, cardápio e produto, com modo oculto ou sinalizado; publicação global definida no catálogo. |
| Taxonomias | Tipos de cozinha e características alimentares mantidos pelo super admin, associados a marcas e produtos. |
| Mídias | Arquivos originais, tipo, tamanho, ordem, capa obrigatória para produtos publicados e limites configuráveis. |
| Curtidas e comentários | Interações por produto da marca e identidade de cliente, nome público de autoria, contadores públicos e moderação de conteúdo compartilhado. |
| Métricas | Eventos públicos, duração em foco por produto e consultas agregadas por marca, unidade e período. |

Todas as relações entre recursos pertencentes a uma marca devem preservar a identidade da marca, inclusive ligações de menu, categoria, produto, unidade e variação. Restrições e chaves estrangeiras, incluindo compostas quando necessário, impedem vínculos inconsistentes. As chaves estrangeiras e os campos usados frequentemente por políticas de acesso e busca receberão índices apropriados. A árvore de categorias valida profundidade e ausência de ciclos em cada alteração de hierarquia.

A publicação global determina se o produto pode fazer parte de qualquer consulta pública e exige uma categoria, dados completos e pelo menos uma mídia válida marcada como capa. A publicação do cardápio exige pelo menos um produto publicado em Destaques. A disponibilidade é resolvida para a combinação unidade, cardápio e produto com estado disponível, indisponível oculto ou indisponível sinalizado. Cada alteração contextual afeta apenas a combinação configurada e pode ser realizada por um admin autorizado na unidade. O estado oculto remove o produto da navegação, da busca e do sitemap desse contexto. A URL direta continua acessível, indica a indisponibilidade e recebe a diretiva `noindex`, removida quando a disponibilidade é restaurada.

### 3. Autenticação e autorização

O Supabase Auth usa sessões em cookies compatíveis com SSR. Clientes têm cadastro, login e recuperação de senha por e-mail. Administradores são convidados pelo super admin para definir a própria senha e recebem vínculo com a marca, as unidades autorizadas e, quando aplicável, a permissão de conteúdo compartilhado.

Uma mesma identidade pode possuir um perfil de cliente e um vínculo de administração independentes. O login dos clientes e o login administrativo possuem telas distintas e utilizam as mesmas credenciais da conta. Ao autenticar-se pela entrada pública pela primeira vez, uma conta administrativa recebe automaticamente o perfil de cliente, sem modificar seus privilégios de administração. Se um e-mail de cliente já cadastrado receber um vínculo administrativo, sua identidade existente é reutilizada. Curtir produtos e publicar ou remover comentários próprios exige uma conta de cliente autenticada. A consulta do cardápio, dos comentários e dos contadores sociais é pública. O perfil de cliente precisa conter um nome público para comentar.

As senhas devem ter pelo menos oito caracteres, conforme configuração de autenticação do Supabase.

A primeira conta de super admin será criada pelo Supabase e sua permissão será atribuída por configuração inicial por um operador autorizado.

As permissões são verificadas no servidor e no PostgreSQL. As tabelas expostas pelo Supabase têm RLS habilitada, com políticas de acesso coerentes com o escopo da marca, das unidades e as permissões adicionais. O status da marca e os módulos habilitados são verificados em operações relacionadas. Metadados editáveis pelo próprio usuário ficam fora das decisões de autorização.

Funções privilegiadas de convite e administração, chaves secretas e acesso a dados privados permanecem no servidor. Os dados administrativos de uma unidade só podem ser acessados por super admin ou administradores explicitamente autorizados; a alteração de recursos compartilhados exige a permissão correspondente.

Referências: [Supabase Auth com SSR](https://supabase.com/docs/guides/auth/server-side) e [Row Level Security](https://supabase.com/docs/guides/database/postgres/row-level-security).

### 4. Rotas públicas e SEO

Exemplo da estrutura de rotas a implementar:

```text
/                                                        diretório público
/{marca}                                                 perfil da marca e seleção de unidade
/{marca}/unidades/{unidade}                              perfil e cardápios da unidade
/{marca}/unidades/{unidade}/cardapios/{cardapio}          cardápio
.../categorias/{categoria}                               categoria
.../produtos/{produto}                                   detalhe do produto contextualizado
/admin                                                   portal da marca
/super-admin                                             portal central
```

Slugs reservados evitam colisões com as rotas da plataforma. Os slugs permanecem estáveis ao editar o nome; alterações explícitas de marcas, unidades, cardápios, categorias e produtos preservam redirecionamentos permanentes para os caminhos correspondentes, usando histórico da entidade.

Todos os documentos públicos úteis para SEO são renderizados no servidor a cada requisição, deixando nomes, descrições, categorias, unidades, links e preços informados acessíveis no HTML entregue mesmo quando o cliente não executa JavaScript. Inicialmente, os dados públicos não utilizarão cache.

As páginas geram título, descrição, canonical, Open Graph e dados estruturados automaticamente a partir do conteúdo real, incluindo apenas valores monetários fornecidos pelo restaurante. As unidades descrevem a entidade `Restaurant`, endereço e informações locais de Schema.org. Cada cardápio terá URLs contextuais de categorias e produtos; múltiplos caminhos de categoria para o mesmo produto no mesmo cardápio convergem para uma canonical. O sitemap reúne páginas públicas publicadas, e as áreas de login e administração recebem diretivas adequadas para permanecer fora da indexação. Cardápios associados a uma unidade e fora do horário continuam acessíveis diretamente por suas URLs canônicas.

A primeira página oferece busca e filtros por nome, cidade e tipo de cozinha. Os resultados representam unidades físicas e direcionam ao correspondente contexto público. A renderização SSR será validada pelo corpo da resposta HTTP e por um navegador com JavaScript desabilitado. Também serão avaliados dados estruturados e Core Web Vitals.

Referências: [Next.js — renderização e produção](https://nextjs.org/docs/app/guides/production-checklist), [Google — SEO para JavaScript](https://developers.google.com/search/docs/crawling-indexing/javascript/javascript-seo-basics) e [Google — dados estruturados de negócios locais](https://developers.google.com/search/docs/appearance/structured-data/local-business).

### 5. Preços opcionais

Cada produto tem uma escolha global da marca, representada pelo campo `has_prices`. Quando a escolha for informar preços, o valor base do produto e de todas as suas variações é obrigatório para publicação. O sistema então resolve os valores pela sequência preço base, preço específico do cardápio e preço específico da combinação de unidade e cardápio. O valor explícito mais específico prevalece. Sobrescritas são numéricas e somente existem para produtos cuja marca optou por fornecer preços.

Quando a marca opta por omitir preços, o produto fica sem registros monetários, suas variações permanecem disponíveis e a listagem, o detalhe e os dados estruturados omitem inteiramente os valores. Os preços informados são públicos a todos os visitantes, inclusive sem autenticação.

### 6. Mídias e armazenamento

O super admin controla limites de quantidade e tamanho. Os limites iniciais são oito fotos de até 5 MB cada e três vídeos de até 50 MB cada por produto. A quantidade de vídeos pode ser configurada entre zero e três. O upload é enviado diretamente ao Supabase Storage, com suporte a retomada para vídeos e arquivos maiores. Os formatos aceitos são JPEG, PNG e WebP para fotos e MP4 e WebM para vídeos. As políticas de Storage validam a associação do arquivo à marca e ao escopo administrativo do usuário. Os arquivos originais são armazenados em buckets privados e disponibilizados publicamente conforme a publicação do produto.

O site carrega as mídias originais sob demanda. No feed, o vídeo em foco começa automaticamente sem som, com controle de áudio, e é pausado ao sair de foco. A contabilização dos limites de mídia por produto será transacional, evitando estouros por envios simultâneos. A galeria apresenta a capa selecionada primeiro, os vídeos restantes em seguida e por último as fotos restantes, respeitando a ordem já registrada dentro de cada grupo.

Referências: [Supabase — upload retomável](https://supabase.com/docs/guides/storage/uploads/resumable-uploads), [limites de Storage](https://supabase.com/docs/guides/storage/uploads/file-limits) e [limites das Vercel Functions](https://vercel.com/docs/functions/limitations).

### 7. Analytics

Uma implementação própria de eventos da aplicação alimentará as métricas de negócio, com identificação de marca, unidade, cardápio, categoria ou produto quando aplicável. Eventos registram acessos e visualizações, origem de tráfego em nível adequado e classe de dispositivo. Serão adotadas deduplicação, validação de entradas e agregações por período. O painel da marca respeita as unidades autorizadas do administrador; o super admin pode consultar a visão consolidada.

Eventos brutos serão mantidos por 30 dias e removidos após consolidação, preservando os indicadores agregados.

Cada visualização de página pública do restaurante representa um acesso. No feed, a seleção de categorias e a entrada de produtos em foco geram visualizações específicas desde o carregamento inicial, sem multiplicar o total de acessos por movimento interno do feed. O tempo médio por produto é apurado pelo tempo de permanência em foco com a página visível. A troca de mídia do mesmo produto integra a mesma visualização. O agrupamento diário e os filtros por data dos painéis utilizam UTC.

Acessos à página geral da marca, sem unidade selecionada, ficam disponíveis ao super admin e aos admins da marca com permissão de conteúdo compartilhado.

As métricas utilizam identificadores pseudônimos de sessão quando necessários e evitam vincular a navegação à conta de cliente por padrão. Os crawlers SEO são diferenciados, quando identificáveis, das visualizações de visitantes usadas nas métricas de negócio.

### 8. Direção de UX e interfaces

A pesquisa inicial do GPT-6 Luna está documentada em [research/ux-benchmark.md](research/ux-benchmark.md). A criação das interfaces gráficas será realizada com GPT-6.3 Astra na etapa de desenvolvimento visual.

A direção escolhida para o diretório é Guia de bairro, com base marfim, verde e terracota. A proporção visual 60/30/10 orienta o uso das cores dominante, secundária e de destaque no diretório e nos cardápios. As 20 combinações fixas de cores e as referências especializadas de UX estão em [research/color-palettes.md](research/color-palettes.md). O feed imersivo de produtos é o modelo único do cardápio. Os portais administrativos usam base clara em cinza e grafite, verde para ações, navegação lateral e tabelas filtráveis.

- Diretório público e página de marca com descoberta clara de unidades.
- Cardápio mobile-first em feed, com Destaques, navegação superior em até três níveis de categorias, busca, filtros, troca de cardápio e rolagem por produtos.
- Produto em foco com galeria horizontal, vídeo automático sem som, descrição em formato de legenda, ações sociais, variações e valores monetários quando informados.
- Portal administrativo com seleção de unidade, catálogo compartilhado, hierarquia de categorias, preços por cardápio, configuração visual e métricas.
- Portal do super admin com marcas, unidades, convites, escopos, funcionalidades, taxonomias, limites de mídia e métricas consolidadas.

### 9. Hospedagem e operação

O desenvolvimento e os testes serão realizados com Supabase local e Docker. O Git será iniciado localmente na branch `master`; o repositório privado `menu-app`, na conta pessoal do usuário no GitHub, será criado depois do desenvolvimento inicial. O projeto Supabase hospedado `menu-app`, na região São Paulo (`sa-east-1`), será criado quando chegar a etapa de integração, no plano Free se houver cota disponível sem custo adicional. As migrações versionadas em `supabase/migrations` serão implantadas pela integração nativa do GitHub com o Supabase, configurada para a branch escolhida pelo usuário. O projeto Vercel será criado na etapa de publicação.

Dados fictícios identificados e contas de administração de demonstração com credenciais locais geradas serão utilizados exclusivamente no Supabase local de desenvolvimento, fora da implantação em produção.

Para a validação em celulares na rede Wi-Fi privada, a aplicação pode ser iniciada em um endereço IPv4 privado do computador. Quando a URL assinada de uma mídia aponta para o endereço de loopback do Supabase local, a aplicação encaminha o arquivo e as requisições de intervalo de bytes pelo próprio servidor web para viabilizar a visualização de imagens e vídeos no dispositivo móvel.

O plano de operação considera o uso comercial: as [diretrizes oficiais da Vercel](https://vercel.com/docs/limits/fair-use-guidelines) reservam o plano Hobby para uso pessoal não comercial. A contratação e os limites comerciais precisam integrar o orçamento da operação gratuita do cardápio.

Custos de dados, autenticação, armazenamento e transferência de mídia serão acompanhados desde a primeira release. Os limites de mídia e a agregação de analytics ajudam a controlar o custo por marca. O cronograma inclui validação de consultas e índices, monitoramento de falhas e um ensaio de implantação antes do lançamento público.

### 10. Revisão da experiência do cardápio para feed imersivo

A referência visual enviada pelo usuário em 20/12/2026 mostra um cardápio com mídia em destaque, categorias horizontais no topo, informações do prato sobre a área visual e controles de interação. A experiência adapta a navegação de publicações e Reels ao cardápio da marca. A pesquisa complementar do GPT-6 Luna está em [research/feed-ux-benchmark.md](research/feed-ux-benchmark.md). O [protótipo interativo](research/feed-prototype.html) do GPT-6.3 Astra demonstra a proposta visual com dados fictícios e simulação de vídeo, para aprovação do usuário antes da implementação.

#### Fluxo público confirmado

- A abertura normal do cardápio seleciona Destaques. Quando todos os destaques estiverem ocultos em uma unidade, abre a primeira categoria com produtos visíveis. A navegação superior permite trocar de categoria, incluindo as categorias e subcategorias do cardápio.
- Cada produto ocupa a área principal de foco. O visitante rola verticalmente para navegar entre os produtos da categoria atual. A busca e os filtros iniciados em Destaques consultam todo o cardápio.
- As ações para a esquerda e para a direita percorrem as fotos e vídeos do produto em foco. O produto e a categoria permanecem selecionados durante essa navegação.
- O feed apresenta o nome e a descrição do produto em formato de legenda, incluindo o acesso aos detalhes e às ações de curtir e comentar com seus totais. Os detalhes completos (descrição, características, variações e preços quando informados) abrem em um drawer inferior no celular e lateral esquerdo no desktop. Os comentários abrem em um drawer próprio, com a mesma adaptação responsiva.
- A mídia marcada pelo admin na galeria é a primeira, seguida dos vídeos restantes e depois das fotos restantes. Um vídeo em foco reproduz automaticamente sem som e oferece controle de áudio.
- O produto continua com sua URL pública contextualizada, e o cardápio e as categorias continuam renderizados no servidor, com informações e links necessários ao rastreamento.

#### Organização e pontos de integração

| Área | Alteração planejada |
| --- | --- |
| Navegação e apresentação | Adaptar `src/components/public/menu.tsx` e os estilos do cardápio, mantendo dados e URLs SSR. Implementar o foco vertical, controles horizontais e os drawers em componentes interativos. Retirar a seleção de modelos de layout anteriores e utilizar o feed para todas as marcas. |
| Destaques | Integrar a categoria inicial aos dados de `getMenuCatalog` e à administração do cardápio, reaproveitando os vínculos de categorias e produtos e adicionando ordenação por destaque. Validar marca, cardápio, publicação e disponibilidade contextual. |
| Galeria de produto | Reaproveitar `product_media`, seus campos `is_cover` e `sort_order` e a ação `set_product_cover`. Ampliar limites de vídeo, reforçar a invariável de uma capa por produto publicado e tratar a remoção da capa de forma consistente com a publicação. |
| Interações sociais | Adicionar persistência de curtidas e comentários por produto da marca e conta de cliente, com unicidade da curtida, nome público de autoria, totais derivados dos registros atuais e políticas RLS coerentes com o escopo de autor e moderação de conteúdo compartilhado. |
| Analytics | Adaptar eventos e relatórios para registrar seleção de categoria, entrada de produto em foco e tempo em foco com página visível. Manter identificadores de evento e agregados que permitam deduplicação e apuração da média por período. |
| SEO e desempenho | Preservar páginas de categoria e produto, URLs canônicas, links SSR, dados de preço e disponibilidade e carregamento sob demanda das mídias originais. |

#### Direção visual a detalhar

O protótipo do cardápio deve considerar as categorias no topo, a mídia do produto como elemento dominante, os controles laterais da galeria e ações sociais próximas da legenda. Deve acomodar nome, descrição, preço opcional, variações, indisponibilidade e identidade visual da marca em telas móveis e desktop, com controles acessíveis por toque e teclado. A apresentação dos comentários e dos detalhes usa drawers distintos com rolagem de conteúdo e fechamento acessível. A composição visual será aprovada antes de ser implementada na aplicação.

Na revisão visual solicitada pelo usuário em 20/12/2026, a mídia passa a preencher a área inteira do feed, inclusive atrás da marca e da navegação superior. As categorias ficam sobrepostas em controles arredondados translúcidos, com contraste suficiente sobre a mídia e seleção identificável. Os controles de reprodução e som são apresentados diretamente sobre o vídeo, e a legenda permanece sobreposta à área inferior.

O usuário definiu Poppins para os títulos e Lexend para textos e descrições como nova combinação tipográfica padrão. As três combinações anteriores continuam selecionáveis no painel administrativo. Os arquivos WOFF2 das duas fontes são servidos pelo aplicativo, via Fontsource, para que a aparência seja consistente em celulares independentemente das fontes instaladas no dispositivo.

##### Prévias do protótipo para avaliação

- [Feed mobile](research/mobile-feed.png).
- [Drawer de detalhes mobile](research/mobile-drawer.png).
- [Drawer de comentários mobile](research/mobile-comments.png).
- [Drawer de detalhes desktop](research/desktop-drawer.png).

#### Regras confirmadas em 20/12/2026

- O feed substitui os três modelos de layout anteriores. O admin seleciona e ordena Destaques por cardápio. É necessário ter ao menos um produto publicado em Destaques para publicar ou manter um cardápio publicado. Rascunhos podem permanecer vazios.
- Curtidas e comentários exigem login para interagir e são vinculados ao produto da marca, compartilhados entre unidades e cardápios. Uma curtida por conta pode ser desfeita. Ambos os contadores são públicos. Os comentários apresentam nome público, texto e data. Autor, super admin e admins da marca com permissão de conteúdo compartilhado podem remover comentários no escopo aplicável.
- A marcação da capa é obrigatória. A galeria começa pela capa, segue com os outros vídeos e termina com as outras fotos. O limite inicial é de três vídeos de 50 MB cada, com quantidade máxima configurável entre zero e três. O limite inicial das fotos permanece em oito fotos de 5 MB cada.
- O feed registra um acesso ao abrir o cardápio e visualizações de categoria e produto em foco ao navegar. A média de permanência no produto considera o tempo em foco com a página visível, abrangendo vídeos e fotos.
- Detalhes e comentários são apresentados em drawers distintos, inferiores em dispositivos móveis e laterais esquerdos no desktop. O feed mantém a legenda do produto visível.

As regras constam das especificações correspondentes. O usuário aprovou o protótipo visual em 20/12/2026. A aplicação utiliza a categoria Destaques identificada pelo campo `is_highlight`, com os vínculos ordenados em `menu_category_products`. Caso um cardápio legado já utilize o slug `destaques`, a migração atribui um slug livre à categoria criada e preserva o endereço histórico da categoria existente. O feed mantém as URLs diretas dos produtos, inclusive para contabilizar o acesso e o tempo em foco do produto ao abrir seu link público.

## Risks / Trade-offs

- O catálogo compartilhado permite reutilização de conteúdo, mas amplia o impacto de alterações. A permissão adicional de conteúdo compartilhado e o escopo por unidade preservam a gestão granular.
- A indexabilidade exige conteúdo público consistente e a renderização de muitas URLs. A primeira release usará SSR sem cache de dados públicos; o monitoramento de desempenho e custos orientará decisões futuras de otimização.
- A transferência de vídeo pode representar uma parcela importante do custo do módulo gratuito. Limites gerenciados e monitoramento de uso determinam a capacidade operacional.

## Migration Plan

O esquema da Release 1.0 já está implementado parcialmente no Supabase local. A revisão do feed utiliza novas migrações versionadas para preservar os dados existentes. Cardápios publicados sem Destaques recebem automaticamente o primeiro produto publicado na ordem atual do cardápio. Produtos existentes sem capa recebem automaticamente a primeira mídia na ordem vídeos, depois fotos. Marcas com modelos antigos passam a utilizar o feed com suas cores e fontes configuradas. Os testes locais verificam essas conversões e as novas regras de publicação, limites, interação e métricas antes da implantação. A verificação prévia identifica cardápios publicados que não tenham produto publicado elegível para essa conversão, cuja regularização depende de decisão do usuário. A produção será habilitada após a validação funcional, de isolamento, indexabilidade e consistência dos preços opcionais.

Antes da primeira implantação no Supabase hospedado, o usuário autorizou consolidar as migrações locais em dois arquivos: um para o esquema definitivo e outro para as configurações obrigatórias de inicialização. O processo preserva o banco local existente, e a instalação limpa deve ser comprovada em uma instância local isolada antes do commit. As configurações iniciais de funcionalidades, limites de mídia, buckets privados e retenção de analytics são mantidas nas migrações versionadas.

## Verificação local em 20/12/2026

- A instalação limpa das duas migrações consolidadas foi validada em uma instância Supabase local isolada. A comparação do esquema de aplicação, do gatilho de autenticação e das políticas de Storage não apresentou diferenças em relação ao banco anterior. As configurações iniciais e o agendamento horário de retenção foram conferidos. O histórico do banco existente foi alinhado sem reinicializar seus dados.
- Os 80 testes SQL passaram em ambas as instâncias. Os 11 testes unitários da aplicação, o lint, a verificação de tipos e o build passaram.
- Os cenários de integração na instalação limpa incluíram convite por e-mail, definição de senha, atribuição e restrição de unidades, permissão de conteúdo compartilhado, personalização da marca, upload de logo e capa, coordenadas, preços contextuais, indisponibilidade e indexação pública. A correção das rotas de confirmação e callback usa redirecionamentos relativos para preservar a origem da sessão autenticada.
- A validação do feed contemplou navegação por toque e teclado, responsividade, drawer, carregamento e reprodução de mídia e estados de interação. Em uma execução no navegador com viewport de 390 por 844 pixels, latência de 120 ms e download de 800 kB/s, os indicadores observados foram LCP de 324 ms, CLS de 0 e duração da interação com o drawer de 16 ms. A verificação em condições reais de implantação pertence à change de implantação.
