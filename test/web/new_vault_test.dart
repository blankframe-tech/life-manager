@TestOn('browser')
library;

import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_manager/web/web_app.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web/web.dart' as web;

void main() {
  testWidgets('a new vault: dated name suggested, cancelling the save dialog '
      'is not an error', (tester) async {
    SharedPreferences.setMockInitialValues({});
    // Chromium's save dialog, closed by the user.
    String? suggested;
    final window = web.window as JSObject;
    final real = window['showSaveFilePicker'];
    addTearDown(() => window['showSaveFilePicker'] = real);
    window['showSaveFilePicker'] = ((JSObject options) {
      suggested = (options['suggestedName']! as JSString).toDart;
      return JSPromise<JSAny?>(
        ((JSFunction resolve, JSFunction reject) {
          reject.callAsFunction(
            null,
            web.DOMException('The user aborted a request.', 'AbortError'),
          );
        }).toJS,
      );
    }).toJS;

    Future<void> settle() async {
      for (var i = 0; i < 20; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    // Not tester.tap: the tap ripple's shader isn't served to web tests.
    void press(String label) => tester
        .widget<ButtonStyleButton>(
          find.ancestor(
            of: find.text(label),
            matching: find.bySubtype<ButtonStyleButton>(),
          ),
        )
        .onPressed!();

    await tester.pumpWidget(const WebApp());
    press('Create a new vault');
    await tester.pump();
    await tester.enterText(find.byType(TextField).at(0), 'long enough pass');
    await tester.enterText(find.byType(TextField).at(1), 'long enough pass');
    press('Create vault');
    await settle();
    press('Sync');
    await settle();

    expect(suggested, matches(r'^LifeManager-\d{4}-\d\d-\d\dT[\d-]+\.lmvault$'));
    expect(find.text('Sync failed'), findsNothing);
    expect(find.text('Unsynced changes'), findsOneWidget);

    // The browser blocking the write itself is also an AbortError: reported.
    window['showSaveFilePicker'] = ((JSObject options) {
      final handle = JSObject();
      handle['name'] = 'x.lmvault'.toJS;
      handle['queryPermission'] = ((JSAny? _) {
        return Future<JSString>.value('granted'.toJS).toJS;
      }).toJS;
      handle['createWritable'] = (() {
        return JSPromise<JSAny?>(
          ((JSFunction resolve, JSFunction reject) {
            reject.callAsFunction(
              null,
              web.DOMException('Blocked by Safe Browsing.', 'AbortError'),
            );
          }).toJS,
        );
      }).toJS;
      return Future<JSObject>.value(handle).toJS;
    }).toJS;
    press('Sync');
    await settle();
    expect(find.text('Sync failed'), findsOneWidget);
    await tester.pumpWidget(const SizedBox()); // stops the auto-lock timer
  });
}
