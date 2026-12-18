import 'package:flutter_test/flutter_test.dart';
import 'package:ezan_vakti/main.dart';

void main() {
  testWidgets('Uygulama acilis smoke testi', (WidgetTester tester) async {
    await tester.pumpWidget(const AcilisGecisUygulamasi());
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(AcilisGecisUygulamasi), findsOneWidget);
  });
}