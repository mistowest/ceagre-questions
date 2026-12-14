# CEAGRE Questions

Aplicação desktop para atividades de divulgação científica do CEAGRE.

## Objetivo

Plataforma offline, desenvolvida integralmente em Flutter/Dart, com duas áreas:
- **Participante:** identificação, resposta ao questionário e finalização sem feedback de acerto/erro.
- **Administração:** gestão de questionários e consulta de resultados e classificação.

## Stack

- Flutter Desktop
- Dart
- SQLite local
- Riverpod para estado
- Drift como camada de persistência

## Desenvolvimento

Requisitos: Flutter stable, Linux e dependências de compilação desktop. Na primeira execução, gere o runner Linux:

```bash
flutter create --platforms=linux .
flutter pub get
flutter analyze
flutter test
flutter run -d linux
```

## Privacidade dos resultados

A interface do participante não apresenta gabarito, pontuação ou indicação de acerto. Os resultados ficam restritos à área administrativa. O banco local deve ser protegido pelo controle de acesso ao sistema operacional e pela autenticação administrativa.

## Estado do projeto

Estrutura inicial em desenvolvimento.
