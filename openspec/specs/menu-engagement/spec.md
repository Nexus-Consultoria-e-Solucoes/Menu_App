# menu-engagement Specification

## Purpose

Permitir interações sociais em torno dos produtos publicados e sua moderação pela administração autorizada.

## Requirements

### Requirement: Curtidas dos produtos

O sistema SHALL oferecer a ação de curtir e desfazer curtidas de um produto no feed do cardápio a clientes autenticados. Cada conta pode registrar uma curtida por produto da marca. O total de curtidas é público e compartilhado entre as unidades e cardápios que apresentam o mesmo produto.

#### Scenario: Curtida em um produto
- **WHEN** um cliente autenticado curte um produto que ainda não curtiu
- **THEN** o sistema registra uma curtida vinculada ao produto e atualiza o estado da ação e o total de curtidas.

#### Scenario: Desfazer a própria curtida
- **WHEN** um cliente autenticado que já curtiu um produto desfaz sua curtida
- **THEN** o sistema remove sua curtida e atualiza o estado da ação e o total de curtidas.

#### Scenario: Curtidas simultâneas da mesma conta
- **WHEN** solicitações repetidas ou simultâneas tentam registrar a mesma curtida da conta em um produto
- **THEN** a conta possui no máximo uma curtida no produto e o total reflete esse único registro.

### Requirement: Comentários dos produtos

O sistema SHALL permitir a consulta pública dos comentários e de seu total por produto da marca, compartilhados entre unidades e cardápios. A publicação de comentários e a remoção de um comentário próprio exigem conta de cliente autenticada. Cada comentário apresenta nome público do autor, texto e data.

#### Scenario: Comentário em um produto
- **WHEN** um cliente autenticado com nome público definido publica um comentário em um produto
- **THEN** o comentário é associado ao produto e fica disponível para consulta e moderação, apresentando nome público, texto e data e contribuindo para o contador público.

#### Scenario: Autor remove o comentário
- **WHEN** um cliente autenticado remove um comentário de sua própria autoria
- **THEN** o comentário deixa de aparecer na consulta pública e o total é atualizado.

#### Scenario: Cliente tenta remover comentário alheio
- **WHEN** um cliente sem permissão administrativa tenta remover comentário de outra conta
- **THEN** a operação é rejeitada.

#### Scenario: Cliente sem nome público
- **WHEN** uma conta sem nome público cadastrado tenta publicar seu primeiro comentário
- **THEN** o sistema solicita a definição do nome público antes de registrar o comentário e mantém o e-mail da conta privado.

#### Scenario: Interações em unidades e cardápios diferentes
- **WHEN** o mesmo produto publicado é consultado em diferentes unidades ou cardápios da marca
- **THEN** os comentários públicos e as curtidas correspondem a esse produto compartilhado e seus totais são consistentes em todos os contextos.

#### Scenario: Consulta sem autenticação
- **WHEN** um visitante anônimo consulta um produto publicado
- **THEN** ele pode ler seus comentários e visualizar os contadores de curtidas e comentários.

### Requirement: Drawer de comentários

O sistema SHALL apresentar os comentários em um drawer próprio, inferior em dispositivos móveis e lateral esquerdo em desktop, independente do acesso aos detalhes do produto.

#### Scenario: Abertura dos comentários no celular
- **WHEN** o visitante aciona os comentários de um produto em foco em um celular
- **THEN** um drawer inferior apresenta os comentários do produto e a ação de comentar.

#### Scenario: Abertura dos comentários no desktop
- **WHEN** o visitante aciona os comentários de um produto em foco em um computador
- **THEN** um drawer lateral esquerdo apresenta os comentários do produto e a ação de comentar.

#### Scenario: Fechamento do drawer de comentários
- **WHEN** o visitante fecha os comentários
- **THEN** retorna ao mesmo produto e à posição correspondente de sua galeria no feed.

### Requirement: Moderação administrativa de comentários

O sistema SHALL permitir ao super admin e aos admins da marca com permissão de conteúdo compartilhado remover comentários em produtos de seu escopo de administração.

#### Scenario: Remoção de comentário
- **WHEN** um admin autorizado remove um comentário de um produto
- **THEN** o comentário deixa de aparecer nas consultas públicas do produto em todas as unidades e cardápios e o contador é atualizado.

#### Scenario: Moderação de outro restaurante
- **WHEN** um admin tenta remover um comentário de um restaurante alheio ao seu vínculo
- **THEN** o sistema rejeita a operação, preservando o comentário.

#### Scenario: Admin sem permissão de conteúdo compartilhado
- **WHEN** um admin com acesso somente a unidades tenta moderar comentários de um produto compartilhado da marca
- **THEN** o sistema rejeita a operação.
