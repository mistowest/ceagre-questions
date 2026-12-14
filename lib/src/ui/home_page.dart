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
    var hiddenAdminTaps = 0;
    Future<void> openAdmin() async {
      final hasPin = await database.hasAdminPin();
      if (!context.mounted) return;
      final pinController = TextEditingController();
      final confirmController = TextEditingController();
      var error = '';
      final granted = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: Text(hasPin ? 'Acesso administrativo' : 'Configurar acesso administrativo'),
            content: SizedBox(
              width: 360,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(hasPin ? 'Informe o PIN de administrador.' : 'Crie um PIN de 6 a 12 dígitos. Ele será necessário para abrir a administração.'),
                  const SizedBox(height: 16),
                  TextField(
                    controller: pinController,
                    autofocus: true,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    maxLength: 12,
                    decoration: const InputDecoration(labelText: 'PIN', counterText: ''),
                    onSubmitted: (_) async {
                      if (!hasPin && confirmController.text != pinController.text) {
                        setDialogState(() => error = 'Os PINs não coincidem.');
                        return;
                      }
                      final valid = hasPin
                          ? await database.verifyAdminPin(pinController.text)
                          : RegExp(r'^\\d{6,12}
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1080),
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _BrandHeader(onSecretTap: () {\n                    hiddenAdminTaps++;\n                    if (hiddenAdminTaps >= 7) {\n                      hiddenAdminTaps = 0;\n                      openAdmin();\n                    }\n                  }),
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
                  Wrap(
                    spacing: 18,
                    runSpacing: 18,
                    children: [
                      _AccessCard(
                        icon: Icons.eco_outlined,
                        title: 'Participar',
                        description:
                            'Informe seu nome e responda ao questionário.',
                        action: 'Iniciar experiência',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                ParticipantPage(database: database),
                          ),
                        ),
                      ),
                      _AccessCard(
                        icon: Icons.dashboard_outlined,
                        title: 'Administração',
                        description:
                            'Gerencie perguntas e consulte os resultados.',
                        action: 'Acessar administração',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => AdminPage(database: database),
                          ),
                        ),
                      ),
                    ],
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

class _BrandHeader extends StatelessWidget {
  const _BrandHeader();

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            'assets/ceagre-logo.png',
            width: 220,
            height: 170,
            fit: BoxFit.contain,
            semanticLabel: 'Logotipo oficial do CEAGRE',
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
      );
}

class _AccessCard extends StatelessWidget {
  const _AccessCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.action,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 340,
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 30, color: AppTheme.forest),
                const SizedBox(height: 24),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(description, style: const TextStyle(color: Colors.black54)),
                const SizedBox(height: 24),
                FilledButton(onPressed: onTap, child: Text(action)),
              ],
            ),
          ),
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
  List<ParticipantResult> _results = [];

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final count = await widget.database.questionCount();
    final results = await widget.database.loadResults();
    if (!mounted) {
      return;
    }
    setState(() {
      _questionCount = count;
      _results = results;
    });
  }

  Future<void> _newQuestion() async {
    final created = await showDialog<bool>(
      context: context,
      builder: (_) => _QuestionDialog(database: widget.database),
    );
    if (created == true) {
      _refresh();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Administração'),
          actions: [
            TextButton.icon(
              onPressed: () => setState(() => _tab = 1),
              icon: const Icon(Icons.leaderboard_outlined),
              label: const Text('Resultados'),
            ),
            const SizedBox(width: 16),
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.all(28),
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
                    Text('$_questionCount perguntas cadastradas'),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: _newQuestion,
                      icon: const Icon(Icons.add),
                      label: const Text('Cadastrar pergunta'),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'As perguntas cadastradas ficam disponíveis na experiência do participante.',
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
      );
}

class _QuestionDialog extends StatefulWidget {
  const _QuestionDialog({required this.database});

  final AppDatabase database;

  @override
  State<_QuestionDialog> createState() => _QuestionDialogState();
}

class _QuestionDialogState extends State<_QuestionDialog> {
  final _prompt = TextEditingController();
  final _options = List.generate(4, (_) => TextEditingController());
  int _correct = 0;
  bool _saving = false;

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
        _options.any((option) => option.text.trim().isEmpty)) {
      return;
    }
    setState(() => _saving = true);
    await widget.database.addQuestion(
      prompt: _prompt.text,
      options: _options.map((option) => option.text).toList(),
      correctIndex: _correct,
    );
    if (mounted) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Nova pergunta'),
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
            child: const Text('Salvar pergunta'),
          ),
        ],
      );
}
).hasMatch(pinController.text);
                      if (valid && !hasPin) await database.setAdminPin(pinController.text);
                      if (dialogContext.mounted) Navigator.pop(dialogContext, valid);
                    },
                  ),
                  if (!hasPin) ...[
                    const SizedBox(height: 8),
                    TextField(
                      controller: confirmController,
                      obscureText: true,
                      keyboardType: TextInputType.number,
                      maxLength: 12,
                      decoration: const InputDecoration(labelText: 'Confirmar PIN', counterText: ''),
                    ),
                  ],
                  if (error.isNotEmpty) Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(error, style: const TextStyle(color: Colors.red)),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancelar')),
              FilledButton(
                onPressed: () async {
                  if (!hasPin && confirmController.text != pinController.text) {
                    setDialogState(() => error = 'Os PINs não coincidem.');
                    return;
                  }
                  final valid = hasPin
                      ? await database.verifyAdminPin(pinController.text)
                      : RegExp(r'^\\d{6,12}
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1080),
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _BrandHeader(),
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
                  Wrap(
                    spacing: 18,
                    runSpacing: 18,
                    children: [
                      _AccessCard(
                        icon: Icons.eco_outlined,
                        title: 'Participar',
                        description:
                            'Informe seu nome e responda ao questionário.',
                        action: 'Iniciar experiência',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                ParticipantPage(database: database),
                          ),
                        ),
                      ),
                      _AccessCard(
                        icon: Icons.dashboard_outlined,
                        title: 'Administração',
                        description:
                            'Gerencie perguntas e consulte os resultados.',
                        action: 'Acessar administração',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => AdminPage(database: database),
                          ),
                        ),
                      ),
                    ],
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

class _BrandHeader extends StatelessWidget {
  const _BrandHeader();

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            'assets/ceagre-logo.png',
            width: 220,
            height: 170,
            fit: BoxFit.contain,
            semanticLabel: 'Logotipo oficial do CEAGRE',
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
      );
}

class _AccessCard extends StatelessWidget {
  const _AccessCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.action,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 340,
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 30, color: AppTheme.forest),
                const SizedBox(height: 24),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(description, style: const TextStyle(color: Colors.black54)),
                const SizedBox(height: 24),
                FilledButton(onPressed: onTap, child: Text(action)),
              ],
            ),
          ),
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
  List<ParticipantResult> _results = [];

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final count = await widget.database.questionCount();
    final results = await widget.database.loadResults();
    if (!mounted) {
      return;
    }
    setState(() {
      _questionCount = count;
      _results = results;
    });
  }

  Future<void> _newQuestion() async {
    final created = await showDialog<bool>(
      context: context,
      builder: (_) => _QuestionDialog(database: widget.database),
    );
    if (created == true) {
      _refresh();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Administração'),
          actions: [
            TextButton.icon(
              onPressed: () => setState(() => _tab = 1),
              icon: const Icon(Icons.leaderboard_outlined),
              label: const Text('Resultados'),
            ),
            const SizedBox(width: 16),
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.all(28),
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
                    Text('$_questionCount perguntas cadastradas'),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: _newQuestion,
                      icon: const Icon(Icons.add),
                      label: const Text('Cadastrar pergunta'),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'As perguntas cadastradas ficam disponíveis na experiência do participante.',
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
      );
}

class _QuestionDialog extends StatefulWidget {
  const _QuestionDialog({required this.database});

  final AppDatabase database;

  @override
  State<_QuestionDialog> createState() => _QuestionDialogState();
}

class _QuestionDialogState extends State<_QuestionDialog> {
  final _prompt = TextEditingController();
  final _options = List.generate(4, (_) => TextEditingController());
  int _correct = 0;
  bool _saving = false;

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
        _options.any((option) => option.text.trim().isEmpty)) {
      return;
    }
    setState(() => _saving = true);
    await widget.database.addQuestion(
      prompt: _prompt.text,
      options: _options.map((option) => option.text).toList(),
      correctIndex: _correct,
    );
    if (mounted) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Nova pergunta'),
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
            child: const Text('Salvar pergunta'),
          ),
        ],
      );
}
).hasMatch(pinController.text);
                  if (valid && !hasPin) await database.setAdminPin(pinController.text);
                  if (!valid) {
                    setDialogState(() => error = hasPin ? 'PIN incorreto.' : 'Use de 6 a 12 dígitos.');
                    return;
                  }
                  if (dialogContext.mounted) Navigator.pop(dialogContext, true);
                },
                child: const Text('Continuar'),
              ),
            ],
          ),
        ),
      );
      pinController.dispose();
      confirmController.dispose();
      if (granted == true && context.mounted) {
        await Navigator.of(context).push(MaterialPageRoute(builder: (_) => AdminPage(database: database)));
      }
    }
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
                  const _BrandHeader(),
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
                  Wrap(
                    spacing: 18,
                    runSpacing: 18,
                    children: [
                      _AccessCard(
                        icon: Icons.eco_outlined,
                        title: 'Participar',
                        description:
                            'Informe seu nome e responda ao questionário.',
                        action: 'Iniciar experiência',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                ParticipantPage(database: database),
                          ),
                        ),
                      ),
                      _AccessCard(
                        icon: Icons.dashboard_outlined,
                        title: 'Administração',
                        description:
                            'Gerencie perguntas e consulte os resultados.',
                        action: 'Acessar administração',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => AdminPage(database: database),
                          ),
                        ),
                      ),
                    ],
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

class _BrandHeader extends StatelessWidget {
  const _BrandHeader();

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            'assets/ceagre-logo.png',
            width: 220,
            height: 170,
            fit: BoxFit.contain,
            semanticLabel: 'Logotipo oficial do CEAGRE',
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
      );
}

class _AccessCard extends StatelessWidget {
  const _AccessCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.action,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 340,
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 30, color: AppTheme.forest),
                const SizedBox(height: 24),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(description, style: const TextStyle(color: Colors.black54)),
                const SizedBox(height: 24),
                FilledButton(onPressed: onTap, child: Text(action)),
              ],
            ),
          ),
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
  List<ParticipantResult> _results = [];

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final count = await widget.database.questionCount();
    final results = await widget.database.loadResults();
    if (!mounted) {
      return;
    }
    setState(() {
      _questionCount = count;
      _results = results;
    });
  }

  Future<void> _newQuestion() async {
    final created = await showDialog<bool>(
      context: context,
      builder: (_) => _QuestionDialog(database: widget.database),
    );
    if (created == true) {
      _refresh();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Administração'),
          actions: [
            TextButton.icon(
              onPressed: () => setState(() => _tab = 1),
              icon: const Icon(Icons.leaderboard_outlined),
              label: const Text('Resultados'),
            ),
            const SizedBox(width: 16),
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.all(28),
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
                    Text('$_questionCount perguntas cadastradas'),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: _newQuestion,
                      icon: const Icon(Icons.add),
                      label: const Text('Cadastrar pergunta'),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'As perguntas cadastradas ficam disponíveis na experiência do participante.',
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
      );
}

class _QuestionDialog extends StatefulWidget {
  const _QuestionDialog({required this.database});

  final AppDatabase database;

  @override
  State<_QuestionDialog> createState() => _QuestionDialogState();
}

class _QuestionDialogState extends State<_QuestionDialog> {
  final _prompt = TextEditingController();
  final _options = List.generate(4, (_) => TextEditingController());
  int _correct = 0;
  bool _saving = false;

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
        _options.any((option) => option.text.trim().isEmpty)) {
      return;
    }
    setState(() => _saving = true);
    await widget.database.addQuestion(
      prompt: _prompt.text,
      options: _options.map((option) => option.text).toList(),
      correctIndex: _correct,
    );
    if (mounted) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Nova pergunta'),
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
            child: const Text('Salvar pergunta'),
          ),
        ],
      );
}
