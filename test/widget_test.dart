import 'package:flutter_test/flutter_test.dart';
import 'package:sapience_admin_flutter/main.dart';

void main() {
  testWidgets('SapienceAdminApp renders cleanly', (WidgetTester tester) async {
    await tester.pumpWidget(const SapienceAdminApp());
    expect(find.byType(SapienceAdminApp), findsOneWidget);
  });
}
