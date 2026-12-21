# Supabase

Este diretório contém a configuração do Supabase local, os testes SQL e o arquivo de inicialização da Release 1.0. Mantenha esses arquivos versionados e mantenha o estado da CLI (`.temp/`) e as credenciais fora do repositório.

Durante o desenvolvimento da primeira release, aplique as mudanças diretamente no banco local e incorpore o esquema resultante ao único arquivo em `migrations/`. Esse arquivo deve inicializar um banco vazio com todas as estruturas e configurações obrigatórias, mantendo a simplicidade definida em `../AGENTS.md`.

Use `supabase --help` para consultar os comandos disponíveis ou leia o [guia de desenvolvimento local](https://supabase.com/docs/guides/local-development).
