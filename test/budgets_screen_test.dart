import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:finanzas_app/data/datasources/finance_repository.dart';
import 'package:finanzas_app/data/models/budget_model.dart';
import 'package:finanzas_app/data/models/saving_goal_model.dart';
import 'package:finanzas_app/data/models/transaction_model.dart';
import 'package:finanzas_app/providers/finance_provider.dart';
import 'package:finanzas_app/views/budgets/budgets_screen.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await initializeDateFormatting('es_MX', null);
  });

  testWidgets('crea presupuesto mensual desde la pantalla', (tester) async {
    final repository = _BudgetTestRepository();
    final provider = FinanceProvider(
      repository: repository,
      loadImmediately: false,
    );
    await provider.loadAllData();

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: BudgetsScreen()),
      ),
    );

    await tester.tap(find.byTooltip('Agregar presupuesto'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '1500');
    await tester.tap(find.text('Crear'));
    await tester.pumpAndSettle();

    expect(provider.budgets, hasLength(1));
    expect(provider.budgets.single.category, 'Alimentación');
    expect(provider.budgets.single.limitAmount, 1500);
    expect(find.text('Presupuesto creado'), findsOneWidget);
  });

  testWidgets('edita y elimina un presupuesto desde sus acciones', (
    tester,
  ) async {
    final repository = _BudgetTestRepository([
      BudgetModel(
        id: 1,
        remoteId: '4c4a03e7-9187-4e29-a088-67043c3f13c1',
        category: 'Alimentación',
        limitAmount: 1000,
      ),
    ]);
    final provider = FinanceProvider(
      repository: repository,
      loadImmediately: false,
    );
    await provider.loadAllData();

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: BudgetsScreen()),
      ),
    );

    await tester.tap(find.byTooltip('Acciones de Alimentación'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Editar'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '1800');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(provider.budgets.single.limitAmount, 1800);
    expect(
      repository.lastSavedBudget?.remoteId,
      '4c4a03e7-9187-4e29-a088-67043c3f13c1',
    );
    expect(find.text('Presupuesto actualizado'), findsOneWidget);

    await tester.tap(find.byTooltip('Acciones de Alimentación'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eliminar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eliminar').last);
    await tester.pumpAndSettle();

    expect(provider.budgets, isEmpty);
    expect(
      find.text('Aún no tienes presupuestos para este mes.'),
      findsOneWidget,
    );
  });

  testWidgets('valida el límite antes de guardar', (tester) async {
    final provider = FinanceProvider(
      repository: _BudgetTestRepository(),
      loadImmediately: false,
    );
    await provider.loadAllData();

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: BudgetsScreen()),
      ),
    );
    await tester.tap(find.byTooltip('Agregar presupuesto'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Crear'));
    await tester.pumpAndSettle();

    expect(find.text('Ingresa un límite válido mayor a 0'), findsOneWidget);
    expect(provider.budgets, isEmpty);
  });
}

class _BudgetTestRepository implements FinanceRepository {
  _BudgetTestRepository([List<BudgetModel>? budgets]) : budgets = budgets ?? [];

  final List<BudgetModel> budgets;
  final List<TransactionModel> transactions = [];
  final List<SavingGoalModel> goals = [];
  BudgetModel? lastSavedBudget;
  var _nextId = 1;

  @override
  Future<List<TransactionModel>> getAllTransactions() async => transactions;

  @override
  Future<List<BudgetModel>> getAllBudgets({String? period}) async => budgets
      .where((budget) => period == null || budget.period == period)
      .toList();

  @override
  Future<List<SavingGoalModel>> getAllGoals() async => goals;

  @override
  Future<int> insertTransaction(TransactionModel item) async => 1;

  @override
  Future<int> updateTransaction(TransactionModel item) async => 1;

  @override
  Future<int> deleteTransaction(int id) async => 1;

  @override
  Future<int> insertOrUpdateBudget(BudgetModel budget) async {
    lastSavedBudget = budget;
    final index = budgets.indexWhere(
      (existing) =>
          existing.id == budget.id ||
          (existing.category == budget.category &&
              existing.period == budget.period),
    );
    final saved = BudgetModel(
      id: index >= 0 ? budgets[index].id : budget.id ?? _nextId++,
      remoteId: budget.remoteId,
      category: budget.category,
      period: budget.period,
      limitAmount: budget.limitAmount,
    );
    if (index >= 0) {
      budgets[index] = saved;
    } else {
      budgets.add(saved);
    }
    return saved.id!;
  }

  @override
  Future<int> deleteBudget(int id) async {
    final count = budgets.length;
    budgets.removeWhere((budget) => budget.id == id);
    return count - budgets.length;
  }

  @override
  Future<int> insertSavingGoal(SavingGoalModel goal) async => 1;

  @override
  Future<int> updateSavingGoal(SavingGoalModel goal) async => 1;

  @override
  Future<int> deleteSavingGoal(int id) async => 1;
}
