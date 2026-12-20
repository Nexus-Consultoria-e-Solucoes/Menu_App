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
- [x] 4.2 Implementar convite e gestão dos administradores, atribuição de unidades e permissão adicional de conteúdo compartilhado.
- [x] 4.3 Implementar painel de habilitação individual de módulos comerciais por marca.
- [x] 4.4 Implementar gestão das taxonomias de tipos de cozinha e características alimentares.
- [x] 4.5 Implementar a configuração de limites de mídia e acompanhamento técnico do consumo.

## 5. Catálogo e portal administrativo do restaurante

- [x] 5.1 Criar migrações para cardápios, horários, relações por unidade, árvore de categorias e vínculos entre produtos, cardápios e categorias.
- [x] 5.2 Criar migrações para produtos, variações, escolha global de fornecer todos os preços ou nenhum, preços em centavos, sobrescritas numéricas por cardápio e pela combinação unidade/cardápio e características alimentares.
- [x] 5.3 Implementar o perfil de marca e unidade e a personalização de logo, capa, cores e fontes.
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

## 10. Verificação da implementação local da Release 1.0

- [x] 10.1 Conferir os cenários funcionais de todas as especificações do OpenSpec, incluindo permissões por unidade e evolução dos preços contextuais, após concluir a seção 11 de revisão do cardápio.
- [x] 10.2 Verificar o HTML das rotas públicas sem executar JavaScript, metadados, canonical, sitemap, redirecionamentos e omissão dos valores dos produtos sem preço.
- [x] 10.3 Validar responsividade, acessibilidade, navegação móvel, tempo de carregamento e Core Web Vitals.
- [x] 10.4 Verificar políticas RLS, Storage, rotas e ações administrativas utilizando contas de super admin, admins com escopos distintos, clientes e visitantes anônimos.
- [x] 10.5 Validar uploads concorrentes, limites de mídia, recuperação de falhas, consistência de publicação e consultas de catálogo e analytics.
- [x] 10.6 Transferir a configuração e implantação no GitHub, Supabase hospedado e Vercel para a change `deploy-menu-app-release`, conforme decisão do usuário.
- [x] 10.7 Transferir o ensaio de publicação e a validação em ambiente implantado para a mesma change de implantação.
- [x] 10.8 Validar a mudança OpenSpec e arquivá-la após concluir a implementação e os testes locais.

## 11. Revisão do cardápio para feed imersivo

- [x] 11.1 Consolidar as decisões confirmadas na seção 10 do projeto técnico e nas especificações. Validar a mudança OpenSpec antes da implementação correspondente.
- [x] 11.2 Pesquisar referências de UX com GPT-6 Luna e desenhar o protótipo mobile-first e desktop do feed com GPT-6.3 Astra.
- [x] 11.2.1 Aprovar a composição visual das mídias, categorias, legenda, ações sociais, drawer de detalhes e drawer de comentários, ambos inferiores no celular e esquerdos no desktop.
- [x] 11.3 Implementar as migrações de Destaques, preencher cardápios existentes com o primeiro produto publicado e adaptar a administração do cardápio à seleção e ordenação de destaques. Validar a publicação obrigatória, rascunhos, seleção inicial e fallback contextual.
- [x] 11.4 Ampliar a capacidade de vídeos até três por produto, atualizar os limites ajustáveis pelo super admin, exigir uma mídia de capa para publicação e ordenar a galeria pela capa, vídeos restantes e fotos restantes. Preencher as capas ausentes dos produtos existentes e testar concorrência, limites e falhas de upload.
- [x] 11.5 Implementar o feed público por categoria como modelo único, abertura em Destaques, rolagem vertical com um produto em foco e navegação horizontal por mídias. Integrar busca, filtros, legendas, autoplay sem som, drawer de detalhes, informações e preços contextuais, variações e estado de indisponibilidade. Adaptar configurações antigas de layout.
- [x] 11.6 Implementar persistência e interface de curtidas únicas e reversíveis, contadores públicos, nome público e comentários com autoria, texto e data, incluindo autenticação e políticas de acesso. Integrar o drawer próprio de comentários.
- [x] 11.7 Implementar remoção dos próprios comentários e consulta e moderação administrativa compartilhada dos comentários, aplicando o isolamento por marca. Testar acessos autorizados e tentativas de moderação fora do escopo.
- [x] 11.8 Adaptar e validar a coleta de acessos, visualizações de categoria e produto em foco e o tempo de permanência com a página visível. Agregar e exibir o tempo médio por produto nos relatórios, respeitando permissões e filtros.
- [x] 11.9 Verificar navegação por toque e teclado, adaptação responsiva, desempenho em conexão móvel, foco do produto, precedência e reprodução de mídias, interações sociais e estados vazios.
- [x] 11.10 Verificar SSR sem JavaScript, links, metadados, canonical, sitemap, publicação, disponibilidade e redirecionamentos existentes após a alteração do cardápio.
- [x] 11.11 Executar as verificações locais da aplicação, testes do Supabase e cenários OpenSpec referentes à revisão. Concluir esta etapa antes da verificação final da Release 1.0 e da implantação.
- [x] 11.12 Revisar o feed conforme a referência visual do usuário, com mídia estendendo-se até o topo, categorias translúcidas e controles sobrepostos. Validar em mobile e desktop e disponibilizar a revisão na rede privada.
- [x] 11.13 Disponibilizar Poppins nos títulos e Lexend nos textos como combinação tipográfica padrão, preservar as três opções anteriores e validar o carregamento das fontes no cardápio.
- [x] 11.14 Consolidar as migrações em esquema inicial e configurações obrigatórias, verificar a instalação limpa e preservar os dados locais existentes.
