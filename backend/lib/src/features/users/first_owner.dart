import 'package:postgres/postgres.dart';

import '../../core/audit.dart';
import '../../core/database.dart';
import '../../core/password.dart';

Future<void> createFirstOwner(
  Pool<void> pool,
  PasswordHasher hasher, {
  required String username,
  required String fullName,
  required String password,
  required int minPasswordLength,
}) async {
  if (username.length < 3 || fullName.trim().isEmpty || password.length < minPasswordLength) {
    throw StateError('Username (3+), name and password ($minPasswordLength+) are required');
  }
  final hash = await hasher.hash(password);
  await pool.runTx((tx) async {
    final role = await query(tx, "SELECT id FROM role WHERE name = 'Owner' FOR UPDATE");
    if (role.isEmpty) throw StateError('Run the database seed first');
    final existing = await query(
        tx, 'SELECT 1 FROM user_role WHERE role_id = @r LIMIT 1', {'r': role.single['id']});
    if (existing.isNotEmpty) throw StateError('An Owner already exists');
    final user = await query(tx, '''
      INSERT INTO app_user (username, full_name, password_hash, must_change_password)
      VALUES (@u::citext, @n, @h, false) RETURNING id
    ''', {'u': username, 'n': fullName.trim(), 'h': hash});
    final id = user.single['id'] as String;
    await query(tx, 'INSERT INTO user_role (user_id, role_id) VALUES (@u, @r)',
        {'u': id, 'r': role.single['id']});
    await writeAudit(tx,
        userId: id, action: 'user.first_owner', entityType: 'app_user', entityId: id);
  });
}
