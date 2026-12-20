# restaurant-menus Specification

## Purpose

Permitir ao restaurante organizar sua oferta em cardápios independentes, com horários próprios e aproveitamento de produtos existentes.

## Requirements

### Requirement: Múltiplos cardápios

O sistema SHALL permitir que cada marca gerencie vários cardápios compartilhados com árvores de categorias próprias e selecione os cardápios oferecidos em cada unidade.

#### Scenario: Criação de cardápios distintos
- **WHEN** o admin cria cardápios de almoço e jantar
- **THEN** cada cardápio mantém sua própria organização de categorias e produtos.

#### Scenario: Cardápios disponíveis por unidade
- **WHEN** um admin autorizado oferece cardápios distintos em duas unidades da mesma marca
- **THEN** cada unidade disponibiliza publicamente apenas os cardápios que foram associados a ela.

#### Scenario: Cardápio sem associação à unidade
- **WHEN** um visitante solicita diretamente a URL de um cardápio em uma unidade à qual ele não está associado
- **THEN** o cardápio fica indisponível nesse contexto.

#### Scenario: Desassociação e reassociação de cardápio
- **WHEN** um admin desassocia um cardápio de uma unidade e posteriormente volta a associá-lo
- **THEN** o sistema preserva os preços contextuais e a disponibilidade dos produtos configurados anteriormente para aquela unidade e cardápio.

### Requirement: Horários independentes

O sistema SHALL permitir configurar horários independentes para cada cardápio.

#### Scenario: Cardápios com horários diferentes
- **WHEN** o admin configura períodos de funcionamento distintos para dois cardápios
- **THEN** o sistema determina a disponibilidade atual de cada cardápio conforme seus respectivos horários.

#### Scenario: Cardápio sem programação de horários
- **WHEN** um cardápio publicado e associado à unidade não possui programação de horários
- **THEN** ele fica disponível na navegação em todos os horários.

#### Scenario: Período de 24 horas
- **WHEN** um intervalo de horário possui abertura e fechamento na mesma hora
- **THEN** o sistema considera um intervalo de funcionamento de 24 horas a partir da abertura.

#### Scenario: Cardápio fora do horário
- **WHEN** um cardápio está fora dos seus horários configurados
- **THEN** ele fica oculto da navegação principal, mas a sua URL pública permanece acessível.

### Requirement: Publicação de cardápios

O sistema SHALL permitir manter cardápios em rascunho ou publicá-los, considerando a associação às unidades e os horários configurados. A publicação e a manutenção da publicação exigem pelo menos um produto publicado selecionado em Destaques.

#### Scenario: Cardápio em rascunho
- **WHEN** um cardápio associado a uma unidade está em rascunho
- **THEN** ele permanece indisponível para consulta pública.

#### Scenario: Publicação de cardápio
- **WHEN** um admin autorizado publica um cardápio associado a uma unidade ativa, com pelo menos um produto publicado em Destaques
- **THEN** o cardápio fica acessível publicamente conforme suas regras de horário.

#### Scenario: Criação de um cardápio em rascunho
- **WHEN** o admin cria um cardápio antes de cadastrar ou selecionar seus produtos em Destaques
- **THEN** ele pode salvar o cardápio como rascunho.

#### Scenario: Publicação sem destaques válidos
- **WHEN** o admin tenta publicar um cardápio sem pelo menos um produto publicado selecionado em Destaques
- **THEN** o sistema informa que é necessário selecionar um destaque e mantém o cardápio em rascunho.

#### Scenario: Remoção do último destaque válido
- **WHEN** uma alteração de um cardápio publicado ou de seus produtos faria com que o cardápio ficasse sem nenhum produto publicado em Destaques
- **THEN** o sistema exige a seleção de outro destaque válido para manter a publicação ou que o cardápio seja colocado em rascunho.

### Requirement: Compartilhamento de produtos

O sistema SHALL permitir que um produto do catálogo da marca seja associado a diferentes cardápios da mesma marca.

#### Scenario: Reutilização de um produto
- **WHEN** o admin inclui um produto existente em outro cardápio do restaurante
- **THEN** o mesmo produto passa a integrar ambos os cardápios.

### Requirement: Preços individuais por cardápio

O sistema SHALL aplicar, quando a marca informar preços para o produto, a hierarquia de preços base, sobrescrita por cardápio e sobrescrita pela combinação específica de unidade e cardápio, priorizando o valor mais específico disponível. A escolha de informar ou omitir preços é global por produto; sobrescritas alteram somente valores.

#### Scenario: Sobrescrita de preços
- **WHEN** um produto compartilhado recebe um preço específico em um cardápio
- **THEN** o preço específico é utilizado nesse cardápio e os demais preservam as respectivas configurações de preço.

#### Scenario: Sobrescrita de uma variação
- **WHEN** uma variação de um produto compartilhado recebe um preço específico em um cardápio
- **THEN** esse preço é utilizado para a variação nesse cardápio sem alterar seus preços nos outros cardápios.

#### Scenario: Preços de unidades diferentes
- **WHEN** um admin autorizado define um preço específico de um produto ou variação em determinada unidade e cardápio
- **THEN** esse preço é utilizado nesse contexto, preservando os preços configurados para as demais unidades.

#### Scenario: Precedência dos preços
- **WHEN** um produto tem preço base de R$ 30,00, preço no cardápio de R$ 35,00 e preço para uma unidade e esse cardápio de R$ 38,00
- **THEN** a unidade utiliza R$ 38,00, outra unidade usa R$ 35,00 nesse cardápio e um cardápio sem sobrescrita utiliza R$ 30,00.

#### Scenario: Produto sem preço em toda a marca
- **WHEN** a marca escolhe omitir os preços de um produto compartilhado em diferentes cardápios e unidades
- **THEN** os valores ficam ausentes em todos os contextos e nenhum cardápio ou unidade pode configurar um preço próprio enquanto a marca mantiver essa escolha.
