# Regras do projeto

## Decisões e esclarecimentos

- Use as especificações do OpenSpec e as decisões confirmadas pelo usuário como referência para o planejamento e a implementação.
- Nunca presuma requisitos, regras de negócio, preferências, valores, escolhas técnicas ou detalhes de interface que ainda não tenham sido definidos pelo usuário.
- Diante de qualquer dúvida, ambiguidade, contradição ou decisão em aberto, pergunte ao usuário antes de avançar com o trabalho que depende dela. Apresente opções e uma sugestão fundamentada quando for útil.
- Utilize a janela interativa de perguntas para coletar as decisões do usuário. Aguarde a resposta explícita antes de aplicá-la e registre a decisão na documentação OpenSpec correspondente.
- Continue apenas com etapas independentes cujos requisitos e decisões já estejam confirmados.

## Acessos externos

- Informe o usuário sempre que for necessário acesso, autenticação, configuração ou permissão para Supabase, Vercel, servidores MCP ou outros serviços externos.
- Solicite o acesso necessário pelo mecanismo apropriado e aguarde a confirmação quando ele estiver indisponível. Utilize acessos e permissões já concedidos dentro do escopo autorizado.
- Mantenha credenciais e segredos nos mecanismos de configuração apropriados e fora do código-fonte e da documentação do projeto.

## Fluxo OpenSpec

- Registre novas decisões e mudanças de escopo nas especificações antes de implementá-las.
- Valide as mudanças do OpenSpec e verifique a implementação contra seus requisitos e cenários.
- Desenvolva e teste o banco de dados com Supabase local. Mantenha as migrações versionadas em `supabase/migrations` e utilize a integração nativa com o GitHub para implantá-las no Supabase hospedado quando essa etapa for autorizada.
- Utilize `master` como branch principal do repositório local e do futuro repositório privado `menu-app` no GitHub.
