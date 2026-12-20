# authentication-access-control Specification

## Purpose

Controlar a autenticação e as permissões administrativas, preservar o isolamento entre restaurantes e manter a consulta pública acessível a todos os visitantes.

## Requirements

### Requirement: Permissões do super admin

O sistema SHALL permitir ao super admin administrar os restaurantes, seus usuários, módulos e cardápios em toda a plataforma.

#### Scenario: Administração de restaurantes diferentes
- **WHEN** um super admin autenticado seleciona qualquer restaurante cadastrado
- **THEN** ele pode gerenciar o restaurante e editar seu cardápio.

#### Scenario: Configuração do primeiro super admin
- **WHEN** a primeira conta administrativa é criada no Supabase e recebe a permissão por configuração inicial autorizada
- **THEN** a conta pode acessar o portal do super admin.

### Requirement: Vínculo de administradores

O sistema SHALL permitir vários administradores por marca e limitar cada admin a uma única marca de restaurante.

#### Scenario: Acesso ao restaurante vinculado
- **WHEN** um admin autenticado acessa os dados administrativos de uma unidade da marca à qual pertence e para a qual tem autorização
- **THEN** ele pode gerenciá-los dentro das funcionalidades habilitadas e do seu escopo de permissão.

#### Scenario: Acesso administrativo de outro restaurante
- **WHEN** um admin tenta acessar dados administrativos ou realizar alterações em um restaurante alheio ao seu vínculo
- **THEN** o sistema rejeita a operação.

### Requirement: Acesso individual a unidades

O sistema SHALL permitir ao super admin definir individualmente as unidades físicas que cada administrador pode gerenciar dentro da sua marca.

#### Scenario: Unidade sem vínculo administrativo
- **WHEN** um admin tenta realizar ações administrativas em uma unidade da mesma marca para a qual não possui autorização
- **THEN** o sistema rejeita a operação.

### Requirement: Permissão de conteúdo compartilhado

O sistema SHALL permitir ao super admin conceder uma permissão adicional para administrar o catálogo, as categorias, os cardápios e a identidade visual compartilhados por toda a marca.

#### Scenario: Admin com permissão de conteúdo compartilhado
- **WHEN** um admin com essa permissão altera um produto compartilhado da sua marca
- **THEN** a alteração é refletida nas unidades que utilizam o produto conforme as regras de publicação.

#### Scenario: Admin restrito às suas unidades
- **WHEN** um admin sem permissão de conteúdo compartilhado tenta alterar o catálogo comum da marca
- **THEN** o sistema rejeita a operação, mantendo disponíveis as configurações das unidades autorizadas.

### Requirement: Convites de administradores

O sistema SHALL permitir ao super admin criar vários administradores e enviar convites individuais para que configurem suas próprias senhas.

#### Scenario: Ativação da conta administrativa
- **WHEN** o administrador recebe um convite válido e define sua senha
- **THEN** sua conta permite acessar o estabelecimento associado ao convite.

#### Scenario: Convite para uma conta de cliente existente
- **WHEN** o super admin concede acesso administrativo a um e-mail que já possui uma conta de cliente
- **THEN** o sistema reutiliza a identidade de autenticação e cria o vínculo administrativo, preservando o perfil de cliente e suas credenciais.

### Requirement: Perfis de cliente e administrativo independentes

O sistema SHALL manter uma identidade de autenticação por e-mail, com perfil de cliente distinto do vínculo administrativo e telas de login próprias para o portal público e para o portal administrativo.

#### Scenario: Admin utiliza o portal público pela primeira vez
- **WHEN** um administrador sem perfil de cliente entra autenticado pela tela de login pública
- **THEN** o sistema cria automaticamente seu perfil de cliente sem alterar seu vínculo administrativo.

#### Scenario: Acesso pelos dois portais
- **WHEN** uma conta possui simultaneamente o perfil de cliente e um vínculo administrativo
- **THEN** as mesmas credenciais funcionam nos dois portais, cada um com seu fluxo e escopo de acesso.

### Requirement: Conta de cliente opcional

O sistema SHALL oferecer cadastro e login aos clientes por e-mail e senha, mantendo a consulta pública do cardápio e de seus comentários acessível sem autenticação. Curtir produtos e publicar ou remover comentários próprios exige uma conta de cliente autenticada.

#### Scenario: Definição de senha
- **WHEN** um usuário cadastra ou redefine uma senha
- **THEN** o sistema exige pelo menos oito caracteres.

#### Scenario: Navegação sem autenticação
- **WHEN** um visitante acessa o cardápio sem conta ou sessão de cliente
- **THEN** ele pode consultar o mesmo conteúdo público de um cliente autenticado, incluindo os preços informados pelo restaurante e os comentários dos produtos.

#### Scenario: Interação social sem autenticação
- **WHEN** um visitante anônimo tenta curtir um produto ou publicar um comentário
- **THEN** o sistema solicita autenticação de cliente antes de registrar a interação.

#### Scenario: Cliente autenticado
- **WHEN** um cliente entra em sua conta
- **THEN** ele mantém o acesso de visitante e o perfil público não concede permissões administrativas.

### Requirement: Nome público do cliente

O sistema SHALL permitir que o cliente defina o nome público utilizado na autoria dos comentários, associado ao perfil de cliente sem exposição pública de seu e-mail de autenticação.

#### Scenario: Identificação de autoria
- **WHEN** um cliente cadastra seu nome público e publica um comentário
- **THEN** o comentário identifica o autor pelo nome público cadastrado.
