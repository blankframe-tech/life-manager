import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_manager/data/seed_loader.dart';
import 'package:life_manager/store/memory_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a build without seed.json starts empty: the example is not imported',
      () async {
    final tmp = Directory.systemTemp.createTempSync('seed_test');
    addTearDown(() => tmp.deleteSync(recursive: true));
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => tmp.path,
    );

    final store = MemoryStore();
    await SeedLoader.seedIfNeeded(store);

    expect(await store.items(), isEmpty);
    expect(File('${tmp.path}/.seeded_v1').existsSync(), isTrue);
  },
      // A developer's own seed.json is meant to be imported.
      skip: File('assets/seed/seed.json').existsSync());
}
