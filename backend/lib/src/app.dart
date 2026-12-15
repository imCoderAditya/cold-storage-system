import 'dart:io';

import 'package:postgres/postgres.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import 'core/config.dart';
import 'core/database.dart';
import 'core/errors.dart';
import 'core/http.dart';
import 'core/password.dart';
import 'core/rate_limiter.dart';
import 'core/tokens.dart';
import 'features/auth/auth_service.dart';
import 'features/users/user_service.dart';

Handler buildHandler(Pool<void> pool, AppConfig config, {PasswordHasher? hasher}) {
  final passwords = hasher ?? PasswordHasher();
  final tokens = TokenService(config.jwtSecret, config.accessTokenTtl);
  final auth = AuthService(pool, config, passwords, tokens);
  final users = UserService(pool, passwords, config.minPasswordLength);
  final loginLimiter = RateLimiter(limit: 30, window: const Duration(minutes: 1));

  /// Authenticates, then checks the permission before the route runs.
  Future<Response> secured(
    Request request,
    String? permission,
    Future<Response> Function(Principal caller) run, {
    bool allowPasswordChangePending = false,
  }) async {
    final caller = await auth.authenticate(request.headers['authorization']);
    if (caller.mustChangePassword && !allowPasswordChangePending) {
      throw ApiError(403, 'password_change_required', 'Change your password first');
    }
    if (permission != null) caller.require(permission);
    return run(caller);
  }

  final router = Router()
    ..get('/api/v1/health', (Request r) async {
      try {
        await query(pool, 'SELECT 1');
        return ok({'status': 'ok', 'database': 'up'});
      } catch (_) {
        return errorResponse(ApiError(503, 'database_unavailable', 'Database is not reachable'));
      }
    })
    ..post('/api/v1/auth/login', (Request r) async {
      final ip = clientIp(r);
      if (!loginLimiter.allow(ip)) {
        throw ApiError(429, 'too_many_requests', 'Too many attempts. Wait a minute.');
      }
      final body = await readJson(r, {'username', 'password', 'deviceName'});
      return ok(await auth.login(text(body, 'username', min: 3, max: 50),
          secret(body, 'password'), text(body, 'deviceName', max: 100), ip));
    })
    ..post('/api/v1/auth/refresh', (Request r) async {
      final body = await readJson(r, {'refreshToken'});
      return ok(await auth.refresh(text(body, 'refreshToken', max: 200), clientIp(r)));
    })
    ..post(
        '/api/v1/auth/logout',
        (Request r) => secured(r, null, (caller) async {
              await auth.logout(caller, clientIp(r));
              return ok({'loggedOut': true});
            }, allowPasswordChangePending: true))
    ..post(
        '/api/v1/auth/password',
        (Request r) => secured(r, null, (caller) async {
              final body = await readJson(r, {'currentPassword', 'newPassword'});
              await auth.changePassword(caller, secret(body, 'currentPassword'),
                  secret(body, 'newPassword'), clientIp(r));
              return ok({'changed': true});
            }, allowPasswordChangePending: true))
    ..get(
        '/api/v1/me',
        (Request r) => secured(
            r,
            null,
            (caller) async => ok({
                  'userId': caller.userId,
                  'permissions': caller.permissions.toList()..sort(),
                  'mustChangePassword': caller.mustChangePassword,
                }),
            allowPasswordChangePending: true))
    ..get(
        '/api/v1/users',
        (Request r) => secured(r, 'user.view', (_) async {
              final q = r.url.queryParameters;
              final page = await users.list(
                  search: q['search'],
                  cursor: q['cursor'],
                  limit: int.tryParse(q['limit'] ?? '25') ?? 0);
              return ok(page.items, meta: {'nextCursor': page.next});
            }))
    ..post(
        '/api/v1/users',
        (Request r) => secured(r, 'user.create', (caller) async {
              final body = await readJson(
                  r, {'username', 'fullName', 'mobile', 'temporaryPassword', 'roleIds'});
              final roleIds = body['roleIds'];
              if (roleIds is! List || roleIds.length > 20) {
                throw ApiError.invalid('roleIds must be a list');
              }
              final id = await users.create(
                caller,
                username: text(body, 'username', min: 3, max: 50),
                fullName: text(body, 'fullName', max: 150),
                mobile: body['mobile'] == null ? null : text(body, 'mobile', max: 15),
                temporaryPassword: secret(body, 'temporaryPassword'),
                roleIds: {for (final v in roleIds) requireUuid(v, 'roleIds')}.toList(),
                ip: clientIp(r),
              );
              return ok({'id': id}, status: 201);
            }))
    ..patch(
        '/api/v1/users/<id>/status',
        (Request r, String id) => secured(r, 'user.activate', (caller) async {
              final body = await readJson(r, {'isActive'});
              if (body['isActive'] is! bool) throw ApiError.invalid('isActive must be true or false');
              await users.setActive(
                  caller, requireUuid(id, 'id'), body['isActive'] as bool, clientIp(r));
              return ok({'id': id, 'isActive': body['isActive']});
            }))
    ..get(
        '/api/v1/roles',
        (Request r) => secured(r, 'user.view', (_) async => ok(await users.roles())));

  return const Pipeline().addMiddleware(_errors()).addHandler(router.call);
}

/// Central error handling and a request log without bodies, tokens or query strings.
Middleware _errors() => (inner) => (request) async {
      final watch = Stopwatch()..start();
      Response response;
      try {
        response = await inner(request);
      } on ApiError catch (e) {
        response = errorResponse(e);
      } catch (e, stack) {
        stderr.writeln('Unhandled ${e.runtimeType}\n$stack');
        response = errorResponse(ApiError(500, 'internal', 'Something went wrong'));
      }
      stdout.writeln(
          '${request.method} /${request.url.path} ${response.statusCode} ${watch.elapsedMilliseconds}ms');
      return response;
    };
