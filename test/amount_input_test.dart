import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_manager/models/item.dart';
import 'package:life_manager/modules/budget/budget_module.dart';
import 'package:life_manager/widgets/item_editor.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'v2_helpers.dart';

void main() {
  testWidgets('monthly income saves the complete grouped amount', (
    tester,
  ) async {
    await pumpV2(
      tester,
      Scaffold(
        body: Builder(
          builder: (context) => const BudgetModule().buildSettings(context)!,
        ),
      ),
    );
    const income = '60,000';
    for (var i = 1; i <= income.length; i++) {
      await tester.enterText(
        find.byType(TextField).first,
        income.substring(0, i),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getDouble('monthly_salary'), 60000);
  });

  testWidgets('invalid optional amount keeps the editor open', (tester) async {
    await pumpV2(
      tester,
      Consumer(
        builder: (context, ref, _) => Scaffold(
          body: TextButton(
            onPressed: () => showItemEditor(context, ref, ItemKind.deal),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Lunch');
    final amount = find.widgetWithText(TextField, 'Amount (৳, optional)');
    await tester.enterText(amount, '1.5k');
    final save = find.text('Add Dealing');
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid amount.'), findsOneWidget);
    expect(save, findsOneWidget);
    await tester.enterText(amount, '');
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid amount.'), findsNothing);
  });
}
