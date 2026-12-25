import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_manager/models/item.dart';
import 'package:life_manager/providers/providers.dart';
import 'package:life_manager/store/memory_store.dart';
import 'package:life_manager/theme/app_theme.dart';
import 'package:life_manager/vault/vault_open_in.dart';
import 'package:life_manager/vault/vault_provider.dart';
import 'package:life_manager/vault/vault_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../v2_helpers.dart';

const pass = 'correct horse battery staple';

void main() {
  /// Launches the gate on a phone whose Documents already hold a vault with
  /// one row in it, over a store holding [local].
  Future<(ProviderContainer, MemoryStore)> launch(
    WidgetTester tester, {
    bool onboarded = true,
    bool remembered = false,
    List<Item> local = const [],
  }) async {
    SharedPreferences.setMockInitialValues({'onboarding_done_v2': onboarded});
    FlutterSecureStorage.setMockInitialValues({
      if (remembered) 'vault-passphrase': pass,
    });
    final dir = Directory.systemTemp.createTempSync('vault_gate');
    addTearDown(() => dir.deleteSync(recursive: true));
    final store = MemoryStore();
    late final SharedPreferences prefs;
    late final VaultService svc;
    await tester.runAsync(() async {
      prefs = await SharedPreferences.getInstance();
      VaultService vault(MemoryStore s) => VaultService(
        s,
        prefs: prefs,
        documentsDir: () async => dir,
        iterations: 1000,
      );
      final before = MemoryStore();
      await before.putItems([item(ItemKind.task, 'Renew passport')]);
      final old = vault(before);
      await old.saveVault(pass);
      old.dispose();
      await store.putItems(local);
      svc = vault(store);
    });
    addTearDown(svc.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storeProvider.overrideWithValue(store),
          sharedPreferencesProvider.overrideWithValue(prefs),
          vaultServiceProvider.overrideWithValue(svc),
        ],
        child: MaterialApp(
          theme: buildTheme(),
          home: const VaultGate(child: Scaffold(body: Text('app'))),
        ),
      ),
    );
    return (
      ProviderScope.containerOf(tester.element(find.text('app'))),
      store,
    );
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 25; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  testWidgets('empty app, locked vault: asks once and brings the data back', (
    tester,
  ) async {
    final (_, store) = await launch(tester);
    await settle(tester);
    expect(find.text('Unlock vault'), findsOneWidget);

    await tester.enterText(find.byType(TextField), pass);
    await tester.pump();
    await tester.tap(find.text('Unlock'));
    await settle(tester);
    final items = await tester.runAsync(() => store.items());
    expect(items!.single.title, 'Renew passport');
  });

  testWidgets('waits for onboarding to finish', (tester) async {
    final (ref, _) = await launch(tester, onboarded: false);
    await settle(tester);
    expect(find.text('Unlock vault'), findsNothing);

    ref.read(onboardingDoneProvider.notifier).complete();
    await settle(tester);
    expect(find.text('Unlock vault'), findsOneWidget);
  });

  testWidgets('stays quiet when the app already has rows', (tester) async {
    await launch(tester, local: [item(ItemKind.task, 'Here')]);
    await settle(tester);
    expect(find.text('Unlock vault'), findsNothing);
  });

  testWidgets('a file opened at cold start waits for the remembered '
      'passphrase', (tester) async {
    VaultOpenIn.pending.value = File('/elsewhere/shared.lmvault');
    addTearDown(() => VaultOpenIn.pending.value = null);
    await launch(tester, remembered: true);
    await settle(tester);
    expect(find.text('Unlock vault'), findsNothing);
    expect(find.text('Open vault'), findsOneWidget);
    expect(find.textContaining('shared.lmvault'), findsOneWidget);
  });
}
