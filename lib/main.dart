import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'src/data/app_database.dart';
import 'src/ui/app_theme.dart';
import 'src/ui/home_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  final database = await AppDatabase.open();
  runApp(ProviderScope(
    overrides: [databaseProvider.overrideWithValue(database)],
    child: const CeagreQuestionsApp(),
  ));
}

class CeagreQuestionsApp extends StatelessWidget {
  const CeagreQuestionsApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'CEAGRE Questions',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const HomePage(),
      );
}
