import 'package:ceagre_questions/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('o aplicativo possui seu widget raiz', () {
    expect(const CeagreQuestionsApp(), isA<CeagreQuestionsApp>());
  });
}
