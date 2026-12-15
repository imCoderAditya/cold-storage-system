// First-run setup: creates the first Owner. Refuses to run once an Owner exists.
// Environment: DATABASE_URL, JWT_SECRET, OWNER_USERNAME, OWNER_NAME, OWNER_PASSWORD
import 'dart:io';

import 'package:cold_storage_backend/src/core/config.dart';
import 'package:cold_storage_backend/src/core/database.dart';
import 'package:cold_storage_backend/src/core/password.dart';
import 'package:cold_storage_backend/src/features/users/first_owner.dart';

Future<void> main() async {
  final env = Platform.environment;
  final config = AppConfig.fromEnvironment(env);
  final pool = openPool(config);
  try {
    await createFirstOwner(
      pool,
      PasswordHasher(),
      username: env['OWNER_USERNAME'] ?? '',
      fullName: env['OWNER_NAME'] ?? '',
      password: env['OWNER_PASSWORD'] ?? '',
      minPasswordLength: config.minPasswordLength,
    );
    stdout.writeln('Owner created');
  } on StateError catch (e) {
    stderr.writeln(e.message);
    exitCode = 1;
  } finally {
    await pool.close();
  }
}
