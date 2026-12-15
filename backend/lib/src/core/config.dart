import 'package:postgres/postgres.dart';

/// All settings come from environment variables; nothing is hardcoded.
class AppConfig {
  AppConfig({
    required this.endpoint,
    required this.sslMode,
    required this.jwtSecret,
    required this.bindAddress,
    required this.port,
    this.tlsCertPath,
    this.tlsKeyPath,
    this.poolSize = 10,
    this.accessTokenTtl = const Duration(minutes: 15),
    this.refreshTokenTtl = const Duration(days: 7),
    this.maxFailedLogins = 5,
    this.lockDuration = const Duration(minutes: 15),
    this.minPasswordLength = 8,
  });

  final Endpoint endpoint;
  final SslMode sslMode;
  final String jwtSecret;
  final String bindAddress;
  final int port;
  final String? tlsCertPath;
  final String? tlsKeyPath;
  final int poolSize;
  final Duration accessTokenTtl;
  final Duration refreshTokenTtl;
  final int maxFailedLogins;
  final Duration lockDuration;
  final int minPasswordLength;

  factory AppConfig.fromEnvironment(Map<String, String> env) {
    String required(String key) {
      final value = env[key];
      if (value == null || value.isEmpty) throw StateError('$key is not set');
      return value;
    }

    int number(String key, int fallback, {int min = 1, int max = 1 << 20}) {
      final value = env[key] == null ? fallback : int.tryParse(env[key]!);
      if (value == null || value < min || value > max) {
        throw StateError('$key must be a number from $min to $max');
      }
      return value;
    }

    final url = Uri.parse(required('DATABASE_URL'));
    if (url.scheme != 'postgresql' && url.scheme != 'postgres') {
      throw StateError('DATABASE_URL must start with postgresql://');
    }
    final database = url.pathSegments.isEmpty ? '' : url.pathSegments.first;
    if (url.host.isEmpty || database.isEmpty) {
      throw StateError('DATABASE_URL needs a host and a database name');
    }
    final colon = url.userInfo.indexOf(':');
    final user = colon < 0 ? url.userInfo : url.userInfo.substring(0, colon);
    final password = colon < 0 ? '' : url.userInfo.substring(colon + 1);

    final isLocal = const ['127.0.0.1', 'localhost', '::1'].contains(url.host);
    final sslMode = switch (url.queryParameters['sslmode']) {
      'verify-full' => SslMode.verifyFull,
      'disable' || null when isLocal => SslMode.disable,
      _ => throw StateError('A remote database requires sslmode=verify-full'),
    };

    final secret = required('JWT_SECRET');
    if (secret.length < 32) throw StateError('JWT_SECRET must be at least 32 characters');

    final bind = env['BIND_ADDRESS'] ?? '127.0.0.1';
    final cert = env['TLS_CERT'];
    final key = env['TLS_KEY'];
    if ((cert == null) != (key == null)) throw StateError('Set both TLS_CERT and TLS_KEY');
    if (cert == null && bind != '127.0.0.1' && bind != 'localhost') {
      throw StateError('Listening on the network requires TLS_CERT and TLS_KEY');
    }

    return AppConfig(
      endpoint: Endpoint(
        host: url.host,
        port: url.hasPort ? url.port : 5432,
        database: database,
        username: Uri.decodeComponent(user),
        password: Uri.decodeComponent(password),
      ),
      sslMode: sslMode,
      jwtSecret: secret,
      bindAddress: bind,
      port: number('PORT', 8443, max: 65535),
      tlsCertPath: cert,
      tlsKeyPath: key,
      poolSize: number('DB_POOL_SIZE', 10, max: 100),
      maxFailedLogins: number('MAX_FAILED_LOGINS', 5, min: 3, max: 20),
      lockDuration: Duration(minutes: number('LOCK_MINUTES', 15, max: 1440)),
    );
  }
}
