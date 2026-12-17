import 'package:flutter_test/flutter_test.dart';
import 'package:danzas_cusco_ar/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const DanzasCuscoApp());
    await tester.pump();
    expect(find.byType(DanzasCuscoApp), findsOneWidget);
  });
}
