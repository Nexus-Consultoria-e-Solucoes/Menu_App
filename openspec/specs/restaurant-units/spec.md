# restaurant-units Specification

## Purpose

Permitir que marcas de restaurantes tenham uma ou várias unidades físicas associadas, com dados de localização e parâmetros de funcionamento próprios.

## Requirements

### Requirement: Unidades físicas da marca

O sistema SHALL permitir que uma marca tenha uma ou várias unidades físicas, cada uma com identificação própria dentro da marca.

#### Scenario: Marca com duas unidades
- **WHEN** são cadastradas duas unidades para uma mesma marca
- **THEN** ambas ficam vinculadas à marca e são identificáveis separadamente nas operações públicas e administrativas.

### Requirement: Gestão do cadastro e situação da unidade

O sistema SHALL permitir somente ao super admin cadastrar, ativar e suspender as unidades físicas de uma marca.

#### Scenario: Cadastro de unidade pelo super admin
- **WHEN** o super admin cadastra e ativa uma nova unidade de uma marca
- **THEN** a unidade fica disponível para receber sua configuração e cardápios.

#### Scenario: Admin tenta cadastrar uma unidade
- **WHEN** um admin da marca tenta cadastrar, ativar ou suspender uma unidade física
- **THEN** o sistema rejeita a operação.

#### Scenario: Unidade suspensa
- **WHEN** o super admin suspende uma unidade física
- **THEN** a unidade fica fora do diretório e da consulta pública, preservando as outras unidades ativas da marca.

### Requirement: Perfil e localização da unidade

O sistema SHALL permitir configurar nome da unidade, endereço, cidade, posição geográfica, horário e contatos, com identidade visual compartilhada pela marca.

#### Scenario: Unidades com localizações distintas
- **WHEN** são cadastradas unidades da mesma marca em endereços diferentes
- **THEN** cada unidade mantém seus endereços, coordenadas e horários correspondentes.

### Requirement: Cardápios da unidade

O sistema SHALL disponibilizar os cardápios do catálogo da marca selecionados para cada unidade física.

#### Scenario: Cardápio habilitado apenas em uma unidade
- **WHEN** um cardápio está associado à unidade A e não está associado à unidade B
- **THEN** ele fica disponível para consulta pública da unidade A conforme seu horário e publicação.
