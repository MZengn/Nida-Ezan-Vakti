import 'package:flutter_test/flutter_test.dart';
import 'package:ezan_vakti/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Uygulama acilis smoke testi', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'ilkAcilisSehirSecildi': false,
    });

    await tester.pumpWidget(const AcilisGecisUygulamasi());
    await tester.pump();

    expect(find.byType(AcilisGecisUygulamasi), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 1500));
  });
}