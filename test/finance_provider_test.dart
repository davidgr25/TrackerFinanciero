import 'package:flutter_test/flutter_test.dart';
import 'package:finanzas_app/data/datasources/finance_repository.dart';
import 'package:finanzas_app/data/models/budget_model.dart';
import 'package:finanzas_app/data/models/saving_goal_model.dart';
import 'package:finanzas_app/data/models/transaction_model.dart';
import 'package:finanzas_app/providers/finance_provider.dart';

void main() {
  group('FinanceProvider', () {
    late _FakeFinanceRepository repository;
    late FinanceProvider provider;

    setUp(() async {
      repository = _FakeFinanceRepository([
        _transaction(
          id: 1,
          amount: 100,
          type: TransactionType.gasto,
          category: 'Alimentación',
          date: DateTime(2026, 3, 2, 10),
        ),
        _transaction(
          id: 2,
          amount: 50,
          type: TransactionType.gasto,
          category: 'Alimentación',
          date: DateTime(2026, 3, 3, 10),
        ),
        _transaction(
          id: 3,
          amount: 200,
          type: TransactionType.gasto,
          category: 'Transporte',
          date: DateTime(2026, 3, 9, 10),
        ),
        _transaction(
          id: 4,
          amount: 500,
          type: TransactionType.ingreso,
          category: 'Nómina',
          date: DateTime(2026, 3, 3, 10),
        ),
        _transaction(
          id: 5,
          amount: 70,
          type: TransactionType.gasto,
          category: 'Alimentación',
          date: DateTime(2026, 2, 28, 10),
        ),
      ]);
      provider = FinanceProvider(
        repository: repository,
        loadImmediately: false,
      );
      await provider.loadAllData();
    });

    test('calcula balance neto e ingresos y gastos por rango', () {
      expect(provider.totalIncome, 500);
      expect(provider.totalExpense, 420);
      expect(provider.availableBalance, 80);
      expect(
        provider.getBalanceForRange(
          start: DateTime(2026, 3),
          end: DateTime(2026, 4),
        ),
        150,
      );
    });

    test('agrupa movimientos por categoría dentro del rango', () {
      expect(
        provider.getTotalsByCategory(
          start: DateTime(2026, 3),
          end: DateTime(2026, 4),
          type: TransactionType.gasto,
        ),
        {'Alimentación': 150, 'Transporte': 200},
      );
      expect(
        provider
            .getTransactionsByCategory(
              start: DateTime(2026, 3),
              end: DateTime(2026, 4),
            )['Alimentación']
            ?.length,
        2,
      );
    });

    test('agrupa totales por día, semana y mes', () {
      expect(
        provider.getTotalsByPeriod(
          period: TransactionPeriod.daily,
          type: TransactionType.gasto,
        ),
        {
          DateTime(2026, 2, 28): 70,
          DateTime(2026, 3, 2): 100,
          DateTime(2026, 3, 3): 50,
          DateTime(2026, 3, 9): 200,
        },
      );
      expect(
        provider.getTotalsByPeriod(
          period: TransactionPeriod.weekly,
          type: TransactionType.gasto,
        ),
        {
          DateTime(2026, 2, 23): 70,
          DateTime(2026, 3, 2): 150,
          DateTime(2026, 3, 9): 200,
        },
      );
      expect(
        provider.getTotalsByPeriod(
          period: TransactionPeriod.monthly,
          type: TransactionType.gasto,
        ),
        {DateTime(2026, 2): 70, DateTime(2026, 3): 350},
      );
    });

    test(
      'rellena días sin movimientos y refresca tras agregar movimiento',
      () async {
        final dailyTotals = provider.getDailyExpenseTotals(
          through: DateTime(2026, 3, 3),
          days: 3,
        );
        expect(dailyTotals.values, [0, 100, 50]);

        var notifications = 0;
        provider.addListener(() => notifications++);
        final added = await provider.addTransaction(
          title: 'Café',
          amount: 25,
          type: TransactionType.gasto,
          category: 'Alimentación',
          paymentMethod: 'Efectivo',
          date: DateTime(2026, 3, 4),
        );

        expect(added, isTrue);
        expect(provider.totalExpense, 445);
        expect(notifications, 1);
      },
    );

    test('rechaza rangos invertidos y cantidades de días inválidas', () {
      expect(
        () => provider.getExpenseForRange(
          start: DateTime(2026, 4),
          end: DateTime(2026, 3),
        ),
        throwsArgumentError,
      );
      expect(
        () => provider.getDailyExpenseTotals(days: 0),
        throwsArgumentError,
      );
    });
  });
}

TransactionModel _transaction({
  required int id,
  required double amount,
  required TransactionType type,
  required String category,
  required DateTime date,
}) {
  return TransactionModel(
    id: id,
    title: category,
    amount: amount,
    type: type,
    category: category,
    paymentMethod: 'Efectivo',
    date: date,
  );
}

class _FakeFinanceRepository implements FinanceRepository {
  _FakeFinanceRepository(this.transactions);

  final List<TransactionModel> transactions;
  final List<BudgetModel> budgets = [];
  final List<SavingGoalModel> goals = [];
  int _nextTransactionId = 6;

  @override
  Future<List<TransactionModel>> getAllTransactions() async =>
      List.of(transactions);

  @override
  Future<List<BudgetModel>> getAllBudgets({String? period}) async =>
      budgets.where((budget) => budget.period == period).toList();

  @override
  Future<List<SavingGoalModel>> getAllGoals() async => List.of(goals);

  @override
  Future<int> insertTransaction(TransactionModel item) async {
    transactions.add(_withId(item, _nextTransactionId++));
    return transactions.last.id!;
  }

  @override
  Future<int> updateTransaction(TransactionModel item) async {
    final index = transactions.indexWhere(
      (transaction) => transaction.id == item.id,
    );
    if (index < 0) return 0;
    transactions[index] = item;
    return 1;
  }

  @override
  Future<int> deleteTransaction(int id) async {
    final count = transactions.length;
    transactions.removeWhere((transaction) => transaction.id == id);
    return count - transactions.length;
  }

  @override
  Future<int> insertOrUpdateBudget(BudgetModel budget) async {
    budgets.removeWhere(
      (item) =>
          item.category == budget.category && item.period == budget.period,
    );
    budgets.add(budget);
    return 1;
  }

  @override
  Future<int> deleteBudget(int id) async {
    final count = budgets.length;
    budgets.removeWhere((budget) => budget.id == id);
    return count - budgets.length;
  }

  @override
  Future<int> insertSavingGoal(SavingGoalModel goal) async {
    goals.add(goal);
    return goals.length;
  }

  @override
  Future<int> updateSavingGoal(SavingGoalModel goal) async {
    final index = goals.indexWhere((item) => item.id == goal.id);
    if (index < 0) return 0;
    goals[index] = goal;
    return 1;
  }

  @override
  Future<int> deleteSavingGoal(int id) async {
    final count = goals.length;
    goals.removeWhere((goal) => goal.id == id);
    return count - goals.length;
  }

  TransactionModel _withId(TransactionModel item, int id) => TransactionModel(
    id: id,
    title: item.title,
    amount: item.amount,
    type: item.type,
    category: item.category,
    paymentMethod: item.paymentMethod,
    date: item.date,
    isRecurring: item.isRecurring,
    note: item.note,
    frequency: item.frequency,
    collectionDay: item.collectionDay,
    autoRegister: item.autoRegister,
    isNetAmount: item.isNetAmount,
    grossAmount: item.grossAmount,
  );
}
