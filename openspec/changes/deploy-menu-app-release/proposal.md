## Why

Publicar a primeira release do Menu App após a conclusão e o versionamento da implementação local. A implantação foi transferida da change `launch-restaurant-menu` por decisão do usuário, para que os serviços hospedados sejam configurados em uma etapa própria.

## What Changes

- Utilizar o repositório `Nexus-Consultoria-e-Solucoes/Menu_App`, criado pelo usuário no GitHub, mantendo a visibilidade privada prevista e `master` como branch principal.
- Configurar o projeto Supabase hospedado e a integração nativa com o GitHub para aplicar as migrações versionadas.
- Criar o projeto Vercel e configurar ambiente, domínio, e-mail de autenticação, observabilidade e acompanhamento de custos conforme as decisões confirmadas na implantação.
- Verificar o funcionamento e a disponibilidade do aplicativo em ambiente implantado antes de autorizar o lançamento público.

## Capabilities

### New Capabilities

- `release-deployment` — Implantação autorizada e validação da Release 1.0 em ambiente hospedado.

### Modified Capabilities

Nenhuma.

## Impact

- Repositório GitHub, Supabase hospedado e Vercel.
- Configurações, credenciais e variáveis de ambiente dos serviços hospedados.
- Validação dos fluxos públicos e administrativos em ambiente implantado.
