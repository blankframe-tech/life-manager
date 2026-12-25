import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_manager/modules/budget/budget_module.dart';
import 'package:life_manager/providers/providers.dart';

import 'v2_helpers.dart';

void main() {
  // The iPhone number pad has no return key, so this never submits a field.
  testWidgets('income and split are saved as they are typed', (tester) async {
    await pumpV2(
      tester,
      Scaffold(
        body: Builder(
          builder: (context) => const BudgetModule().buildSettings(context)!,
        ),
      ),
    );
    final ref = ProviderScope.containerOf(tester.element(find.byType(Scaffold)));
    Future<void> type(String label, String text) async {
      await tester.enterText(find.widgetWithText(TextField, label), text);
      await tester.pump();
    }

    await type('Monthly income (৳)', '90000');
    expect(ref.read(monthlySalaryProvider), 90000);

    await type('Needs %', '50');
    await type('Wants %', '20');
    expect(ref.read(budgetSplitProvider).needs, 0.65,
        reason: 'a split that does not add up to 100 is not saved');
    await type('Savings %', '30');
    final split = ref.read(budgetSplitProvider);
    expect((split.needs, split.wants, split.savings), (0.5, 0.2, 0.3));
    expect(
      ref.read(sharedPreferencesProvider).getDouble('budget_split_savings'),
      0.3,
    );
  });
}
