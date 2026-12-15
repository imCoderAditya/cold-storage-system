@Tags(['database'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:cold_storage_backend/src/app.dart';
import 'package:cold_storage_backend/src/core/config.dart';
import 'package:cold_storage_backend/src/core/database.dart';
import 'package:cold_storage_backend/src/core/password.dart';
import 'package:cold_storage_backend/src/features/users/first_owner.dart';
import 'package:postgres/postgres.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

/// Needs a migrated and seeded database with no users (see the backend workflow).
void main() {
  final url = Platform.environment['DATABASE_URL'];
  if (url == null) {
    test('API tests', () {}, skip: 'DATABASE_URL is not set');
    return;
  }

  late Pool<void> pool;
  late Handler api;

  Future<({int status, dynamic body})> call(String method, String path,
      {Object? body, String? token}) async {
    final response = await api(Request(method, Uri.parse('http://localhost/api/v1/$path'),
        body: body == null ? null : jsonEncode(body),
        headers: {if (token != null) 'authorization': 'Bearer $token'}));
    return (status: response.statusCode, body: jsonDecode(await response.readAsString()));
  }

  Future<({int status, dynamic body})> login(String user, String password) => call(
      'POST', 'auth/login',
      body: {'username': user, 'password': password, 'deviceName': 'test'});

  setUpAll(() async {
    final config = AppConfig.fromEnvironment(
        {'DATABASE_URL': url, 'JWT_SECRET': 'x' * 40, 'MAX_FAILED_LOGINS': '3'});
    pool = openPool(config);
    final hasher = PasswordHasher(memoryKib: 256, iterations: 1); // fast for tests
    await createFirstOwner(pool, hasher,
        username: 'owner',
        fullName: 'Owner',
        password: 'owner-pass-1',
        minPasswordLength: 8);
    api = buildHandler(pool, config, hasher: hasher);
  });

  tearDownAll(() => pool.close());

  late String owner;
  late String operatorRole;
  late String ownerRole;

  test('health reports the database', () async {
    expect((await call('GET', 'health')).status, 200);
  });

  test('a second first-owner is refused', () {
    expect(
        createFirstOwner(pool, PasswordHasher(memoryKib: 256, iterations: 1),
            username: 'other', fullName: 'Other', password: 'other-pass-1', minPasswordLength: 8),
        throwsStateError);
  });

  test('login works and protected routes need a token', () async {
    expect((await call('GET', 'users')).status, 401);
    final result = await login('OWNER', 'owner-pass-1');
    expect(result.status, 200, reason: '${result.body}');
    owner = result.body['data']['accessToken'] as String;
    expect((await call('GET', 'users', token: owner)).status, 200);
    expect((await call('GET', 'users', token: '${owner}x')).status, 401);
    final roles = (await call('GET', 'roles', token: owner)).body['data'] as List;
    operatorRole = roles.firstWhere((r) => r['name'] == 'Operator')['id'] as String;
    ownerRole = roles.firstWhere((r) => r['name'] == 'Owner')['id'] as String;
  });

  test('new user must change the password and has no extra permission', () async {
    final created = await call('POST', 'users', token: owner, body: {
      'username': 'ramu',
      'fullName': 'Ramu',
      'temporaryPassword': 'temp-pass-1',
      'roleIds': [operatorRole],
    });
    expect(created.status, 201, reason: '${created.body}');

    var token = (await login('ramu', 'temp-pass-1')).body['data']['accessToken'] as String;
    final blocked = await call('GET', 'users', token: token);
    expect(blocked.body['error']['code'], 'password_change_required');

    final changed = await call('POST', 'auth/password',
        token: token, body: {'currentPassword': 'temp-pass-1', 'newPassword': 'ramu-pass-22'});
    expect(changed.status, 200, reason: '${changed.body}');
    expect((await call('GET', 'me', token: token)).status, 401, reason: 'sessions revoked');

    token = (await login('ramu', 'ramu-pass-22')).body['data']['accessToken'] as String;
    expect((await call('GET', 'users', token: token)).status, 403);
  });

  test('duplicate username and unknown fields are rejected', () async {
    final body = {
      'username': 'Ramu',
      'fullName': 'Again',
      'temporaryPassword': 'temp-pass-1',
      'roleIds': [operatorRole],
    };
    expect((await call('POST', 'users', token: owner, body: body)).status, 409);
    expect((await call('POST', 'users', token: owner, body: {...body, 'isAdmin': true})).status, 422);
  });

  test('search and cursor pagination', () async {
    for (var i = 0; i < 3; i++) {
      await call('POST', 'users', token: owner, body: {
        'username': 'page$i',
        'fullName': 'Page $i',
        'temporaryPassword': 'temp-pass-1',
        'roleIds': [operatorRole],
      });
    }
    final seen = <String>[];
    String? cursor;
    do {
      final page = await call(
          'GET', 'users?search=page&limit=2${cursor == null ? '' : '&cursor=$cursor'}',
          token: owner);
      expect(page.status, 200, reason: '${page.body}');
      seen.addAll([for (final u in page.body['data'] as List) u['username'] as String]);
      cursor = page.body['meta']['nextCursor'] as String?;
    } while (cursor != null);
    expect(seen, ['page2', 'page1', 'page0']);
    expect((await call('GET', 'users?cursor=junk', token: owner)).status, 422);
  });

  test('refresh rotates and reuse revokes the family', () async {
    final first = (await login('owner', 'owner-pass-1')).body['data']['refreshToken'] as String;
    final second = await call('POST', 'auth/refresh', body: {'refreshToken': first});
    expect(second.status, 200, reason: '${second.body}');
    expect((await call('POST', 'auth/refresh', body: {'refreshToken': first})).status, 401);
    final next = second.body['data']['refreshToken'] as String;
    expect((await call('POST', 'auth/refresh', body: {'refreshToken': next})).status, 401);
  });

  test('the last owner cannot be deactivated', () async {
    final id = (await call('GET', 'me', token: owner)).body['data']['userId'] as String;
    final result =
        await call('PATCH', 'users/$id/status', token: owner, body: {'isActive': false});
    expect(result.status, 409, reason: '${result.body}');
    expect(ownerRole, isNotEmpty);
  });

  test('repeated wrong passwords lock the account', () async {
    for (var i = 0; i < 3; i++) {
      expect((await login('page0', 'wrong-pass')).status, 401);
    }
    expect((await login('page0', 'temp-pass-1')).status, 401, reason: 'locked');
  });

  test('audit log records logins without secrets', () async {
    final rows = await query(pool,
        "SELECT count(*)::int AS n FROM audit_log WHERE action IN ('auth.login','user.create')");
    expect(rows.single['n'], greaterThan(4));
    final leaked = await query(pool,
        "SELECT count(*)::int AS n FROM audit_log WHERE new_values::text ILIKE '%temp-pass%'");
    expect(leaked.single['n'], 0);
  });
}
