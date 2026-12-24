// The Mac side of scripts/device_test.sh (steps in docs/DEVICE_TEST.md): makes
// the vault that goes to the phone and checks the one that comes back. In a
// normal `flutter test` only the self-check at the end runs.
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_manager/models/item.dart';
import 'package:life_manager/store/memory_store.dart';
import 'package:life_manager/vault/vault_codec.dart';
import 'package:life_manager/vault/vault_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

void main() {
  late Directory tmp;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    tmp = Directory.systemTemp.createTempSync('device_round_trip');
  });
  tearDown(() => tmp.deleteSync(recursive: true));

  Future<(MemoryStore, VaultService)> device(int iterations) async {
    final store = MemoryStore();
    final svc = VaultService(
      store,
      prefs: await SharedPreferences.getInstance(),
      documentsDir: () async => tmp,
      iterations: iterations,
    );
    addTearDown(svc.dispose);
    return (store, svc);
  }

  /// Writes a vault holding one note called [title] to [path].
  Future<void> make(
    String path,
    String passphrase,
    String title, {
    int iterations = VaultCodec.defaultIterations,
  }) async {
    final (store, svc) = await device(iterations);
    await store.putItems([
      Item()
        ..uuid = const Uuid().v4()
        ..kind = ItemKind.note
        ..title = title
        ..note = 'Made by scripts/device_test.sh. Safe to delete.'
        ..updatedAt = DateTime.now().toUtc(),
    ]);
    (await svc.saveVault(passphrase)).renameSync(path);
  }

  /// What is wrong with the vault that came back, or null if the note is in it
  /// with an edit made on the phone. Prints nothing else from the vault.
  Future<String?> check(String path, String passphrase, String title) async {
    final (store, svc) = await device(VaultCodec.defaultIterations);
    try {
      await svc.openVault(File(path), passphrase);
    } on VaultException catch (e) {
      return e.message;
    }
    final titles = [
      for (final i in await store.items())
        if (!i.isDeleted && i.title.startsWith(title)) i.title.trim(),
    ];
    if (titles.isEmpty) return 'The note "$title" is not in this vault.';
    if (titles.every((t) => t == title)) {
      return 'The note "$title" is there, but without your edit.';
    }
    return null;
  }

  final env = Platform.environment;
  final step = env['DEVICE_TEST_STEP'];
  if (step != null) {
    test(step, () async {
      final path = env['DEVICE_TEST_FILE']!;
      final passphrase = env['DEVICE_TEST_PASSPHRASE']!;
      final title = env['DEVICE_TEST_TITLE']!;
      if (step == 'make') return make(path, passphrase, title);
      final problem = await check(path, passphrase, title);
      if (problem != null) fail('Problem: $problem'); // read by the script
    });
    return;
  }

  test('the check accepts only a note edited on the phone', () async {
    final sent = '${tmp.path}/sent.lmvault';
    await make(sent, 'from the mac', 'Device test 0900', iterations: 1000);
    expect(
      await check(sent, 'from the mac', 'Device test 0900'),
      contains('without your edit'),
    );
    expect(
      await check(sent, 'from the mac', 'Device test 1000'),
      contains('not in this vault'),
    );
    expect(
      await check(sent, 'wrong', 'Device test 0900'),
      contains('Wrong passphrase'),
    );

    // The phone: its own vault and passphrase, the sent file merged in, edited.
    final (phone, svc) = await device(1000);
    await svc.saveVault('the phone itself');
    await svc.openVault(File(sent), 'from the mac');
    final note = (await phone.items()).single
      ..title = 'Device test 0900 ok'
      ..updatedAt = DateTime.now().toUtc();
    await phone.putItems([note]);
    final back = await svc.saveNow();
    expect(
      await check(back.path, 'the phone itself', 'Device test 0900'),
      isNull,
    );
  });
}
