## Context

A implementação da primeira release do cardápio foi desenvolvida localmente. As migrações versionadas foram consolidadas e verificadas antes do primeiro deploy. O usuário confirmou a separação da implantação em uma mudança própria em 20/12/2026.

## Goals / Non-Goals

### Objetivos

- Implantar a aplicação pela primeira vez com a configuração de serviços e custos confirmada pelo usuário.
- Aplicar o esquema do banco por meio da integração nativa entre GitHub e Supabase.
- Validar o ambiente implantado para o lançamento público.

## Decisions

- Em 21/12/2026, o usuário informou que desativou os projetos na Vercel e no Supabase hospedado. A implantação fica suspensa até nova aprovação explícita da versão local. As decisões anteriores de hospedagem servem de histórico e deverão ser reconfirmadas quando a implantação for retomada.
- Durante o desenvolvimento anterior à Release 1.0, as mudanças de esquema serão executadas diretamente no Supabase local e consolidadas no mesmo arquivo SQL versionado. O arquivo conterá o esquema final e as configurações obrigatórias de uma instalação nova. A implementação deve priorizar a simplicidade e manter as estruturas e regras necessárias ao negócio.
- Em 20/12/2026, o usuário confirmou a conexão do aplicativo ao projeto Supabase existente `Menu_App` (`umjxaaogagnylrilpldx`), com desenvolvimento e verificação locais primeiro. O usuário está confortável com código e terminal e autorizou ajustes locais no repositório. Qualquer alteração no projeto Supabase hospedado requer autorização específica antes da execução.
- O escopo desta conexão abrange os recursos já implementados de banco de dados, autenticação e armazenamento. Realtime e Edge Functions não fazem parte desta etapa.

- Repositório `Nexus-Consultoria-e-Solucoes/Menu_App`, criado pelo usuário e confirmado nesta etapa, usando `master`. URL remota `https://github.com/Nexus-Consultoria-e-Solucoes/Menu_App.git`. A visibilidade privada permanece prevista e deve ser verificada no GitHub.
- Projeto Supabase `menu-app` na região São Paulo (`sa-east-1`), considerando o plano Free se houver cota disponível sem custo adicional, conforme o planejamento original.
- O Supabase aplica migrações versionadas na branch principal através da integração com o GitHub. Os dados fictícios e credenciais demonstrativas ficam exclusivamente no desenvolvimento local.
- A aplicação Next.js será hospedada na Vercel. O domínio, o plano aplicável ao uso comercial, o e-mail de autenticação, a observabilidade e os custos serão definidos e autorizados antes das respectivas configurações.
- Credenciais permanecem nos mecanismos de configuração dos serviços. Os acessos externos serão solicitados quando necessários, conforme `AGENTS.md`.

## Migration Plan

Durante o desenvolvimento local, manter o arquivo inicial consolidado em sincronia com o banco e testar a inicialização de um banco vazio. Após a aprovação da versão local e a autorização de implantação, criar e conectar os serviços, aplicar o arquivo consolidado e verificar os cenários da aplicação. A disponibilidade pública depende da validação do ambiente implantado e das decisões de lançamento.
