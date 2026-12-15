import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

/// Argon2id in the standard PHC string format.
class PasswordHasher {
  PasswordHasher({this.memoryKib = 19456, this.iterations = 2, this.parallelism = 1});

  final int memoryKib;
  final int iterations;
  final int parallelism;
  final _random = Random.secure();

  static final _format = RegExp(
      r'^\$argon2id\$v=19\$m=(\d+),t=(\d+),p=(\d+)\$([A-Za-z0-9+/]+)\$([A-Za-z0-9+/]+)$');

  Future<String> hash(String password) async {
    final salt = List<int>.generate(16, (_) => _random.nextInt(256));
    final digest = await _derive(password, salt, memoryKib, iterations, parallelism, 32);
    return '\$argon2id\$v=19\$m=$memoryKib,t=$iterations,p=$parallelism'
        '\$${_encode(salt)}\$${_encode(digest)}';
  }

  Future<bool> verify(String password, String encoded) async {
    final match = _format.firstMatch(encoded);
    if (match == null) return false;
    final expected = _decode(match[5]!);
    final actual = await _derive(password, _decode(match[4]!), int.parse(match[1]!),
        int.parse(match[2]!), int.parse(match[3]!), expected.length);
    var difference = expected.length ^ actual.length;
    for (var i = 0; i < expected.length && i < actual.length; i++) {
      difference |= expected[i] ^ actual[i];
    }
    return difference == 0;
  }

  Future<List<int>> _derive(String password, List<int> salt, int memory, int iterations,
      int parallelism, int length) async {
    final algorithm = Argon2id(
        memory: memory, iterations: iterations, parallelism: parallelism, hashLength: length);
    final key =
        await algorithm.deriveKey(secretKey: SecretKey(utf8.encode(password)), nonce: salt);
    return key.extractBytes();
  }

  String _encode(List<int> bytes) => base64.encode(bytes).replaceAll('=', '');
  List<int> _decode(String value) => base64.decode(base64.normalize(value));
}
