// Issue #3: an edit made while a push is in flight must not be overwritten
// by the pushed copy or marked synced.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';
import 'package:life_manager/models/history_event.dart';
import 'package:life_manager/models/item.dart';
import 'package:life_manager/store/isar_store.dart';
import 'package:life_manager/store/local_store.dart';
import 'package:life_manager/store/memory_store.dart';

import '../support/isar_core.dart';

Item _item(String title, DateTime at) => Item()
  ..uuid = 'u1'
  ..kind = ItemKind.task
  ..title = title
  ..updatedAt = at
  ..isSynced = false;

void _cases(LocalStore Function() store) {
  final pushedAt = DateTime.utc(2026, 12, 2, 10);

  test('an unchanged row is marked synced', () async {
    final s = store();
    await s.putItems([_item('first', pushedAt)]);
    final pushed = (await s.items(synced: false)).single;

    expect(await s.markItemSynced(pushed.uuid, pushed.updatedAt), isTrue);
    final row = (await s.item('u1'))!;
    expect(row.isSynced, isTrue);
    expect(row.title, 'first');
  });

  test('an edit made during the upsert stays, and stays pending', () async {
    final s = store();
    await s.putItems([_item('first', pushedAt)]);
    final pushed = (await s.items(synced: false)).single;
    // The user edits while the network call for `pushed` is in flight.
    await s.putItems([
      _item('second', pushedAt.add(const Duration(seconds: 1))),
    ]);

    expect(await s.markItemSynced(pushed.uuid, pushed.updatedAt), isFalse);
    final row = (await s.item('u1'))!;
    expect(row.title, 'second');
    expect(row.isSynced, isFalse);
    expect(await s.items(synced: false), hasLength(1));
  });

  test('a row removed meanwhile is left alone', () async {
    final s = store();
    expect(await s.markItemSynced('u1', pushedAt), isFalse);
    expect(await s.items(), isEmpty);
  });
}

void main() {
  group('MemoryStore', () => _cases(MemoryStore.new));

  group('IsarStore', () {
    late Directory dir;
    late Isar isar;
    setUpAll(initIsarForTests);
    setUp(() async {
      dir = Directory.systemTemp.createTempSync('mark_synced');
      isar = await Isar.open(
        [ItemSchema, HistoryEventSchema],
        directory: dir.path,
        name: 'mark_synced',
      );
    });
    tearDown(() async {
      await isar.close(deleteFromDisk: true);
      dir.deleteSync(recursive: true);
    });
    _cases(() => IsarStore(isar));
  });
}
