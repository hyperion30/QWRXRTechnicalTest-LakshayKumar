import 'package:flutter_test/flutter_test.dart';

import 'package:qwr_companion/main.dart';

void main() {
  testWidgets('shows the companion navigation screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const QWRApp());

    expect(find.text('QWR Companion'), findsOneWidget);
    expect(find.text('XR Navigation Companion'), findsOneWidget);
    expect(find.text('Send Destination'), findsOneWidget);
    expect(find.text('Bluetooth idle'), findsOneWidget);
  });
}
