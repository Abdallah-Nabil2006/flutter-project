import 'package:flutter_project/services/password_hasher.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('matches the standard SHA-256 digest for a salted password', () {
    expect(
      PasswordHasher.hashPassword('secret12', 'salt'),
      '5ab9f8b4c61f64af88a250f5678dd0c8d5e62e1b9fec56f59676023cb7e245fe',
    );
  });

  test('generates independent salts and verifies salted hashes', () {
    final firstSalt = PasswordHasher.generateSalt();
    final secondSalt = PasswordHasher.generateSalt();
    final firstHash = PasswordHasher.hashPassword('secret12', firstSalt);

    expect(firstSalt, hasLength(32));
    expect(secondSalt, isNot(firstSalt));
    expect(
      PasswordHasher.verifyPassword(
        password: 'secret12',
        salt: firstSalt,
        expectedHash: firstHash,
      ),
      isTrue,
    );
    expect(
      PasswordHasher.verifyPassword(
        password: 'wrong-password',
        salt: firstSalt,
        expectedHash: firstHash,
      ),
      isFalse,
    );
  });
}
