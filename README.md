# Menu App

Plataforma de cardápios digitais gratuitos, com páginas públicas renderizadas no servidor e portais administrativos. A primeira release está sendo desenvolvida com Next.js, TypeScript, Tailwind CSS e Supabase.

## Desenvolvimento local

Requisitos: Node.js, npm e Docker Desktop.

1. Instale as dependências com `npm ci`.
2. Inicie o Supabase local com `npm run supabase:start`.
3. Crie `.env.local` a partir de `.env.example` e preencha as chaves da instância local exibidas pelo Supabase CLI.
4. Se precisar dos estabelecimentos fictícios para testes, execute `npm run demo:seed`. As credenciais das contas demonstrativas são gravadas localmente em `.env.demo.local`.
5. Execute `npm run dev` e acesse `http://127.0.0.1:3000`.

- Diretório público: `/`
- Login opcional do cliente: `/login`
- Login administrativo: `/admin/login`

As contas e os dados demonstrativos destinam-se ao ambiente local. A branch principal é `master`.

## Verificação

```bash
npm run lint
npm run typecheck
npm test
npm run supabase:test
npm run build
```

## Especificações e migrações

O escopo da primeira release, suas decisões e o acompanhamento da implementação estão em `openspec/changes/launch-restaurant-menu/`. As regras de colaboração estão em `AGENTS.md`.

As migrações estão em `supabase/migrations/`. Durante o desenvolvimento, use a instância local. Na implantação autorizada, a integração nativa com o GitHub aplicará as migrações no projeto Supabase hospedado.
