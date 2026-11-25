import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'package:finanzas_app/data/datasources/finance_repository.dart';
import 'package:finanzas_app/data/models/budget_model.dart';
import 'package:finanzas_app/data/models/saving_goal_model.dart';
import 'package:finanzas_app/data/models/transaction_model.dart';
import 'package:finanzas_app/providers/finance_provider.dart';
import 'package:finanzas_app/views/home/home_screen.dart';
import 'package:finanzas_app/views/home/transactions_screen.dart';
import 'package:finanzas_app/views/transaction/add_transaction_sheet.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => initializeDateFormatting('es_MX', null));

  testWidgets('Ver todo abre el historial completo ordenado por fecha', (
    tester,
  ) async {
    final provider = await _createProvider(
      transactions: List.generate(
        6,
        (index) => _transaction(
          title: 'Movimiento ${index + 1}',
          date: DateTime(2026, 4, index + 1),
        ),
      ),
    );
    await tester.binding.setSurfaceSize(const Size(1000, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(_app(provider, HomeScreen(onOpenBudgets: () {})));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Ver todo'));
    await tester.tap(find.text('Ver todo'));
    await tester.pumpAndSettle();

    expect(find.text('Todos los movimientos'), findsOneWidget);
    expect(find.text('Movimiento 6'), findsOneWidget);
    expect(find.text('Movimiento 1'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Movimiento 6')).dy,
      lessThan(tester.getTopLeft(find.text('Movimiento 5')).dy),
    );

    await tester.pumpWidget(const SizedBox.shrink());
    provider.dispose();
  });

  testWidgets('la campanita muestra presupuestos que requieren atención', (
    tester,
  ) async {
    final now = DateTime.now();
    final provider = await _createProvider(
      transactions: [
        _transaction(title: 'Gasto cercano al límite', date: now, amount: 800),
      ],
      budgets: [
        BudgetModel(
          category: 'Alimentación',
          period:
              '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}',
          limitAmount: 1000,
        ),
      ],
    );
    await tester.binding.setSurfaceSize(const Size(1000, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(_app(provider, HomeScreen(onOpenBudgets: () {})));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Alertas de presupuesto'));
    await tester.pumpAndSettle();

    expect(find.text('Alertas de presupuesto'), findsOneWidget);
    expect(find.text('Cuidado · Alimentación'), findsOneWidget);
    expect(find.text('Ver presupuestos'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    provider.dispose();
  });

  testWidgets('el área amplia del monto enfoca el campo al tocarla', (
    tester,
  ) async {
    final provider = await _createProvider();
    await tester.binding.setSurfaceSize(const Size(1000, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(_app(provider, const AddTransactionSheet()));
    await tester.pumpAndSettle();

    final card = find.byKey(const ValueKey('transaction-amount-card'));
    final field = tester.widget<TextField>(
      find.byKey(const ValueKey('transaction-amount-input')),
    );
    expect(tester.getSize(card).width, greaterThan(300));
    await tester.tapAt(tester.getTopLeft(card) + const Offset(24, 20));
    await tester.pump();
    expect(field.focusNode!.hasFocus, isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    provider.dispose();
  });
}

Widget _app(FinanceProvider provider, Widget home) {
  return ChangeNotifierProvider.value(
    value: provider,
    child: MaterialApp(home: Scaffold(body: home)),
  );
}

Future<FinanceProvider> _createProvider({
  List<TransactionModel> transactions = const [],
  List<BudgetModel> budgets = const [],
}) async {
  final provider = FinanceProvider(
    repository: _FakeFinanceRepository(transactions, budgets),
    loadImmediately: false,
  );
  await provider.loadAllData();
  return provider;
}

TransactionModel _transaction({
  required String title,
  required DateTime date,
  double amount = 100,
}) {
  return TransactionModel(
    title: title,
    amount: amount,
    type: TransactionType.gasto,
    category: 'Alimentación',
    paymentMethod: 'Efectivo',
    date: date,
  );
}

class _FakeFinanceRepository implements FinanceRepository {
  _FakeFinanceRepository(this.transactions, this.budgets);

  final List<TransactionModel> transactions;
  final List<BudgetModel> budgets;

  @override
  Future<List<TransactionModel>> getAllTransactions() async => transactions;

  @override
  Future<List<BudgetModel>> getAllBudgets({String? period}) async =>
      budgets.where((budget) => budget.period == period).toList();

  @override
  Future<List<SavingGoalModel>> getAllGoals() async => [];

  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
