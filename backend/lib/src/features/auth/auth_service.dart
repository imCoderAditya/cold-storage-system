import 'package:postgres/postgres.dart';

import '../../core/audit.dart';
import '../../core/config.dart';
import '../../core/database.dart';
import '../../core/errors.dart';
import '../../core/password.dart';
import '../../core/tokens.dart';

/// The signed-in caller, loaded from the database on every request so that
/// deactivation and role changes take effect immediately.
class Principal {
  Principal(this.userId, this.sessionId, this.permissions, this.mustChangePassword);

  final String userId;
  final String sessionId;
  final Set<String> permissions;
  final bool mustChangePassword;

  void require(String permission) {
    if (!permissions.contains(permission)) throw ApiError.forbidden();
  }
}

class AuthService {
  AuthService(this._pool, this._config, this._hasher, this._tokens);

  final Pool<void> _pool;
  final AppConfig _config;
  final PasswordHasher _hasher;
  final TokenService _tokens;
  late final Future<String> _dummyHash = _hasher.hash('not-a-real-password');

  static const _badLogin = 'Wrong username or password, or the account is temporarily locked';

  Future<Map<String, Object?>> login(
      String username, String password, String device, String ip) async {
    final rows = await query(_pool, '''
      SELECT id, password_hash, is_active, must_change_password,
             coalesce(locked_until > now(), false) AS locked
      FROM app_user WHERE username = @username::citext
    ''', {'username': username});

    if (rows.isEmpty) {
      await _hasher.verify(password, await _dummyHash); // same timing as a real user
      throw ApiError.unauthorized(_badLogin);
    }
    final user = rows.single;
    final userId = user['id'] as String;
    // A locked account gives the same answer for right and wrong passwords.
    if (user['locked'] as bool) throw ApiError.unauthorized(_badLogin);

    if (!await _hasher.verify(password, user['password_hash'] as String)) {
      await _pool.runTx((tx) async {
        await query(tx, '''
          UPDATE app_user SET
            locked_until = CASE WHEN failed_logins + 1 >= @max
                                THEN now() + make_interval(mins => @minutes) ELSE locked_until END,
            failed_logins = CASE WHEN failed_logins + 1 >= @max THEN 0 ELSE failed_logins + 1 END
          WHERE id = @id
        ''', {
          'id': userId,
          'max': _config.maxFailedLogins,
          'minutes': _config.lockDuration.inMinutes,
        });
        await writeAudit(tx,
            userId: userId,
            action: 'auth.login_failed',
            entityType: 'app_user',
            entityId: userId,
            device: device,
            ip: ip);
      });
      throw ApiError.unauthorized(_badLogin);
    }
    if (!(user['is_active'] as bool)) throw ApiError.forbidden('This account is inactive');

    return _pool.runTx((tx) async {
      await query(tx, 'UPDATE app_user SET failed_logins = 0, locked_until = NULL WHERE id = @id',
          {'id': userId});
      final session = await _createSession(tx, userId, null, device, ip);
      await writeAudit(tx,
          userId: userId,
          action: 'auth.login',
          entityType: 'session',
          entityId: session['sessionId'] as String,
          device: device,
          ip: ip);
      return {
        'accessToken': session['accessToken'],
        'refreshToken': session['refreshToken'],
        'mustChangePassword': user['must_change_password'],
      };
    });
  }

  /// Rotates the refresh token. Reusing an old token revokes the whole family.
  Future<Map<String, Object?>> refresh(String refreshToken, String ip) async {
    final result = await _pool.runTx((tx) async {
      final rows = await query(tx, '''
        SELECT s.id, s.user_id, s.family_id, s.device_name,
               s.revoked_at IS NOT NULL AS revoked, s.expires_at <= now() AS expired, u.is_active
        FROM session s JOIN app_user u ON u.id = s.user_id
        WHERE s.refresh_token_hash = decode(@hash, 'hex')
        FOR UPDATE OF s
      ''', {'hash': _tokens.digest(refreshToken)});
      if (rows.isEmpty) return null;
      final old = rows.single;
      if (old['revoked'] as bool) {
        await query(tx,
            'UPDATE session SET revoked_at = now() WHERE family_id = @f AND revoked_at IS NULL',
            {'f': old['family_id']});
        await writeAudit(tx,
            userId: old['user_id'] as String,
            action: 'auth.refresh_reuse',
            entityType: 'session',
            entityId: old['id'] as String,
            ip: ip);
        return null; // commit the revocation, then reject
      }
      if (old['expired'] as bool || !(old['is_active'] as bool)) return null;
      await query(tx, 'UPDATE session SET revoked_at = now() WHERE id = @id', {'id': old['id']});
      final next = await _createSession(tx, old['user_id'] as String, old['family_id'] as String,
          old['device_name'] as String, ip);
      return <String, Object?>{
        'accessToken': next['accessToken'],
        'refreshToken': next['refreshToken'],
      };
    });
    if (result == null) throw ApiError.unauthorized();
    return result;
  }

  Future<Map<String, Object?>> _createSession(
      Session tx, String userId, String? family, String device, String ip) async {
    final refreshToken = _tokens.newRefreshToken();
    final rows = await query(tx, '''
      INSERT INTO session (user_id, family_id, refresh_token_hash, device_name, ip_address, expires_at)
      VALUES (@user, coalesce(@family::uuid, gen_random_uuid()), decode(@hash, 'hex'), @device,
              @ip::inet, now() + make_interval(secs => @ttl))
      RETURNING id
    ''', {
      'user': userId,
      'family': family,
      'hash': _tokens.digest(refreshToken),
      'device': device,
      'ip': ip,
      'ttl': _config.refreshTokenTtl.inSeconds.toDouble(),
    });
    final sessionId = rows.single['id'] as String;
    return {
      'sessionId': sessionId,
      'accessToken': _tokens.accessToken(userId, sessionId),
      'refreshToken': refreshToken,
    };
  }

  Future<Principal> authenticate(String? authorization) async {
    if (authorization == null || !authorization.startsWith('Bearer ')) {
      throw ApiError.unauthorized();
    }
    final claims = _tokens.verify(authorization.substring(7));
    final rows = await query(_pool, '''
      SELECT u.must_change_password,
             coalesce(array_agg(DISTINCT rp.permission_code)
                      FILTER (WHERE rp.permission_code IS NOT NULL), '{}')::text[] AS permissions
      FROM session s
      JOIN app_user u ON u.id = s.user_id AND u.is_active
      LEFT JOIN user_role ur ON ur.user_id = u.id
      LEFT JOIN role_permission rp ON rp.role_id = ur.role_id
      WHERE s.id = @sid AND s.user_id = @uid AND s.revoked_at IS NULL AND s.expires_at > now()
      GROUP BY u.id
    ''', {'sid': claims.sessionId, 'uid': claims.userId});
    if (rows.isEmpty) throw ApiError.unauthorized();
    return Principal(
      claims.userId,
      claims.sessionId,
      {...(rows.single['permissions'] as List).cast<String>()},
      rows.single['must_change_password'] as bool,
    );
  }

  Future<void> logout(Principal caller, String ip) => _pool.runTx((tx) async {
        await query(tx, '''
          UPDATE session SET revoked_at = now()
          WHERE revoked_at IS NULL
            AND family_id = (SELECT family_id FROM session WHERE id = @id)
        ''', {'id': caller.sessionId});
        await writeAudit(tx,
            userId: caller.userId,
            action: 'auth.logout',
            entityType: 'session',
            entityId: caller.sessionId,
            ip: ip);
      });

  /// Changing the password revokes every session, including the current one.
  Future<void> changePassword(
      Principal caller, String current, String next, String ip) async {
    if (next.length < _config.minPasswordLength) {
      throw ApiError.invalid('New password must be at least ${_config.minPasswordLength} characters');
    }
    if (next == current) throw ApiError.invalid('New password must be different');
    final rows = await query(
        _pool, 'SELECT password_hash FROM app_user WHERE id = @id', {'id': caller.userId});
    if (!await _hasher.verify(current, rows.single['password_hash'] as String)) {
      throw ApiError.invalid('Current password is wrong');
    }
    final hash = await _hasher.hash(next);
    await _pool.runTx((tx) async {
      await query(
          tx,
          'UPDATE app_user SET password_hash = @hash, must_change_password = false WHERE id = @id',
          {'hash': hash, 'id': caller.userId});
      await query(
          tx,
          'UPDATE session SET revoked_at = now() WHERE user_id = @id AND revoked_at IS NULL',
          {'id': caller.userId});
      await writeAudit(tx,
          userId: caller.userId,
          action: 'auth.password_changed',
          entityType: 'app_user',
          entityId: caller.userId,
          ip: ip);
    });
  }
}
