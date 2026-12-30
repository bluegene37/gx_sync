// Gene - Dec, 30, 2026: salted SHA-256 floor PIN hashing and constant-time verification
import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

class PinHasher {
  PinHasher._();

  static final _pinFormat = RegExp(r'^\d{4,8}$');

  static bool isValidPinFormat(String pin) => _pinFormat.hasMatch(pin);

  static String generateSalt({Random? random}) {
    final rng = random ?? Random.secure();
    final buf = StringBuffer();
    for (var i = 0; i < 16; i++) {
      buf.write(rng.nextInt(256).toRadixString(16).padLeft(2, '0'));
    }
    return buf.toString();
  }

  static String hashPin({required String pin, required String salt}) {
    final bytes = utf8.encode('$salt:$pin');
    return sha256.convert(bytes).toString();
  }

  static bool verifyPin({
    required String pin,
    required String salt,
    required String expectedHash,
  }) {
    final actual = hashPin(pin: pin, salt: salt);
    final expected = expectedHash.trim().toLowerCase();
    if (actual.length != expected.length) return false;
    var diff = 0;
    for (var i = 0; i < actual.length; i++) {
      diff |= actual.codeUnitAt(i) ^ expected.codeUnitAt(i);
    }
    return diff == 0;
  }
}
