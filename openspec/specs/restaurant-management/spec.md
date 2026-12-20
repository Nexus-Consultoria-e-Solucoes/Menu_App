# restaurant-management Specification

## Purpose

Permitir a gestão centralizada das marcas cadastradas na plataforma e dos seus perfis públicos e endereços compartilháveis.

## Requirements

### Requirement: Cadastro e situação do restaurante

O sistema SHALL permitir ao super admin cadastrar, ativar e suspender marcas de restaurantes pelo portal central.

#### Scenario: Cadastro de um restaurante
- **WHEN** o super admin cadastra uma marca com um slug disponível
- **THEN** o sistema cria uma marca identificada individualmente pelo slug no domínio da plataforma.

#### Scenario: Restaurante suspenso
- **WHEN** o super admin suspende um restaurante
- **THEN** o estabelecimento perde o acesso às funcionalidades públicas do serviço até ser reativado.

### Requirement: Perfil da marca

O sistema SHALL permitir configurar nome, descrição, logo, capa, contatos e redes sociais de cada marca, com informações físicas e horários próprios de suas unidades.

#### Scenario: Administração do perfil
- **WHEN** um administrador com permissão de conteúdo compartilhado altera os dados da marca
- **THEN** os dados atualizados ficam disponíveis na página pública da respectiva marca.

### Requirement: Alteração de slug

O sistema SHALL permitir somente ao super admin alterar o slug público da marca, mantendo redirecionamentos permanentes para as novas URLs correspondentes.

#### Scenario: Link antigo de uma marca
- **WHEN** um visitante solicita a URL antiga de uma marca cujo slug foi alterado
- **THEN** o sistema retorna um redirecionamento permanente para a URL atual correspondente.
