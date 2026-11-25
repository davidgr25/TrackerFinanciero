// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'package:finanzas_app/data/datasources/api_client.dart';
import 'package:finanzas_app/main.dart';
import 'package:finanzas_app/providers/auth_provider.dart';
import 'package:finanzas_app/providers/finance_provider.dart';

void main() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es_MX', null);

  testWidgets('muestra el acceso y la opción de usar SQLite localmente', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(
            create: (_) => FinanceProvider(loadImmediately: false),
          ),
          ChangeNotifierProvider(
            create: (_) =>
                AuthProvider(apiClient: _TestApiClient())..initialize(),
          ),
        ],
        child: const PersonalFinanceApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bienvenido'), findsOneWidget);
    expect(find.text('Iniciar sesión'), findsOneWidget);
    expect(find.text('Continuar solo en este dispositivo'), findsOneWidget);
  });
}

class _TestApiClient extends ApiClient {
  @override
  Future<String?> readToken() async => null;
}
