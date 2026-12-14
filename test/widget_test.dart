import 'package:ceagre_questions/src/domain/validation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('isValidParticipantName', () {
    test('accepts a non-empty name', () {
      expect(isValidParticipantName('Maria Silva'), isTrue);
    });

    test('rejects an empty or whitespace-only name', () {
      expect(isValidParticipantName(''), isFalse);
      expect(isValidParticipantName('   '), isFalse);
    });
  });
}
