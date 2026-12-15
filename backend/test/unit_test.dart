import 'package:cold_storage_backend/src/core/config.dart';
import 'package:cold_storage_backend/src/core/errors.dart';
import 'package:cold_storage_backend/src/core/password.dart';
import 'package:cold_storage_backend/src/core/rate_limiter.dart';
import 'package:cold_storage_backend/src/core/tokens.dart';
import 'package:test/test.dart';

const _secret = 'test-secret-test-secret-test-secret';

void main() {
  group('Argon2id', () {
    // Produced by the reference C implementation (argon2-cffi).
    const reference = r'$argon2id$v=19$m=19456,t=2,p=1$MDEyMzQ1Njc4OWFiY2RlZg$HixLKnDDi8yALkzxJ397N556hZ9zgzkGFNUzkzIKTZ4';

    test('verifies a hash from the reference implementation', () async {
      expect(await PasswordHasher().verify('Correct-Horse-9', reference), isTrue);
      expect(await PasswordHasher().verify('correct-horse-9', reference), isFalse);
    });

    test('salts every hash and rejects malformed input', () async {
      final hasher = PasswordHasher(memoryKib: 256, iterations: 1);
      final a = await hasher.hash('password-1');
      expect(a, isNot(await hasher.hash('password-1')));
      expect(await hasher.verify('password-1', a), isTrue);
      expect(await hasher.verify('password-1', 'plain text'), isFalse);
    });
  });

  group('tokens', () {
    test('accepts its own token and rejects others', () {
      final service = TokenService(_secret, const Duration(minutes: 1));
      final token = service.accessToken('user', 'session');
      expect(service.verify(token).userId, 'user');
      expect(() => TokenService('$_secret-x', const Duration(minutes: 1)).verify(token),
          throwsA(isA<ApiError>()));
    });

    test('rejects an expired token', () {
      final service = TokenService(_secret, const Duration(seconds: -5));
      expect(() => service.verify(service.accessToken('u', 's')), throwsA(isA<ApiError>()));
    });
  });

  test('rate limiter resets after its window', () {
    var now = DateTime(2026);
    final limiter = RateLimiter(limit: 2, window: const Duration(minutes: 1), clock: () => now);
    expect([limiter.allow('a'), limiter.allow('a'), limiter.allow('a')], [true, true, false]);
    now = now.add(const Duration(minutes: 1));
    expect(limiter.allow('a'), isTrue);
  });

  group('configuration', () {
    Map<String, String> env([Map<String, String> extra = const {}]) => {
          'DATABASE_URL': 'postgresql://app:p%40ss@127.0.0.1:5432/cold_storage',
          'JWT_SECRET': _secret,
          ...extra,
        };

    test('reads the connection string', () {
      final config = AppConfig.fromEnvironment(env());
      expect(config.endpoint.password, 'p@ss');
      expect(config.endpoint.database, 'cold_storage');
    });

    test('refuses unsafe settings', () {
      for (final bad in [
        {'JWT_SECRET': 'short'},
        {'DATABASE_URL': 'postgresql://a:b@cloud.example/cold_storage'},
        {'BIND_ADDRESS': '0.0.0.0'},
      ]) {
        expect(() => AppConfig.fromEnvironment(env(bad)), throwsStateError, reason: '$bad');
      }
    });
  });
}
