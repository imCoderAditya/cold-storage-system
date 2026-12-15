import 'package:postgres/postgres.dart';

import 'config.dart';

Pool<void> openPool(AppConfig config) => Pool<void>.withEndpoints(
      [config.endpoint],
      settings: PoolSettings(
        maxConnectionCount: config.poolSize,
        sslMode: config.sslMode,
        connectTimeout: const Duration(seconds: 5),
        queryTimeout: const Duration(seconds: 30),
      ),
    );

/// Runs a parameterized statement and returns each row as a map.
/// Values are only ever passed as parameters, never concatenated into SQL.
Future<List<Map<String, dynamic>>> query(
  Session session,
  String sql, [
  Map<String, dynamic> parameters = const {},
]) async {
  final result = await session.execute(Sql.named(sql), parameters: parameters);
  return [for (final row in result) row.toColumnMap()];
}
