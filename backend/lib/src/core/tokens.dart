import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';

import 'errors.dart';

class TokenService {
  TokenService(this._secret, this.accessTtl);

  final String _secret;
  final Duration accessTtl;
  final _random = Random.secure();

  String accessToken(String userId, String sessionId) =>
      JWT({'sub': userId, 'sid': sessionId}, issuer: 'cold-storage')
          .sign(SecretKey(_secret), expiresIn: accessTtl);

  ({String userId, String sessionId}) verify(String token) {
    try {
      final jwt = JWT.verify(token, SecretKey(_secret), issuer: 'cold-storage');
      final payload = jwt.payload as Map<String, dynamic>;
      return (userId: payload['sub'] as String, sessionId: payload['sid'] as String);
    } on JWTException {
      throw ApiError.unauthorized();
    }
  }

  String newRefreshToken() =>
      base64Url.encode(List<int>.generate(32, (_) => _random.nextInt(256)));

  /// Only this digest is stored in the database.
  String digest(String refreshToken) => sha256.convert(utf8.encode(refreshToken)).toString();
}
