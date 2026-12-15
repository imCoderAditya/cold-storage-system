import 'dart:convert';

import 'package:shelf/shelf.dart';

import 'errors.dart';

const _maxBodyBytes = 64 * 1024;

Response ok(Object? data, {int status = 200, Map<String, Object?>? meta}) => Response(
      status,
      body: jsonEncode({'data': data, if (meta != null) 'meta': meta}),
      headers: {'content-type': 'application/json; charset=utf-8', 'cache-control': 'no-store'},
    );

Response errorResponse(ApiError error) => Response(
      error.status,
      body: jsonEncode({
        'error': {'code': error.code, 'message': error.message},
      }),
      headers: {'content-type': 'application/json; charset=utf-8', 'cache-control': 'no-store'},
    );

/// Reads a JSON object body and rejects unknown fields.
Future<Map<String, dynamic>> readJson(Request request, Set<String> allowed) async {
  final bytes = <int>[];
  await for (final chunk in request.read()) {
    bytes.addAll(chunk);
    if (bytes.length > _maxBodyBytes) {
      throw ApiError(413, 'too_large', 'Request body is too large');
    }
  }
  Object? body;
  try {
    body = jsonDecode(utf8.decode(bytes));
  } on FormatException {
    throw ApiError(400, 'bad_json', 'Request body is not valid JSON');
  }
  if (body is! Map<String, dynamic>) {
    throw ApiError(400, 'bad_json', 'Request body must be a JSON object');
  }
  final unknown = body.keys.where((k) => !allowed.contains(k));
  if (unknown.isNotEmpty) throw ApiError.invalid('Unknown field: ${unknown.first}');
  return body;
}

String text(Map<String, dynamic> body, String key, {int min = 1, int max = 200}) {
  final value = body[key];
  if (value is! String || value.trim().length < min || value.length > max) {
    throw ApiError.invalid('$key must be $min to $max characters');
  }
  return value.trim();
}

/// Passwords are not trimmed.
String secret(Map<String, dynamic> body, String key, {int min = 1}) {
  final value = body[key];
  if (value is! String || value.length < min || value.length > 128) {
    throw ApiError.invalid('$key must be $min to 128 characters');
  }
  return value;
}

String clientIp(Request request) {
  // Taken from the socket only; forwarded headers can be forged by the client.
  final info = request.context['shelf.io.connection_info'];
  try {
    return (info as dynamic)?.remoteAddress.address as String? ?? '127.0.0.1';
  } on NoSuchMethodError {
    return '127.0.0.1';
  }
}
