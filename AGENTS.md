# Regras do projeto

## Decisões e esclarecimentos

- Use as especificações do OpenSpec e as decisões confirmadas pelo usuário como referência para o planejamento e a implementação.
- Nunca presuma requisitos, regras de negócio, preferências, valores, escolhas técnicas ou detalhes de interface que ainda não tenham sido definidos pelo usuário.
- Diante de qualquer dúvida, ambiguidade, contradição ou decisão em aberto, pergunte ao usuário antes de avançar com o trabalho que depende dela. Apresente opções e uma sugestão fundamentada quando for útil.
- Utilize a janela interativa de perguntas para coletar as decisões do usuário. Aguarde a resposta explícita antes de aplicá-la e registre a decisão na documentação OpenSpec correspondente.
- Continue apenas com etapas independentes cujos requisitos e decisões já estejam confirmados.

## Acessos externos

- Até que o usuário aprove a versão local para a Release 1.0, desenvolva e teste exclusivamente no ambiente local. A retomada da implantação em serviços hospedados depende de nova autorização do usuário.
- Informe o usuário sempre que for necessário acesso, autenticação, configuração ou permissão para Supabase, Vercel, servidores MCP ou outros serviços externos.
- Solicite o acesso necessário pelo mecanismo apropriado e aguarde a confirmação quando ele estiver indisponível. Utilize acessos e permissões já concedidos dentro do escopo autorizado.
- Mantenha credenciais e segredos nos mecanismos de configuração apropriados e fora do código-fonte e da documentação do projeto.

## Simplicidade da implementação

- Prefira sempre a solução mais simples que atenda integralmente às regras de negócio confirmadas, preserve a segurança e mantenha a integridade dos dados.
- Crie tabelas, colunas, relacionamentos, restrições, índices, funções, gatilhos e políticas apenas quando forem necessários para um requisito confirmado ou para o funcionamento correto do sistema.
- Reutilize estruturas e regras existentes quando atenderem ao requisito. Evite duplicação de dados, abstrações, configurações e funcionalidades especulativas.
- Ao alterar uma regra de negócio, revise as estruturas afetadas e elimine a complexidade que perdeu sua finalidade, preservando os requisitos aplicáveis e os dados necessários.

## Fluxo OpenSpec

- Registre novas decisões e mudanças de escopo nas especificações antes de implementá-las.
- Valide as mudanças do OpenSpec e verifique a implementação contra seus requisitos e cenários.
- Desenvolva e teste o banco de dados com Supabase local. Aplique as alterações de esquema diretamente na instância local e valide cada alteração antes de consolidá-la.
- Até a implantação autorizada da Release 1.0, mantenha um único arquivo SQL versionado, `supabase/migrations/20261220141358_initial_schema.sql`, contendo o esquema final e as configurações obrigatórias para inicializar um banco vazio. Atualize esse mesmo arquivo a cada alteração, removendo definições obsoletas e incorporando as alterações às definições existentes. Evite acumular operações intermediárias de criação, alteração e exclusão de objetos.
- Mantenha o arquivo consolidado sincronizado com o esquema local e valide tanto os testes quanto a inicialização a partir de um banco vazio. Preserve os dados do ambiente local ao sincronizar o histórico de migrações.
- Quando a implantação da Release 1.0 for autorizada, utilize a integração nativa com o GitHub para aplicar o arquivo consolidado no Supabase hospedado.
- Utilize `master` como branch principal do repositório local e do futuro repositório privado `menu-app` no GitHub.
