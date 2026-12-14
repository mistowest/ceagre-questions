import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  throw UnimplementedError('AppDatabase não foi inicializado.');
});

class QuestionOption {
  const QuestionOption({required this.id, required this.text});

  final int id;
  final String text;
}

class QuizQuestion {
  const QuizQuestion({
    required this.id,
    required this.prompt,
    required this.options,
    this.correctOptionIndex,
  });

  final int id;
  final String prompt;
  final List<QuestionOption> options;
  final int? correctOptionIndex;
}

class ParticipantResult {
  const ParticipantResult({
    required this.name,
    required this.correctAnswers,
    required this.totalQuestions,
    required this.finishedAt,
  });

  final String name;
  final int correctAnswers;
  final int totalQuestions;
  final DateTime finishedAt;
}

class AppDatabase {
  AppDatabase._(this._db);

  final Database _db;

  static Future<AppDatabase> open() async {
    final directory = await getApplicationSupportDirectory();
    final database = await openDatabase(
      p.join(directory.path, 'ceagre_questions.sqlite3'),
      version: 2,
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT NOT NULL)');
        }
      },
      onCreate: (db, version) async {
        await db.execute('CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT NOT NULL)');
        await db.execute(
          'CREATE TABLE questionnaires (id INTEGER PRIMARY KEY AUTOINCREMENT, title TEXT NOT NULL, is_active INTEGER NOT NULL DEFAULT 1)',
        );
        await db.execute(
          'CREATE TABLE questions (id INTEGER PRIMARY KEY AUTOINCREMENT, questionnaire_id INTEGER NOT NULL, prompt TEXT NOT NULL, position INTEGER NOT NULL DEFAULT 0, FOREIGN KEY (questionnaire_id) REFERENCES questionnaires(id))',
        );
        await db.execute(
          'CREATE TABLE options (id INTEGER PRIMARY KEY AUTOINCREMENT, question_id INTEGER NOT NULL, label TEXT NOT NULL, is_correct INTEGER NOT NULL DEFAULT 0, FOREIGN KEY (question_id) REFERENCES questions(id))',
        );
        await db.execute(
          'CREATE TABLE participants (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, created_at TEXT NOT NULL)',
        );
        await db.execute(
          'CREATE TABLE sessions (id INTEGER PRIMARY KEY AUTOINCREMENT, participant_id INTEGER NOT NULL, questionnaire_id INTEGER NOT NULL, started_at TEXT NOT NULL, finished_at TEXT, FOREIGN KEY (participant_id) REFERENCES participants(id), FOREIGN KEY (questionnaire_id) REFERENCES questionnaires(id))',
        );
        await db.execute(
          'CREATE TABLE answers (id INTEGER PRIMARY KEY AUTOINCREMENT, session_id INTEGER NOT NULL, question_id INTEGER NOT NULL, option_id INTEGER NOT NULL, FOREIGN KEY (session_id) REFERENCES sessions(id), FOREIGN KEY (question_id) REFERENCES questions(id), FOREIGN KEY (option_id) REFERENCES options(id))',
        );
        await db.insert('questionnaires', {
          'title': 'Conhecimento CEAGRE',
          'is_active': 1,
        });
      },
    );
    await database.execute('PRAGMA foreign_keys = ON');
    return AppDatabase._(database);
  }

  Future<List<QuizQuestion>> loadQuestions({bool includeCorrectAnswer = false}) async {
    final quizzes = await _db.query('questionnaires', columns: ['id'], where: 'is_active = 1', limit: 1);
    if (quizzes.isEmpty) {
      return [];
    }
    final rows = await _db.query('questions', where: 'questionnaire_id = ?', whereArgs: [quizzes.first['id']], orderBy: 'position ASC, id ASC');
    final questions = <QuizQuestion>[];
    for (final row in rows) {
      final options = await _db.query(
        'options',
        where: 'question_id = ?',
        whereArgs: [row['id']],
        orderBy: 'id ASC',
      );
      questions.add(QuizQuestion(
        id: row['id'] as int,
        prompt: row['prompt'] as String,
        options: options
            .map((option) => QuestionOption(
                  id: option['id'] as int,
                  text: option['label'] as String,
                ))
            .toList(),
        correctOptionIndex: includeCorrectAnswer
            ? options.indexWhere((option) => option['is_correct'] == 1)
            : null,
      ));
    }
    return questions;
  }

  Future<void> addQuestion({
    required String prompt,
    required List<String> options,
    required int correctIndex,
  }) async {
    await _db.transaction((txn) async {
      final quizzes = await txn.query(
        'questionnaires',
        where: 'is_active = 1',
        limit: 1,
      );
      if (quizzes.isEmpty) {
        throw StateError('Nenhum questionário ativo foi encontrado.');
      }
      final current = await txn.query(
        'questions',
        where: 'questionnaire_id = ?',
        whereArgs: [quizzes.first['id']],
      );
      if (current.length >= 4) {
        throw StateError('O questionário pode ter no máximo 4 perguntas.');
      }
      final questionId = await txn.insert('questions', {
        'questionnaire_id': quizzes.first['id'],
        'prompt': prompt.trim(),
        'position': DateTime.now().microsecondsSinceEpoch,
      });
      for (var i = 0; i < options.length; i++) {
        await txn.insert('options', {
          'question_id': questionId,
          'label': options[i].trim(),
          'is_correct': i == correctIndex ? 1 : 0,
        });
      }
    });
  }


  Future<int> _cloneActiveQuestionnaire(Transaction txn) async {
    final quizzes = await txn.query(
      'questionnaires',
      where: 'is_active = 1',
      limit: 1,
    );
    if (quizzes.isEmpty) {
      throw StateError('Nenhum questionário ativo foi encontrado.');
    }
    final oldQuizId = quizzes.first['id'] as int;
    final newQuizId = await txn.insert('questionnaires', {
      'title': quizzes.first['title'],
      'is_active': 1,
    });
    await txn.update(
      'questionnaires',
      {'is_active': 0},
      where: 'id = ?',
      whereArgs: [oldQuizId],
    );
    final questions = await txn.query(
      'questions',
      where: 'questionnaire_id = ?',
      whereArgs: [oldQuizId],
      orderBy: 'position ASC, id ASC',
    );
    for (final question in questions) {
      final newQuestionId = await txn.insert('questions', {
        'questionnaire_id': newQuizId,
        'prompt': question['prompt'],
        'position': question['position'],
      });
      final options = await txn.query(
        'options',
        where: 'question_id = ?',
        whereArgs: [question['id']],
        orderBy: 'id ASC',
      );
      for (final option in options) {
        await txn.insert('options', {
          'question_id': newQuestionId,
          'label': option['label'],
          'is_correct': option['is_correct'],
        });
      }
    }
    return newQuizId;
  }

  Future<void> updateQuestion({
    required int questionId,
    required String prompt,
    required List<String> options,
    required int correctIndex,
  }) async {
    await _db.transaction((txn) async {
      final active = await txn.query(
        'questionnaires',
        columns: ['id'],
        where: 'is_active = 1',
        limit: 1,
      );
      if (active.isEmpty) {
        throw StateError('Nenhum questionário ativo foi encontrado.');
      }
      final original = await txn.query(
        'questions',
        columns: ['position'],
        where: 'id = ? AND questionnaire_id = ?',
        whereArgs: [questionId, active.first['id']],
        limit: 1,
      );
      if (original.isEmpty) {
        throw StateError('A pergunta selecionada não pertence ao questionário ativo.');
      }
      final newQuizId = await _cloneActiveQuestionnaire(txn);
      final cloned = await txn.query(
        'questions',
        columns: ['id'],
        where: 'questionnaire_id = ? AND position = ?',
        whereArgs: [newQuizId, original.first['position']],
        limit: 1,
      );
      if (cloned.isEmpty) {
        throw StateError('Não foi possível localizar a versão editável da pergunta.');
      }
      final newQuestionId = cloned.first['id'] as int;
      await txn.update(
        'questions',
        {'prompt': prompt.trim()},
        where: 'id = ?',
        whereArgs: [newQuestionId],
      );
      await txn.delete('options', where: 'question_id = ?', whereArgs: [newQuestionId]);
      for (var i = 0; i < options.length; i++) {
        await txn.insert('options', {
          'question_id': newQuestionId,
          'label': options[i].trim(),
          'is_correct': i == correctIndex ? 1 : 0,
        });
      }
    });
  }

  Future<void> deleteQuestion(int questionId) async {
    await _db.transaction((txn) async {
      final quizzes = await txn.query(
        'questionnaires',
        columns: ['id'],
        where: 'is_active = 1',
        limit: 1,
      );
      if (quizzes.isEmpty) {
        throw StateError('Nenhum questionário ativo foi encontrado.');
      }
      final count = await txn.query(
        'questions',
        columns: ['id'],
        where: 'questionnaire_id = ?',
        whereArgs: [quizzes.first['id']],
      );
      if (count.length <= 2) {
        throw StateError('O questionário precisa manter pelo menos 2 perguntas.');
      }
      final original = await txn.query(
        'questions',
        columns: ['position'],
        where: 'id = ? AND questionnaire_id = ?',
        whereArgs: [questionId, quizzes.first['id']],
        limit: 1,
      );
      if (original.isEmpty) {
        throw StateError('A pergunta selecionada não pertence ao questionário ativo.');
      }
      final newQuizId = await _cloneActiveQuestionnaire(txn);
      final cloned = await txn.query(
        'questions',
        columns: ['id'],
        where: 'questionnaire_id = ? AND position = ?',
        whereArgs: [newQuizId, original.first['position']],
        limit: 1,
      );
      if (cloned.isEmpty) {
        throw StateError('Não foi possível localizar a pergunta para remoção.');
      }
      final newQuestionId = cloned.first['id'] as int;
      await txn.delete('options', where: 'question_id = ?', whereArgs: [newQuestionId]);
      await txn.delete('questions', where: 'id = ?', whereArgs: [newQuestionId]);
    });
  }

  Future<String> exportQuestionsJson() async {
    final quizzes = await _db.query('questionnaires', where: 'is_active = 1', limit: 1);
    if (quizzes.isEmpty) {
      throw StateError('Nenhum questionário ativo foi encontrado.');
    }
    final quiz = quizzes.first;
    final rows = await _db.query('questions', where: 'questionnaire_id = ?', whereArgs: [quiz['id']], orderBy: 'position ASC, id ASC');
    final questions = <Map<String, Object?>>[];
    for (final row in rows) {
      final options = await _db.query('options', where: 'question_id = ?', whereArgs: [row['id']], orderBy: 'id ASC');
      questions.add({
        'prompt': row['prompt'],
        'options': options.map((option) => {
          'text': option['label'],
          'isCorrect': option['is_correct'] == 1,
        }).toList(),
      });
    }
    return const JsonEncoder.withIndent('  ').convert({
      'format': 'ceagre-questions',
      'schemaVersion': 1,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'questionnaire': {'title': quiz['title'], 'questions': questions},
    });
  }

  Future<int> importQuestionsJson(String source, {required bool replaceActiveQuestionnaire}) async {
    final Object? decoded;
    try {
      decoded = jsonDecode(source);
    } on FormatException {
      throw const FormatException('O arquivo não contém um JSON válido.');
    }
    if (decoded is! Map<String, dynamic> || decoded['format'] != 'ceagre-questions' || decoded['schemaVersion'] != 1) {
      throw const FormatException('Formato não reconhecido ou versão incompatível.');
    }
    final questionnaire = decoded['questionnaire'];
    if (questionnaire is! Map<String, dynamic>) {
      throw const FormatException('O arquivo não contém um questionário válido.');
    }
    final title = questionnaire['title'];
    final rawQuestions = questionnaire['questions'];
    if (title is! String || title.trim().isEmpty || rawQuestions is! List || rawQuestions.length < 2 || rawQuestions.length > 4) {
      throw const FormatException('O questionário precisa ter título e entre 2 e 4 perguntas.');
    }
    final parsed = <Map<String, Object?>>[];
    for (var index = 0; index < rawQuestions.length; index++) {
      final item = rawQuestions[index];
      if (item is! Map<String, dynamic>) {
        throw FormatException('Pergunta ${index + 1}: estrutura inválida.');
      }
      final prompt = item['prompt'];
      final rawOptions = item['options'];
      if (prompt is! String || prompt.trim().isEmpty || rawOptions is! List || rawOptions.length < 2 || rawOptions.length > 8) {
        throw FormatException('Pergunta ${index + 1}: enunciado ou quantidade de alternativas inválida.');
      }
      final options = <Map<String, Object?>>[];
      var correctCount = 0;
      for (final rawOption in rawOptions) {
        if (rawOption is! Map<String, dynamic> || rawOption['text'] is! String ||
            (rawOption['text'] as String).trim().isEmpty || rawOption['isCorrect'] is! bool) {
          throw FormatException('Pergunta ${index + 1}: alternativa inválida.');
        }
        final correct = rawOption['isCorrect'] as bool;
        if (correct) {
          correctCount++;
        }
        options.add({'text': (rawOption['text'] as String).trim(), 'isCorrect': correct});
      }
      if (correctCount != 1) {
        throw FormatException('Pergunta ${index + 1}: deve existir exatamente uma alternativa correta.');
      }
      parsed.add({'prompt': prompt.trim(), 'options': options});
    }
    await _db.transaction((txn) async {
      if (!replaceActiveQuestionnaire) {
        final active = await txn.query(
          'questionnaires',
          columns: ['id'],
          where: 'is_active = 1',
          limit: 1,
        );
        if (active.isNotEmpty) {
          final current = await txn.query(
            'questions',
            columns: ['id'],
            where: 'questionnaire_id = ?',
            whereArgs: [active.first['id']],
          );
          if (current.length + parsed.length > 4) {
            throw const FormatException('A importação ultrapassa o limite de 4 perguntas.');
          }
        }
      }
      late final int quizId;
      if (replaceActiveQuestionnaire) {
        await txn.update('questionnaires', {'is_active': 0});
        quizId = await txn.insert('questionnaires', {'title': title.trim(), 'is_active': 1});
      } else {
        final quizzes = await txn.query('questionnaires', where: 'is_active = 1', limit: 1);
        quizId = quizzes.isEmpty
            ? await txn.insert('questionnaires', {'title': title.trim(), 'is_active': 1})
            : quizzes.first['id'] as int;
      }
      final existing = await txn.query('questions', columns: ['position'], where: 'questionnaire_id = ?', whereArgs: [quizId], orderBy: 'position DESC', limit: 1);
      var position = existing.isEmpty ? 0 : ((existing.first['position'] as int?) ?? 0) + 1;
      for (final question in parsed) {
        final id = await txn.insert('questions', {'questionnaire_id': quizId, 'prompt': question['prompt'], 'position': position++});
        for (final option in question['options'] as List<Map<String, Object?>>) {
          await txn.insert('options', {'question_id': id, 'label': option['text'], 'is_correct': option['isCorrect'] == true ? 1 : 0});
        }
      }
    });
    return parsed.length;
  }

  Future<void> finishAttempt({
    required String participantName,
    required Map<int, int> answers,
  }) async {
    await _db.transaction((txn) async {
      final quizzes = await txn.query(
        'questionnaires',
        where: 'is_active = 1',
        limit: 1,
      );
      if (quizzes.isEmpty) {
        throw StateError('Nenhum questionário ativo foi encontrado.');
      }
      final activeQuestions = await txn.query(
        'questions',
        columns: ['id'],
        where: 'questionnaire_id = ?',
        whereArgs: [quizzes.first['id']],
      );
      if (activeQuestions.length < 2 || activeQuestions.length > 4) {
        throw StateError('O questionário precisa ter entre 2 e 4 perguntas para iniciar uma participação.');
      }
      final now = DateTime.now().toIso8601String();
      final participantId = await txn.insert('participants', {
        'name': participantName.trim(),
        'created_at': now,
      });
      final sessionId = await txn.insert('sessions', {
        'participant_id': participantId,
        'questionnaire_id': quizzes.first['id'],
        'started_at': now,
        'finished_at': now,
      });
      for (final entry in answers.entries) {
        await txn.insert('answers', {
          'session_id': sessionId,
          'question_id': entry.key,
          'option_id': entry.value,
        });
      }
    });
  }

  Future<List<ParticipantResult>> loadResults() async {
    final rows = await _db.rawQuery('''
      SELECT p.name, s.finished_at,
             COUNT(a.id) AS total_questions,
             SUM(CASE WHEN o.is_correct = 1 THEN 1 ELSE 0 END) AS correct_answers
      FROM sessions s
      JOIN participants p ON p.id = s.participant_id
      LEFT JOIN answers a ON a.session_id = s.id
      LEFT JOIN options o ON o.id = a.option_id
      WHERE s.finished_at IS NOT NULL
      GROUP BY s.id
      ORDER BY correct_answers DESC, s.finished_at ASC
    ''');
    return rows
        .map((row) => ParticipantResult(
              name: row['name'] as String,
              correctAnswers: (row['correct_answers'] as int?) ?? 0,
              totalQuestions: (row['total_questions'] as int?) ?? 0,
              finishedAt: DateTime.parse(row['finished_at'] as String),
            ))
        .toList();
  }

  Future<int> questionCount() async {
    final rows = await _db.rawQuery('SELECT COUNT(*) AS total FROM questions q JOIN questionnaires qn ON qn.id = q.questionnaire_id WHERE qn.is_active = 1');
    if (rows.isEmpty) {
      return 0;
    }
    return (rows.first['total'] as int?) ?? 0;
  }


  static const _pinIterations = 120000;

  Future<bool> hasAdminPin() async {
    final rows = await _db.query(
      'settings',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: ['admin_pin'],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<void> setAdminPin(String pin) async {
    if (!RegExp(r'^[0-9]{6,12}$').hasMatch(pin)) {
      throw ArgumentError('O PIN deve conter de 6 a 12 dígitos.');
    }
    final random = Random.secure();
    final salt = List<int>.generate(16, (_) => random.nextInt(256));
    final derived = _derivePin(pin, salt);
    await _db.insert(
      'settings',
      {'key': 'admin_pin', 'value': '${base64Encode(salt)}:${base64Encode(derived)}'},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<bool> verifyAdminPin(String pin) async {
    final rows = await _db.query(
      'settings',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: ['admin_pin'],
      limit: 1,
    );
    if (rows.isEmpty) {
      return false;
    }
    final parts = (rows.first['value'] as String).split(':');
    if (parts.length != 2) {
      return false;
    }
    final salt = base64Decode(parts[0]);
    final expected = base64Decode(parts[1]);
    final actual = _derivePin(pin, salt);
    if (actual.length != expected.length) {
      return false;
    }
    var difference = 0;
    for (var i = 0; i < actual.length; i++) {
      difference |= actual[i] ^ expected[i];
    }
    return difference == 0;
  }

  List<int> _derivePin(String pin, List<int> salt) {
    final hmac = Hmac(sha256, utf8.encode(pin));
    final block = <int>[...salt, 0, 0, 0, 1];
    var u = hmac.convert(block).bytes;
    final result = List<int>.from(u);
    for (var iteration = 1; iteration < _pinIterations; iteration++) {
      u = hmac.convert(u).bytes;
      for (var i = 0; i < result.length; i++) {
        result[i] ^= u[i];
      }
    }
    return result;
  }

  Future<void> close() => _db.close();
}
