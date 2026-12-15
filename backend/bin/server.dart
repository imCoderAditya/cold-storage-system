import 'dart:io';

import 'package:cold_storage_backend/src/app.dart';
import 'package:cold_storage_backend/src/core/config.dart';
import 'package:cold_storage_backend/src/core/database.dart';
import 'package:shelf/shelf_io.dart' as io;

Future<void> main() async {
  final config = AppConfig.fromEnvironment(Platform.environment);
  final pool = openPool(config);
  final context = config.tlsCertPath == null
      ? null
      : (SecurityContext()
        ..useCertificateChain(config.tlsCertPath!)
        ..usePrivateKey(config.tlsKeyPath!));
  final server = await io.serve(
      buildHandler(pool, config), config.bindAddress, config.port,
      securityContext: context);
  stdout.writeln('Listening on ${config.bindAddress}:${server.port}');
}
