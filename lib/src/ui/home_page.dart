import 'dart:convert';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/app_database.dart';
import '../domain/validation.dart';
import 'app_theme.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final database = ref.watch(databaseProvider);
    var secretTaps = 0;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1080),
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _BrandHeader(onSecretTap: () {
                    secretTaps++;
                    if (secretTaps >= 7) {
                      secretTaps = 0;
                      _openAdmin(context, database);
                    }
                  }),
                  const SizedBox(height: 64),
                  const Text(
                    'Conhecimento que movimenta o agro.',
                    style: TextStyle(
                      fontSize: 36,
                      height: 1.2,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.deepForest,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const SizedBox(
                    width: 620,
                    child: Text(
                      'Explore ciência, tecnologia e inovação em uma experiência interativa do CEAGRE.',
                      style: TextStyle(fontSize: 17, color: Colors.black54),
                    ),
                  ),
                  const SizedBox(height: 40),
                  FilledButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ParticipantPage(database: database),
                      ),
                    ),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('Iniciar experiência'),
                  ),
                  const Spacer(),
                  const Text(
                    'CENTRO DE EXCELÊNCIA EM AGRICULTURA EXPONENCIAL',
                    style: TextStyle(
                      fontSize: 11,
                      letterSpacing: 1.4,
                      color: Colors.black45,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> _openAdmin(BuildContext context, AppDatabase database) async {
  final hasPin = await database.hasAdminPin();
  if (!context.mounted) return;
  final pin = TextEditingController();
  final confirmation = TextEditingController();
  var error = '';
  final granted = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setDialogState) => AlertDialog(
        title: Text(hasPin ? 'Acesso administrativo' : 'Configurar administração'),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(hasPin
                  ? 'Informe o PIN para continuar.'
                  : 'Crie um PIN de 6 a 12 dígitos. Guarde-o: ele será necessário para acessar a administração.'),
              const SizedBox(height: 16),
              TextField(
                controller: pin,
                autofocus: true,
                obscureText: true,
                keyboardType: TextInputType.number,
                maxLength: 12,
                decoration: const InputDecoration(labelText: 'PIN', counterText: ''),
              ),
              if (!hasPin) ...[
                const SizedBox(height: 8),
                TextField(
                  controller: confirmation,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  maxLength: 12,
                  decoration: const InputDecoration(labelText: 'Confirmar PIN', counterText: ''),
                ),
              ],
              if (error.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(error, style: const TextStyle(color: Colors.red)),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () async {
              if (!hasPin && pin.text != confirmation.text) {
                setDialogState(() => error = 'Os PINs não coincidem.');
                return;
              }
              if (!hasPin && !RegExp(r'^[0-9]{6,12}$').hasMatch(pin.text)) {
                setDialogState(() => error = 'O PIN deve conter de 6 a 12 dígitos.');
                return;
              }
              final valid = hasPin
                  ? await database.verifyAdminPin(pin.text)
                  : true;
              if (!valid) {
                setDialogState(() => error = 'PIN incorreto.');
                return;
              }
              if (!hasPin) await database.setAdminPin(pin.text);
              if (dialogContext.mounted) Navigator.pop(dialogContext, true);
            },
            child: const Text('Acessar'),
          ),
        ],
      ),
    ),
  );
  pin.dispose();
  confirmation.dispose();
  if (granted == true && context.mounted) {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => AdminPage(database: database)),
    );
  }
}

class _BrandHeader extends StatelessWidget {
  const _BrandHeader({required this.onSecretTap});

  final VoidCallback onSecretTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onSecretTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 244,
              height: 142,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.line),
              ),
              child: Image.asset(
                'assets/ceagre-logo.png',
                fit: BoxFit.contain,
                semanticLabel: 'Logotipo oficial do CEAGRE',
                errorBuilder: (_, __, ___) => const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.eco_outlined, color: AppTheme.forest, size: 38),
                    SizedBox(width: 10),
                    Text('CEAGRE', style: TextStyle(
                      color: AppTheme.deepForest,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.5,
                    )),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Padding(
              padding: EdgeInsets.only(left: 24),
              child: Text(
                'QUESTIONS',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 3,
                  color: AppTheme.deepForest,
                ),
              ),
            ),
          ],
        ),
      );
}

class ParticipantPage extends StatefulWidget {
  const ParticipantPage({required this.database, super.key});

  final AppDatabase database;

  @override
  State<ParticipantPage> createState() => _ParticipantPageState();
}

class _ParticipantPageState extends State<ParticipantPage> {
  final _nameController = TextEditingController();
  final Map<int, int> _answers = {};
  List<QuizQuestion> _questions = [];
  bool _loading = true;
  bool _started = false;
  bool _finished = false;
  int _current = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final questions = await widget.database.loadQuestions();
    if (!mounted) {
      return;
    }
    setState(() {
      _questions = questions;
      _loading = false;
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    await widget.database.finishAttempt(
      participantName: _nameController.text,
      answers: _answers,
    );
    if (mounted) {
      setState(() => _finished = true);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Experiência CEAGRE')),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _finished
                      ? _CompletionView(
                          onClose: () => Navigator.pop(context),
                        )
                      : !_started
                          ? _WelcomeView(
                              nameController: _nameController,
                              questionCount: _questions.length,
                              onStart: _questions.isEmpty
                                  ? null
                                  : () => setState(() => _started = true),
                              onNameChanged: (_) => setState(() {}),
                            )
                          : _QuestionView(
                              question: _questions[_current],
                              current: _current + 1,
                              total: _questions.length,
                              selectedOption:
                                  _answers[_questions[_current].id],
                              onSelect: (id) => setState(
                                () => _answers[_questions[_current].id] = id,
                              ),
                              onNext: () {
                                if (_current < _questions.length - 1) {
                                  setState(() => _current++);
                                } else {
                                  _finish();
                                }
                              },
                              canContinue: _answers.containsKey(
                                _questions[_current].id,
                              ),
                              isLast: _current == _questions.length - 1,
                            ),
            ),
          ),
        ),
      );
}

class _WelcomeView extends StatelessWidget {
  const _WelcomeView({
    required this.nameController,
    required this.questionCount,
    required this.onStart,
    required this.onNameChanged,
  });

  final TextEditingController nameController;
  final int questionCount;
  final VoidCallback? onStart;
  final ValueChanged<String> onNameChanged;

  @override
  Widget build(BuildContext context) => Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Vamos começar?',
            style: TextStyle(fontSize: 32, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          const Text('Digite seu nome para iniciar a experiência.'),
          const SizedBox(height: 28),
          TextField(
            controller: nameController,
            onChanged: onNameChanged,
            decoration: const InputDecoration(labelText: 'Seu nome'),
          ),
          const SizedBox(height: 18),
          Text('$questionCount perguntas disponíveis'),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: onStart != null &&
                    isValidParticipantName(nameController.text)
                ? onStart
                : null,
            child: const Text('Começar'),
          ),
          if (questionCount == 0)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: Text('Ainda não existem perguntas cadastradas.'),
            ),
        ],
      );
}

class _QuestionView extends StatelessWidget {
  const _QuestionView({
    required this.question,
    required this.current,
    required this.total,
    required this.selectedOption,
    required this.onSelect,
    required this.onNext,
    required this.canContinue,
    required this.isLast,
  });

  final QuizQuestion question;
  final int current;
  final int total;
  final int? selectedOption;
  final ValueChanged<int> onSelect;
  final VoidCallback onNext;
  final bool canContinue;
  final bool isLast;

  @override
  Widget build(BuildContext context) => Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'PERGUNTA $current DE $total',
            style: const TextStyle(
              letterSpacing: 1.4,
              color: AppTheme.forest,
            ),
          ),
          const SizedBox(height: 16),
          LinearProgressIndicator(value: current / total),
          const SizedBox(height: 32),
          Text(
            question.prompt,
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 24),
          RadioGroup<int>(
            groupValue: selectedOption,
            onChanged: (value) {
              if (value != null) {
                onSelect(value);
              }
            },
            child: Column(
              children: question.options
                  .map(
                    (option) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Card(
                        child: RadioListTile<int>(
                          value: option.id,
                          title: Text(option.text),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          const SizedBox(height: 18),
          FilledButton(
            onPressed: canContinue ? onNext : null,
            child: Text(isLast ? 'Finalizar' : 'Próxima pergunta'),
          ),
        ],
      );
}

class _CompletionView extends StatelessWidget {
  const _CompletionView({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.check_circle_outline,
            size: 64,
            color: AppTheme.forest,
          ),
          const SizedBox(height: 20),
          const Text(
            'Participação registrada!',
            style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          const Text('Obrigado por participar da experiência do CEAGRE.'),
          const SizedBox(height: 24),
          FilledButton(onPressed: onClose, child: const Text('Concluir')),
        ],
      );
}

class AdminPage extends StatefulWidget {
  const AdminPage({required this.database, super.key});

  final AppDatabase database;

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  int _tab = 0;
  int _questionCount = 0;
  List<QuizQuestion> _questions = [];
  List<ParticipantResult> _results = [];

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final questions = await widget.database.loadQuestions(includeCorrectAnswer: true);
    final count = questions.length;
    final results = await widget.database.loadResults();
    if (!mounted) {
      return;
    }
    setState(() {
      _questionCount = count;
      _questions = questions;
      _results = results;
    });
  }


  Future<void> _exportQuestions() async {
    try {
      final json = await widget.database.exportQuestionsJson();
      const type = XTypeGroup(label: 'Arquivo JSON', extensions: ['json']);
      final destination = await getSaveLocation(
        suggestedName: 'ceagre-perguntas.json',
        acceptedTypeGroups: [type],
      );
      if (destination == null) return;
      await File(destination.path).writeAsBytes(utf8.encode(json), flush: true);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Questionário exportado com sucesso.')),
      );
    } catch (error) {
      _showTransferError('Não foi possível exportar: $error');
    }
  }

  Future<void> _importQuestions() async {
    const type = XTypeGroup(label: 'Arquivo JSON', extensions: ['json']);
    try {
      final file = await openFile(acceptedTypeGroups: [type]);
      if (file == null) return;
      final source = await file.readAsString();
      final decoded = jsonDecode(source);
      if (decoded is! Map<String, dynamic> ||
          decoded['format'] != 'ceagre-questions' ||
          decoded['schemaVersion'] != 1 ||
          decoded['questionnaire'] is! Map<String, dynamic>) {
        throw const FormatException('O arquivo não é um questionário CEAGRE compatível.');
      }
      final questionnaire = decoded['questionnaire'] as Map<String, dynamic>;
      final title = questionnaire['title'];
      final questions = questionnaire['questions'];
      if (title is! String || questions is! List || questions.isEmpty) {
        throw const FormatException('O arquivo não contém perguntas para importar.');
      }
      if (!mounted) return;
      final mode = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Confirmar importação'),
          content: Text(
            'Arquivo: ${file.name}\nQuestionário: $title\nPerguntas: ${questions.length}\n\n'
            'Como deseja importar?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancelar'),
            ),
            OutlinedButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Adicionar às atuais'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Substituir questionário ativo'),
            ),
          ],
        ),
      );
      if (mode == null) return;
      final count = await widget.database.importQuestionsJson(
        source,
        replaceActiveQuestionnaire: mode,
      );
      await _refresh();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$count perguntas importadas com sucesso.')),
      );
    } catch (error) {
      _showTransferError('Não foi possível importar: $error');
    }
  }

  void _showTransferError(String message) {
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Falha na transferência'),
        content: SelectableText(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Fechar'),
          ),
        ],
      ),
    );
  }

  Future<void> _newQuestion() async {
    
    final created = await showDialog<bool>(
      context: context,
      builder: (_) => _QuestionDialog(database: widget.database),
    );
    if (created == true) await _refresh();
  }

  Future<void> _editQuestion(QuizQuestion question) async {
    final updated = await showDialog<bool>(
      context: context,
      builder: (_) => _QuestionDialog(database: widget.database, question: question),
    );
    if (updated == true) await _refresh();
  }

  Future<void> _removeQuestion(QuizQuestion question) async {
    
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remover pergunta?'),
        content: const Text(
          'A pergunta será removida da versão atual do questionário. '
          'Participações anteriores continuarão preservadas.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Remover'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.database.deleteQuestion(question.id);
      await _refresh();
    } catch (error) {
      _showTransferError('Não foi possível remover a pergunta: $error');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Row(
            children: [
              Image.asset(
                'assets/ceagre-logo.png',
                height: 42,
                width: 54,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Icon(Icons.eco_outlined),
              ),
              const SizedBox(width: 12),
              const Text('CEAGRE  /  Administração'),
            ],
          ),
          actions: [
            TextButton.icon(
              onPressed: () => setState(() => _tab = 1),
              icon: const Icon(Icons.leaderboard_outlined),
              label: const Text('Resultados'),
            ),
            const SizedBox(width: 16),
          ],
        ),
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFF3F6F1), Color(0xFFEBF0E9)],
            ),
          ),
          child: Padding(
          padding: const EdgeInsets.all(32),
          child: _tab == 0
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Perguntas',
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Text('$_questionCount perguntas cadastradas',
                            style: const TextStyle(fontWeight: FontWeight.w600)),
                        const Spacer(),
                        FilledButton.icon(
                          onPressed: _newQuestion,
                          icon: const Icon(Icons.add),
                          label: const Text('Adicionar pergunta'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Cadastre quantas perguntas forem necessárias. Cada pergunta pode ter de 2 a 4 alternativas.',
                    ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: _questions.isEmpty
                          ? const Center(child: Text('Adicione perguntas para começar.'))
                          : ListView.separated(
                              itemCount: _questions.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 8),
                              itemBuilder: (context, index) {
                                final question = _questions[index];
                                return Card(
                                  child: ListTile(
                                    leading: CircleAvatar(child: Text('${index + 1}')),
                                    title: Text(question.prompt, maxLines: 2, overflow: TextOverflow.ellipsis),
                                    subtitle: Text('${question.options.length} alternativas'),
                                    trailing: Wrap(
                                      spacing: 4,
                                      children: [
                                        IconButton(
                                          tooltip: 'Editar pergunta',
                                          onPressed: () => _editQuestion(question),
                                          icon: const Icon(Icons.edit_outlined),
                                        ),
                                        IconButton(
                                          tooltip: 'Remover pergunta',
                                          onPressed: () => _removeQuestion(question),
                                          icon: const Icon(Icons.delete_outline),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                    const SizedBox(height: 18),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        OutlinedButton.icon(
                          onPressed: _importQuestions,
                          icon: const Icon(Icons.file_upload_outlined),
                          label: const Text('Importar perguntas'),
                        ),
                        OutlinedButton.icon(
                          onPressed: _exportQuestions,
                          icon: const Icon(Icons.file_download_outlined),
                          label: const Text('Exportar perguntas'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Arquivos JSON aceitam quantidade ilimitada de perguntas, com 2 a 4 alternativas por pergunta. Resultados e dados dos participantes não são incluídos.',
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        IconButton(
                          onPressed: () => setState(() => _tab = 0),
                          icon: const Icon(Icons.arrow_back),
                        ),
                        const Text(
                          'Resultados',
                          style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Expanded(
                      child: _results.isEmpty
                          ? const Center(
                              child: Text('Ainda não existem participações.'),
                            )
                          : ListView.separated(
                              itemCount: _results.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 8),
                              itemBuilder: (context, index) {
                                final result = _results[index];
                                return Card(
                                  child: ListTile(
                                    leading: CircleAvatar(
                                      child: Text('${index + 1}'),
                                    ),
                                    title: Text(result.name),
                                    subtitle: Text(
                                      'Finalizado em ${result.finishedAt.toLocal()}',
                                    ),
                                    trailing: Text(
                                      '${result.correctAnswers}/${result.totalQuestions}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 18,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
          ),
        ),
      );
}

class _QuestionDialog extends StatefulWidget {
  const _QuestionDialog({required this.database, this.question});

  final AppDatabase database;
  final QuizQuestion? question;

  @override
  State<_QuestionDialog> createState() => _QuestionDialogState();
}

class _QuestionDialogState extends State<_QuestionDialog> {
  late final TextEditingController _prompt;
  late final List<TextEditingController> _options;
  late int _correct;
  bool _saving = false;
  String _error = '';

  @override
  void initState() {
    super.initState();
    final question = widget.question;
    _prompt = TextEditingController(text: question?.prompt ?? '');
    _options = question == null
        ? List.generate(2, (_) => TextEditingController())
        : question.options.map((option) => TextEditingController(text: option.text)).toList();
    _correct = question == null ? 0 : (question.correctOptionIndex ?? 0).clamp(0, _options.length - 1).toInt();
  }

  @override
  void dispose() {
    _prompt.dispose();
    for (final option in _options) {
      option.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_prompt.text.trim().isEmpty ||
        _options.length < 2 || _options.length > 4 ||
        _options.any((option) => option.text.trim().isEmpty)) {
      return;
    }
    setState(() {
      _saving = true;
      _error = '';
    });
    try {
      final question = widget.question;
      if (question == null) {
        await widget.database.addQuestion(
          prompt: _prompt.text,
          options: _options.map((option) => option.text).toList(),
          correctIndex: _correct,
        );
      } else {
        await widget.database.updateQuestion(
          questionId: question.id,
          prompt: _prompt.text,
          options: _options.map((option) => option.text).toList(),
          correctIndex: _correct,
        );
      }
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Não foi possível salvar: $error';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.question == null ? 'Nova pergunta' : 'Editar pergunta'),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: _prompt,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Enunciado'),
                ),
                const SizedBox(height: 16),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Alternativas — selecione a correta'),
                ),
                if (_error.isNotEmpty)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(_error, style: const TextStyle(color: Colors.red)),
                  ),
                const SizedBox(height: 8),
                RadioGroup<int>(
                  groupValue: _correct,
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _correct = value);
                    }
                  },
                  child: Column(
                    children: List.generate(
                      _options.length,
                      (index) => Row(
                        children: [
                          Radio<int>(value: index),
                          Expanded(
                            child: TextField(
                              controller: _options[index],
                              decoration: InputDecoration(
                                labelText: 'Alternativa ${index + 1}',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    TextButton.icon(
                      onPressed: _saving || _options.length <= 2 ? null : () {
                        setState(() {
                          _options.removeLast().dispose();
                          if (_correct >= _options.length) {
                            _correct = _options.length - 1;
                          }
                        });
                      },
                      icon: const Icon(Icons.remove),
                      label: const Text('Remover alternativa'),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: _saving || _options.length >= 4 ? null : () {
                        setState(() => _options.add(TextEditingController()));
                      },
                      icon: const Icon(Icons.add),
                      label: const Text('Adicionar alternativa'),
                    ),
                  ],
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text('${_options.length} de 4 alternativas'),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(widget.question == null ? 'Cadastrar pergunta' : 'Salvar alterações'),
          ),
        ],
      );
}
