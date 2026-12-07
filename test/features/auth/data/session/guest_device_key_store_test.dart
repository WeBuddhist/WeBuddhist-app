import 'package:flutter_pecha/features/auth/data/session/guest_device_key_store.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

/// Secure storage whose next write fails, as a locked keychain does.
class _FailingOnceStorage implements FlutterSecureStorage {
  final values = <String, String>{};
  bool failNextWrite = true;

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => values[key];

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (failNextWrite) {
      failNextWrite = false;
      throw Exception('keychain locked');
    }
    values[key] = value!;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('a key that could not be stored is not used later', () async {
    final storage = _FailingOnceStorage();
    final keys = SecureGuestDeviceKeyStore(storage: storage);

    await expectLater(keys.readOrCreate(), throwsException);
    final key = await keys.readOrCreate();

    // The key in use is the one stored, so a restart finds the same guest.
    expect(storage.values[SecureGuestDeviceKeyStore.storageKey], key);
    expect(
      await SecureGuestDeviceKeyStore(storage: storage).readOrCreate(),
      key,
    );
  });
}
