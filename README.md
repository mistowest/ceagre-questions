# CEAGRE Questions

Aplicação desktop para atividades de divulgação científica do CEAGRE.

## Objetivo

Plataforma offline, desenvolvida integralmente em Flutter/Dart, com duas áreas:
- **Participante:** identificação, resposta ao questionário e finalização sem feedback de acerto/erro.
- **Administração:** cadastro, edição e remoção de perguntas (mínimo 2, máximo 4) e consulta de resultados e classificação.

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

## Gestão do questionário

O questionário ativo pode ter de 2 a 4 perguntas. Na administração, é possível adicionar perguntas até o limite de 4, editar o enunciado, as alternativas e a resposta correta, ou remover perguntas enquanto restarem pelo menos 2. A experiência pública só pode ser iniciada quando houver pelo menos 2 perguntas.

As edições e remoções criam uma nova versão do questionário. Assim, as respostas e a pontuação das participações anteriores permanecem associadas à versão que estava ativa no momento da participação.

## Importação e exportação de perguntas

A área administrativa permite transferir o questionário ativo em arquivos JSON locais:

- **Exportar perguntas:** salva enunciados, alternativas e indicação da alternativa correta.
- **Adicionar às atuais:** importa as perguntas ao final do questionário ativo.
- **Substituir questionário ativo:** cria uma nova versão ativa do questionário. O questionário anterior e seus vínculos com resultados históricos são preservados.

O formato usa `format: ceagre-questions` e `schemaVersion: 1`. A importação valida o arquivo inteiro antes de gravar: exige título, de 1 a 5.000 perguntas, de 2 a 8 alternativas por pergunta e exatamente uma alternativa correta por pergunta. A gravação ocorre em transação; um arquivo inválido não deixa importação parcial.

Arquivos de transferência contêm somente o conteúdo do questionário. Não incluem participantes, respostas registradas, classificação, PIN ou configurações locais.
