import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../domain/channel.dart';

class VaultCipher {
  VaultCipher(this.key);
  final SecretKey key;
  static final algorithm = AesGcm.with256bits();

  Future<String> seal(Map<String, Object?> value, String context) async {
    final box = await algorithm.encrypt(
      utf8.encode(jsonEncode(value)),
      secretKey: key,
      aad: utf8.encode(context),
    );
    return base64Encode(box.concatenation());
  }

  Future<Map<String, Object?>> open(String value, String context) async {
    final box = SecretBox.fromConcatenation(
      base64Decode(value),
      nonceLength: 12,
      macLength: 16,
    );
    return object(
      jsonDecode(
        utf8.decode(
          await algorithm.decrypt(
            box,
            secretKey: key,
            aad: utf8.encode(context),
          ),
        ),
      ),
    );
  }
}

class DeviceVault implements SessionStore {
  const DeviceVault(this.scope, this.storage);
  final String scope;
  final FlutterSecureStorage storage;

  Future<VaultCipher> cipher() async {
    final value = await storage.read(key: '$scope.vault');
    if (value != null) return VaultCipher(SecretKey(base64Decode(value)));
    final key = await VaultCipher.algorithm.newSecretKey();
    await storage.write(
      key: '$scope.vault',
      value: base64Encode(await key.extractBytes()),
    );
    return VaultCipher(key);
  }

  @override
  Future<Session?> load() async {
    final value = await storage.read(key: '$scope.session');
    if (value == null) return null;
    final data = object(jsonDecode(value));
    return Session(field(data, 'member'), data['key'] as String?);
  }

  @override
  Future<void> save(Session session) => storage.write(
    key: '$scope.session',
    value: jsonEncode({'member': session.member, 'key': session.key}),
  );
}
