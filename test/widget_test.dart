import 'package:flutter_test/flutter_test.dart';
import 'package:hyell_wallet/app.dart';

void main() {
  testWidgets('HYELL Wallet app launches successfully', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const HyellWalletApp());

    // Allow the splash screen's 3-second timer to complete.
    await tester.pump(const Duration(seconds: 3));

    // Process any resulting navigation or animations.
    await tester.pump();

    expect(tester.takeException(), isNull);
  });
}
