import 'package:flutter_test/flutter_test.dart';

import 'package:huella_sonora/main.dart';

void main() {
  testWidgets('App arranca sin errores', (WidgetTester tester) async {
    await tester.pumpWidget(const HuellaSonoraApp());
    expect(find.text('HUELLA SONORA'), findsOneWidget);
  });
}
