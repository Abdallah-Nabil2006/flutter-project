import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_project/utils/validators.dart';

void main() {
  group('validateProfileName', () {
    test('returns error when value is null', () {
      expect(validateProfileName(null), isNotNull);
    });

    test('returns error when value is empty', () {
      expect(validateProfileName(''), isNotNull);
    });

    test('returns error when value contains only spaces', () {
      expect(validateProfileName('   '), isNotNull);
    });

    test('returns null when value is valid', () {
      expect(validateProfileName('Mohamed'), isNull);
    });
  });

  group('validateSearchQuery', () {
    test('returns null when value is null', () {
      expect(validateSearchQuery(null), isNull);
    });

    test('returns null when value is empty', () {
      expect(validateSearchQuery(''), isNull);
    });

    test('returns null when value contains only spaces', () {
      expect(validateSearchQuery('   '), isNull);
    });

    test('returns null when value is valid', () {
      expect(validateSearchQuery('laptop'), isNull);
    });

    test('returns error when value exceeds 100 characters', () {
      final longQuery = 'a' * 101;
      expect(validateSearchQuery(longQuery), isNotNull);
    });
  });
}
