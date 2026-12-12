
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

    test('returns null for valid profile name', () {
      expect(validateProfileName('Mohamed'), isNull);
    });
  });

  group('validateSearchQuery', () {
    test('returns error when value is null', () {
      expect(validateSearchQuery(null), isNotNull);
    });

    test('returns error when value is empty', () {
      expect(validateSearchQuery(''), isNotNull);
    });

    test('returns error when value contains only spaces', () {
      expect(validateSearchQuery('   '), isNotNull);
    });

    test('returns null for valid search query', () {
      expect(validateSearchQuery('Laptop'), isNull);
    });
  });
}
