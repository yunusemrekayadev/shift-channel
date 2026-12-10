import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:http/http.dart' as http;

import '../features/handover/data/database.dart';
import '../features/handover/data/demo_gateway.dart';
import '../features/handover/data/drift_store.dart';
import '../features/handover/data/gateway.dart';
import '../features/handover/data/vault.dart';
import '../features/handover/domain/channel.dart';
import '../features/handover/presentation/channel_cubit.dart';

Future<GetIt> buildServices({String? namespace}) async {
  const mode = String.fromEnvironment('SHIFT_BACKEND', defaultValue: 'demo');
  const address = String.fromEnvironment('SHIFT_API_URL');
  if (mode != 'demo' && mode != 'scylla') {
    throw const FormatException('Unknown backend mode');
  }
  final origin = mode == 'demo' ? null : Uri.parse(address);
  if (origin != null && !allowedOrigin(origin, allowLocal: kDebugMode)) {
    throw const FormatException('Invalid API origin');
  }
  final scopeBytes = utf8.encode(
    '${origin?.origin ?? 'demo'}:${namespace ?? ''}',
  );
  final digest = await Sha256().hash(scopeBytes);
  final scope =
      'shift_${digest.bytes.take(14).map((octet) => octet.toRadixString(16).padLeft(2, '0')).join()}';
  final database = ShiftDatabase(driftDatabase(name: scope));
  final vault = DeviceVault(scope, const FlutterSecureStorage());
  final cipher = await vault.cipher();
  final store = DriftChannelStore(database, cipher);
  final demo = origin == null ? DemoGateway(store) : null;
  final gateway = demo ?? HttpChannelGateway(http.Client(), origin!);
  final services = GetIt.asNewInstance();
  services
    ..registerSingleton(database, dispose: (entry) => entry.close())
    ..registerSingleton<SessionStore>(vault)
    ..registerSingleton<ChannelStore>(store)
    ..registerSingleton<ChannelGateway>(
      gateway,
      dispose: (entry) async {
        if (entry is DemoGateway) await entry.close();
        if (entry is HttpChannelGateway) entry.close();
      },
    )
    ..registerFactory(
      () => ChannelCubit(
        services(),
        services(),
        services(),
        changeDemoConnection: demo == null
            ? null
            : (online) => demo.online = online,
        incomingDemo: demo?.incoming,
      ),
    );
  return services;
}
