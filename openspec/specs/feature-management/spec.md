# feature-management Specification

## Purpose

Permitir ao proprietário da plataforma controlar o acesso de cada restaurante aos módulos disponíveis e expandir o serviço com novas funcionalidades comerciais.

## Requirements

### Requirement: Cardápio gratuito

O sistema SHALL disponibilizar o módulo de cardápio gratuito a todos os restaurantes ativos.

#### Scenario: Novo restaurante ativo
- **WHEN** o super admin cadastra e ativa um restaurante
- **THEN** o restaurante pode utilizar o módulo de cardápio.

### Requirement: Controle individual de funcionalidades

O sistema SHALL permitir ao super admin habilitar ou desabilitar módulos adicionais individualmente por restaurante, com cobrança e recebimento administrados externamente.

#### Scenario: Habilitação de um módulo adicional
- **WHEN** o super admin habilita um módulo disponível para um restaurante
- **THEN** os respectivos usuários autorizados passam a ter acesso ao módulo nesse restaurante.

#### Scenario: Módulo desabilitado
- **WHEN** o módulo está desabilitado para um restaurante
- **THEN** seus usuários não podem utilizar as funcionalidades do módulo.
