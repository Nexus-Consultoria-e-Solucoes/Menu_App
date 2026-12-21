# Menu App

Plataforma de cardápios digitais gratuitos, com páginas públicas renderizadas no servidor e portais administrativos. A primeira release está em desenvolvimento local com Next.js, TypeScript, Tailwind CSS e Supabase.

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

Os requisitos da primeira release estão em [openspec/specs](openspec/specs/). As decisões, o projeto técnico e a implementação concluída estão na [change arquivada](openspec/changes/archive/2026-12-20-launch-restaurant-menu/). A implantação está planejada na [change deploy-menu-app-release](openspec/changes/deploy-menu-app-release/). As regras de colaboração estão em `AGENTS.md`.

O esquema inicial e as configurações obrigatórias da Release 1.0 são mantidos no único arquivo SQL em `supabase/migrations/`. Aplique as alterações diretamente na instância local, atualize o arquivo com o estado final e valide a inicialização de um banco vazio. Após a aprovação da versão local e a autorização de implantação, a integração nativa com o GitHub aplicará o arquivo consolidado no projeto Supabase hospedado.
