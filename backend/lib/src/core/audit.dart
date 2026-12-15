import 'dart:convert';

import 'package:postgres/postgres.dart';

import 'database.dart';

/// Call inside the same transaction as the change it records.
Future<void> writeAudit(
  Session session, {
  required String? userId,
  required String action,
  required String entityType,
  String? entityId,
  Map<String, Object?>? oldValues,
  Map<String, Object?>? newValues,
  String? device,
  String? ip,
}) async {
  await query(session, '''
    INSERT INTO audit_log (user_id, action, entity_type, entity_id, old_values, new_values,
                           device_name, ip_address)
    VALUES (@user, @action, @type, @id, @old::jsonb, @new::jsonb, @device, @ip::inet)
  ''', {
    'user': userId,
    'action': action,
    'type': entityType,
    'id': entityId,
    'old': oldValues == null ? null : jsonEncode(oldValues),
    'new': newValues == null ? null : jsonEncode(newValues),
    'device': device,
    'ip': ip,
  });
}
