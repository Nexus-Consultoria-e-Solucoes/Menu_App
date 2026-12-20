## Purpose

Disponibilizar aos administradores recursos para ilustrar produtos com imagens e vídeo e selecionar a mídia apresentada em destaque.

## ADDED Requirements

### Requirement: Galeria de produtos

O sistema SHALL permitir várias fotos e um vídeo por produto, incluindo ambos os tipos de mídia simultaneamente.

#### Scenario: Produto com fotos e vídeo
- **WHEN** o admin adiciona várias imagens e um vídeo a um produto
- **THEN** todas as mídias ficam associadas ao produto e disponíveis na sua galeria pública após publicação.

### Requirement: Escolha da mídia de capa

O sistema SHALL permitir selecionar a mídia de capa de um produto dentre as mídias cadastradas.

#### Scenario: Alteração da capa
- **WHEN** o admin seleciona outra mídia como capa do produto
- **THEN** a mídia selecionada torna-se o destaque visual do produto.

### Requirement: Limites de armazenamento

O sistema SHALL permitir que o super admin configure limites de quantidade e tamanho de mídias, inicialmente de oito fotos de até 5 MB cada e um vídeo de até 50 MB por produto.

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
