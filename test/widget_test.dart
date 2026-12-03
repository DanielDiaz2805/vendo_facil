import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vendo_facil/app.dart';
import 'package:vendo_facil/core/format.dart';
import 'package:vendo_facil/core/whatsapp.dart';
import 'package:vendo_facil/data/store.dart';

void main() {
  group('formato', () {
    test('dinero en pesos', () {
      expect(money(0), r'$0');
      expect(money(950), r'$950');
      expect(money(45000), r'$45.000');
      expect(money(1234567), r'$1.234.567');
      expect(money(-15000), r'-$15.000');
      expect(parseMoney(r'$ 45.000'), 45000);
    });

    test('celular con indicativo', () {
      expect(normalizePhone('300 123 4567', '57'), '573001234567');
      expect(normalizePhone('+57 300 123 4567', '57'), '573001234567');
      expect(normalizePhone('', '57'), '');
    });

    test('iniciales', () {
      expect(initials('Marta Lucía Gómez'), 'MG');
      expect(initials('Paola'), 'P');
    });
  });

  group('cuentas con datos de ejemplo', () {
    late AppStore store;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      store = await AppStore.load();
    });

    test('saldo de Marta = pedidos - abonos', () {
      // 207.000 + 16.000 + 51.500 - 150.000
      expect(store.balanceOf('k_marta'), 124500);
    });

    test('resumen de campaña suma por producto', () {
      final s = store.summaryOf('c_nat17');
      expect(s.orders.length, 3);
      expect(s.sales, 51500 + 139000 + 60000);
      expect(s.products.length, 4);
    });

    test('sugiere recompras vencidas', () {
      expect(store.restockSuggestions, isNotEmpty);
    });
  });

  testWidgets('la app arranca y muestra el inicio', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = await AppStore.load();
    await tester.pumpWidget(VendoFacilApp(store: store));
    await tester.pumpAndSettle();
    expect(find.text('Por cobrar'), findsOneWidget);
    expect(find.text('Próximos cierres'), findsOneWidget);
  });
}
