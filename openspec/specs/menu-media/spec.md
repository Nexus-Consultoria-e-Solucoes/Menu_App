# menu-media Specification

## Purpose

Disponibilizar aos administradores recursos para ilustrar produtos com imagens e vídeo e selecionar a mídia apresentada em destaque.

## Requirements

### Requirement: Galeria de produtos

O sistema SHALL permitir várias fotos e vários vídeos por produto, incluindo ambos os tipos de mídia simultaneamente e respeitando os limites de armazenamento configurados.

#### Scenario: Produto com fotos e vídeos
- **WHEN** o admin adiciona várias imagens e vídeos válidos a um produto dentro dos limites configurados
- **THEN** todas as mídias ficam associadas ao produto e disponíveis na sua galeria pública após publicação.

### Requirement: Escolha da mídia de capa

O sistema SHALL permitir selecionar uma única foto ou um único vídeo de capa dentre as mídias cadastradas de um produto, identificar visualmente essa seleção na administração da galeria e apresentar a mídia marcada primeiro no feed. A marcação é obrigatória para publicar um produto. Depois da mídia de capa, os vídeos restantes precedem as fotos restantes.

#### Scenario: Alteração da capa
- **WHEN** o admin seleciona outra mídia como capa do produto
- **THEN** a mídia selecionada torna-se o destaque visual do produto.

#### Scenario: Identificação da mídia de capa
- **WHEN** o admin consulta as mídias cadastradas de um produto com capa selecionada
- **THEN** a foto ou o vídeo selecionado é identificado na administração da galeria.

#### Scenario: Foto marcada em produto com vídeos
- **WHEN** um produto possui uma foto marcada como capa e outros vídeos e fotos
- **THEN** a foto de capa aparece primeiro, seguida dos demais vídeos e depois das fotos restantes, cada mídia em uma única posição da galeria.

#### Scenario: Vídeo marcado em produto com fotos e vídeos
- **WHEN** o admin seleciona um vídeo como capa de um produto com várias mídias
- **THEN** o vídeo marcado aparece primeiro, seguido dos vídeos restantes e, em seguida, as fotos.

#### Scenario: Produto existente sem mídia marcada
- **WHEN** um produto existente com mídias válidas não possui uma capa na migração para o novo feed
- **THEN** o sistema marca automaticamente sua primeira mídia na ordem vídeos, depois fotos, preservando as demais mídias.

### Requirement: Limites de armazenamento

O sistema SHALL permitir que o super admin configure limites de quantidade e tamanho de mídias, inicialmente de oito fotos de até 5 MB cada e três vídeos de até 50 MB cada por produto. A quantidade máxima configurável de vídeos fica entre zero e três por produto.

#### Scenario: Limite atingido
- **WHEN** um admin tenta enviar uma mídia que excede um limite configurado
- **THEN** o sistema informa o limite aplicável e impede a inclusão da mídia fora das condições permitidas.

#### Scenario: Redução dos limites de mídia
- **WHEN** o super admin reduz um limite de tamanho ou quantidade abaixo das mídias já cadastradas em um produto
- **THEN** as mídias existentes são preservadas e os novos limites são aplicados aos próximos uploads.

### Requirement: Armazenamento das mídias originais

O sistema SHALL armazenar e entregar os arquivos originais enviados pelo restaurante, aceitando fotos JPEG, PNG e WebP e vídeos MP4 e WebM.

#### Scenario: Upload de mídia dentro dos limites
- **WHEN** um admin envia uma imagem ou um vídeo válido
- **THEN** o sistema salva o arquivo original e pode apresentá-lo aos visitantes após a publicação do produto.

#### Scenario: Formato incompatível
- **WHEN** um admin tenta incluir uma mídia fora dos formatos aceitos
- **THEN** o sistema informa os formatos aceitos e impede o envio incompatível.
