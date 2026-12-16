import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

class PasswordHasher {
  const PasswordHasher._();

  static const int _mask = 0xffffffff;
  static final Random _secureRandom = Random.secure();

  static String generateSalt({int byteLength = 16}) {
    return List<String>.generate(
      byteLength,
      (_) => _secureRandom.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }

  static String hashPassword(String password, String salt) {
    return _sha256Hex(utf8.encode('$salt:$password'));
  }

  static bool verifyPassword({
    required String password,
    required String salt,
    required String expectedHash,
  }) {
    final actualHash = hashPassword(password, salt);
    if (actualHash.length != expectedHash.length) return false;

    var difference = 0;
    for (var index = 0; index < actualHash.length; index++) {
      difference |= actualHash.codeUnitAt(index) ^ expectedHash.codeUnitAt(index);
    }
    return difference == 0;
  }

  static String _sha256Hex(List<int> message) {
    final bytes = List<int>.from(message);
    final bitLength = bytes.length * 8;
    bytes.add(0x80);
    while (bytes.length % 64 != 56) {
      bytes.add(0);
    }
    for (var shift = 56; shift >= 0; shift -= 8) {
      bytes.add((bitLength >> shift) & 0xff);
    }

    final hash = <int>[
      0x6a09e667,
      0xbb67ae85,
      0x3c6ef372,
      0xa54ff53a,
      0x510e527f,
      0x9b05688c,
      0x1f83d9ab,
      0x5be0cd19,
    ];

    for (var blockOffset = 0; blockOffset < bytes.length; blockOffset += 64) {
      final words = Uint32List(64);
      for (var index = 0; index < 16; index++) {
        final offset = blockOffset + index * 4;
        words[index] = (bytes[offset] << 24) |
            (bytes[offset + 1] << 16) |
            (bytes[offset + 2] << 8) |
            bytes[offset + 3];
      }

      for (var index = 16; index < 64; index++) {
        final previous15 = words[index - 15];
        final previous2 = words[index - 2];
        final sigma0 = _rotateRight(previous15, 7) ^
            _rotateRight(previous15, 18) ^
            (previous15 >>> 3);
        final sigma1 = _rotateRight(previous2, 17) ^
            _rotateRight(previous2, 19) ^
            (previous2 >>> 10);
        words[index] = (words[index - 16] +
                sigma0 +
                words[index - 7] +
                sigma1) &
            _mask;
      }

      var a = hash[0];
      var b = hash[1];
      var c = hash[2];
      var d = hash[3];
      var e = hash[4];
      var f = hash[5];
      var g = hash[6];
      var h = hash[7];

      for (var index = 0; index < 64; index++) {
        final sum1 =
            _rotateRight(e, 6) ^ _rotateRight(e, 11) ^ _rotateRight(e, 25);
        final choose = (e & f) ^ ((~e) & g);
        final temporary1 =
            (h + sum1 + choose + _roundConstants[index] + words[index]) &
                _mask;
        final sum0 =
            _rotateRight(a, 2) ^ _rotateRight(a, 13) ^ _rotateRight(a, 22);
        final majority = (a & b) ^ (a & c) ^ (b & c);
        final temporary2 = (sum0 + majority) & _mask;

        h = g;
        g = f;
        f = e;
        e = (d + temporary1) & _mask;
        d = c;
        c = b;
        b = a;
        a = (temporary1 + temporary2) & _mask;
      }

      hash[0] = (hash[0] + a) & _mask;
      hash[1] = (hash[1] + b) & _mask;
      hash[2] = (hash[2] + c) & _mask;
      hash[3] = (hash[3] + d) & _mask;
      hash[4] = (hash[4] + e) & _mask;
      hash[5] = (hash[5] + f) & _mask;
      hash[6] = (hash[6] + g) & _mask;
      hash[7] = (hash[7] + h) & _mask;
    }

    return hash.map((word) => word.toRadixString(16).padLeft(8, '0')).join();
  }

  static int _rotateRight(int value, int shift) {
    return ((value >>> shift) | (value << (32 - shift))) & _mask;
  }

  static const List<int> _roundConstants = [
    0x428a2f98,
    0x71374491,
    0xb5c0fbcf,
    0xe9b5dba5,
    0x3956c25b,
    0x59f111f1,
    0x923f82a4,
    0xab1c5ed5,
    0xd807aa98,
    0x12835b01,
    0x243185be,
    0x550c7dc3,
    0x72be5d74,
    0x80deb1fe,
    0x9bdc06a7,
    0xc19bf174,
    0xe49b69c1,
    0xefbe4786,
    0x0fc19dc6,
    0x240ca1cc,
    0x2de92c6f,
    0x4a7484aa,
    0x5cb0a9dc,
    0x76f988da,
    0x983e5152,
    0xa831c66d,
    0xb00327c8,
    0xbf597fc7,
    0xc6e00bf3,
    0xd5a79147,
    0x06ca6351,
    0x14292967,
    0x27b70a85,
    0x2e1b2138,
    0x4d2c6dfc,
    0x53380d13,
    0x650a7354,
    0x766a0abb,
    0x81c2c92e,
    0x92722c85,
    0xa2bfe8a1,
    0xa81a664b,
    0xc24b8b70,
    0xc76c51a3,
    0xd192e819,
    0xd6990624,
    0xf40e3585,
    0x106aa070,
    0x19a4c116,
    0x1e376c08,
    0x2748774c,
    0x34b0bcb5,
    0x391c0cb3,
    0x4ed8aa4a,
    0x5b9cca4f,
    0x682e6ff3,
    0x748f82ee,
    0x78a5636f,
    0x84c87814,
    0x8cc70208,
    0x90befffa,
    0xa4506ceb,
    0xbef9a3f7,
    0xc67178f2,
  ];
}
