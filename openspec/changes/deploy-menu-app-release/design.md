## Context

A implementação da primeira release do cardápio foi desenvolvida localmente. As migrações versionadas foram consolidadas e verificadas antes do primeiro deploy. O usuário confirmou a separação da implantação em uma mudança própria em 20/12/2026.

## Goals / Non-Goals

### Objetivos

- Implantar a aplicação pela primeira vez com a configuração de serviços e custos confirmada pelo usuário.
- Aplicar o esquema do banco por meio da integração nativa entre GitHub e Supabase.
- Validar o ambiente implantado para o lançamento público.

## Decisions

- Repositório privado `menu-app` na conta do usuário, usando `master`.
- Projeto Supabase `menu-app` na região São Paulo (`sa-east-1`), considerando o plano Free se houver cota disponível sem custo adicional, conforme o planejamento original.
- O Supabase aplica migrações versionadas na branch principal através da integração com o GitHub. Os dados fictícios e credenciais demonstrativas ficam exclusivamente no desenvolvimento local.
- A aplicação Next.js será hospedada na Vercel. O domínio, o plano aplicável ao uso comercial, o e-mail de autenticação, a observabilidade e os custos serão definidos e autorizados antes das respectivas configurações.
- Credenciais permanecem nos mecanismos de configuração dos serviços. Os acessos externos serão solicitados quando necessários, conforme `AGENTS.md`.

## Migration Plan

Após a autorização do usuário, criar e conectar os serviços, executar as migrações consolidadas e verificar os cenários da aplicação. A disponibilidade pública depende da validação do ambiente implantado e das decisões de lançamento.
