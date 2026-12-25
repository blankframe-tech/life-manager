import 'package:flutter_test/flutter_test.dart';
import 'package:life_manager/screens/onboarding_screen.dart';

import 'v2_helpers.dart';

void main() {
  testWidgets('onboarding says phone backups miss the data and names the vault',
      (tester) async {
    await pumpV2(tester, const OnboardingScreen());
    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Phone backups do not include your data'),
        findsOneWidget);
    expect(find.textContaining('Settings › Data & Vault'), findsOneWidget);
  });
}
