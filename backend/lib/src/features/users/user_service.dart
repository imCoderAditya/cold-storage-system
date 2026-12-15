import 'dart:convert';

import 'package:postgres/postgres.dart';

import '../../core/audit.dart';
import '../../core/database.dart';
import '../../core/errors.dart';
import '../../core/password.dart';
import '../auth/auth_service.dart';

final _uuid = RegExp(r'^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$');
final _cursorTime = RegExp(r'^\d{4}-\d\d-\d\d \d\d:\d\d:\d\d(\.\d{1,6})?\+00$');

String requireUuid(Object? value, String name) {
  if (value is! String || !_uuid.hasMatch(value)) throw ApiError.invalid('$name is not a valid id');
  return value;
}

class UserService {
  UserService(this._pool, this._hasher, this.minPasswordLength);

  final Pool<void> _pool;
  final PasswordHasher _hasher;
  final int minPasswordLength;

  /// Cursor pagination, newest first, with server-side search.
  Future<({List<Map<String, Object?>> items, String? next})> list(
      {String? search, String? cursor, int limit = 25}) async {
    if (limit < 1 || limit > 100) throw ApiError.invalid('limit must be 1 to 100');
    String? at;
    String? id;
    if (cursor != null) {
      try {
        final parts = utf8.decode(base64Url.decode(cursor)).split('|');
        if (parts.length != 2 || !_cursorTime.hasMatch(parts[0])) throw const FormatException();
        at = parts[0];
        id = requireUuid(parts[1], 'cursor');
      } on FormatException {
        throw ApiError.invalid('cursor is not valid');
      }
    }
    final pattern = search == null || search.trim().isEmpty
        ? null
        : '%${search.trim().replaceAllMapped(RegExp(r'[\\%_]'), (m) => '\\${m[0]}')}%';

    final rows = await _pool.runTx((tx) async {
      await tx.execute("SET LOCAL TIME ZONE 'UTC'"); // cursor text is always +00
      return query(tx, '''
        SELECT id, username::text AS username, full_name, mobile, is_active,
               created_at::text AS created_at
        FROM app_user
        WHERE (@pattern::text IS NULL OR full_name ILIKE @pattern::text
               OR username::text ILIKE @pattern::text)
          AND (@at::timestamptz IS NULL OR (created_at, id) < (@at::timestamptz, @id::uuid))
        ORDER BY app_user.created_at DESC, id DESC
        LIMIT @limit
      ''', {'pattern': pattern, 'at': at, 'id': id, 'limit': limit + 1});
    });

    final page = rows.take(limit).toList();
    final next = rows.length > limit
        ? base64Url.encode(utf8.encode('${page.last['created_at']}|${page.last['id']}'))
        : null;
    return (
      items: [
        for (final r in page)
          {
            'id': r['id'],
            'username': r['username'],
            'fullName': r['full_name'],
            'mobile': r['mobile'],
            'isActive': r['is_active'],
          }
      ],
      next: next
    );
  }

  Future<List<Map<String, Object?>>> roles() async {
    final rows = await query(
        _pool, 'SELECT id, name::text AS name, is_system FROM role ORDER BY role.name');
    return [
      for (final r in rows) {'id': r['id'], 'name': r['name'], 'isSystem': r['is_system']}
    ];
  }

  Future<String> create(
    Principal actor, {
    required String username,
    required String fullName,
    required String? mobile,
    required String temporaryPassword,
    required List<String> roleIds,
    required String ip,
  }) async {
    if (temporaryPassword.length < minPasswordLength) {
      throw ApiError.invalid('Password must be at least $minPasswordLength characters');
    }
    if (roleIds.isEmpty) throw ApiError.invalid('At least one role is required');
    final hash = await _hasher.hash(temporaryPassword);
    try {
      return await _pool.runTx((tx) async {
        for (final roleId in roleIds) {
          final role = await query(
              tx, 'SELECT id FROM role WHERE id = @id FOR SHARE', {'id': roleId});
          if (role.isEmpty) throw ApiError.invalid('Unknown role');
          final granted = await query(
              tx, 'SELECT permission_code FROM role_permission WHERE role_id = @id', {'id': roleId});
          // Nobody may grant a permission they do not hold.
          if (granted.any((g) => !actor.permissions.contains(g['permission_code']))) {
            throw ApiError.forbidden('You cannot grant a role with more permissions than your own');
          }
        }
        final rows = await query(tx, '''
          INSERT INTO app_user (username, full_name, mobile, password_hash)
          VALUES (@username::citext, @name, @mobile, @hash) RETURNING id
        ''', {'username': username, 'name': fullName, 'mobile': mobile, 'hash': hash});
        final id = rows.single['id'] as String;
        for (final roleId in roleIds) {
          await query(tx, 'INSERT INTO user_role (user_id, role_id) VALUES (@u, @r)',
              {'u': id, 'r': roleId});
        }
        await writeAudit(tx,
            userId: actor.userId,
            action: 'user.create',
            entityType: 'app_user',
            entityId: id,
            newValues: {'username': username, 'fullName': fullName, 'roleIds': roleIds},
            ip: ip);
        return id;
      });
    } on UniqueViolationException {
      throw ApiError(409, 'duplicate', 'This username already exists');
    }
  }

  Future<void> setActive(Principal actor, String userId, bool active, String ip) =>
      _pool.runTx((tx) async {
        // Serialises changes to the set of active owners.
        await query(tx, "SELECT id FROM role WHERE name = 'Owner' FOR UPDATE");
        final rows = await query(
            tx, 'SELECT is_active FROM app_user WHERE id = @id FOR UPDATE', {'id': userId});
        if (rows.isEmpty) throw ApiError(404, 'not_found', 'User not found');

        final exceeds = await query(tx, '''
          SELECT DISTINCT rp.permission_code FROM user_role ur
          JOIN role_permission rp ON rp.role_id = ur.role_id WHERE ur.user_id = @id
        ''', {'id': userId});
        if (exceeds.any((g) => !actor.permissions.contains(g['permission_code']))) {
          throw ApiError.forbidden('You cannot change a user with more permissions than your own');
        }

        if (!active) {
          final others = await query(tx, '''
            SELECT count(*)::int AS n FROM app_user u
            JOIN user_role ur ON ur.user_id = u.id
            JOIN role r ON r.id = ur.role_id AND r.name = 'Owner'
            WHERE u.is_active AND u.id <> @id
          ''', {'id': userId});
          if (others.single['n'] == 0) {
            throw ApiError(409, 'last_owner', 'At least one active Owner is required');
          }
          await query(
              tx,
              'UPDATE session SET revoked_at = now() WHERE user_id = @id AND revoked_at IS NULL',
              {'id': userId});
        }
        await query(tx, '''
          UPDATE app_user SET is_active = @active, failed_logins = 0, locked_until = NULL
          WHERE id = @id
        ''', {'active': active, 'id': userId});
        await writeAudit(tx,
            userId: actor.userId,
            action: active ? 'user.activate' : 'user.deactivate',
            entityType: 'app_user',
            entityId: userId,
            oldValues: {'isActive': rows.single['is_active']},
            newValues: {'isActive': active},
            ip: ip);
      });
}
