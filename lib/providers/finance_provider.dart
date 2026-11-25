import 'package:flutter/foundation.dart';
import '../data/datasources/database_helper.dart';
import '../data/datasources/finance_repository.dart';
import '../data/models/budget_model.dart';
import '../data/models/saving_goal_model.dart';
import '../data/models/transaction_model.dart';
import 'budget_usage.dart';

enum TransactionPeriod { daily, weekly, monthly }

class FinanceProvider extends ChangeNotifier {
  FinanceRepository _repository;

  List<TransactionModel> _transactions = [];
  List<BudgetModel> _budgets = [];
  List<SavingGoalModel> _goals = [];
  bool _isLoading = true;
  Object? _loadError;

  FinanceProvider({FinanceRepository? repository, bool loadImmediately = true})
    : _repository = repository ?? DatabaseHelper.instance,
      _isLoading = loadImmediately {
    if (loadImmediately) loadAllData();
  }

  List<TransactionModel> get transactions => List.unmodifiable(_transactions);
  List<BudgetModel> get budgets => List.unmodifiable(_budgets);
  List<SavingGoalModel> get goals => List.unmodifiable(_goals);
  bool get isLoading => _isLoading;
  Object? get loadError => _loadError;

  Future<void> loadAllData() async {
    _isLoading = true;
    _loadError = null;
    notifyListeners();
    try {
      await _reloadData();
    } catch (error, stackTrace) {
      _loadError = error;
      debugPrint('Error en loadAllData: $error\n$stackTrace');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> setRepository(FinanceRepository repository) async {
    if (identical(_repository, repository)) {
      await loadAllData();
      return;
    }
    _repository = repository;
    _transactions = [];
    _budgets = [];
    _goals = [];
    await loadAllData();
  }

  double get totalIncome => _sumTransactions(type: TransactionType.ingreso);

  double get totalExpense => _sumTransactions(type: TransactionType.gasto);

  double get availableBalance => totalIncome - totalExpense;

  double getExpenseByCategory(String category) =>
      getTotalsByCategory(type: TransactionType.gasto)[category] ?? 0;

  double getMonthlyExpenseByCategory(String category, DateTime month) =>
      getTotalsByCategory(
        type: TransactionType.gasto,
        start: DateTime(month.year, month.month),
        end: DateTime(month.year, month.month + 1),
      )[category] ??
      0;

  BudgetUsage getBudgetUsage(BudgetModel budget, DateTime month) {
    return assessBudgetUsage(
      spent: getMonthlyExpenseByCategory(budget.category, month),
      limit: budget.limitAmount,
    );
  }

  double getIncomeByCategory(String category) =>
      getTotalsByCategory(type: TransactionType.ingreso)[category] ?? 0;

  double get projectedMonthlyIncome {
    final recurringIncome = _transactions.where(
      (transaction) =>
          transaction.type == TransactionType.ingreso &&
          transaction.isRecurring,
    );
    return recurringIncome.fold(0.0, (sum, transaction) {
      final multiplier = switch (transaction.frequency) {
        'Semanal' => 4.33,
        'Quincenal' => 2.0,
        'Mensual' => 1.0,
        _ => 1.0,
      };
      return sum + transaction.amount * multiplier;
    });
  }

  List<TransactionModel> getTransactionsInRange({
    DateTime? start,
    DateTime? end,
    TransactionType? type,
  }) {
    _validateRange(start, end);
    return List.unmodifiable(
      _transactions.where((transaction) {
        return (type == null || transaction.type == type) &&
            (start == null || !transaction.date.isBefore(start)) &&
            (end == null || transaction.date.isBefore(end));
      }),
    );
  }

  Map<String, List<TransactionModel>> getTransactionsByCategory({
    DateTime? start,
    DateTime? end,
    TransactionType? type,
  }) {
    final grouped = <String, List<TransactionModel>>{};
    for (final transaction in getTransactionsInRange(
      start: start,
      end: end,
      type: type,
    )) {
      grouped.putIfAbsent(transaction.category, () => []).add(transaction);
    }
    return Map.unmodifiable({
      for (final entry in grouped.entries)
        entry.key: List<TransactionModel>.unmodifiable(entry.value),
    });
  }

  Map<String, double> getTotalsByCategory({
    DateTime? start,
    DateTime? end,
    TransactionType? type,
  }) {
    final totals = <String, double>{};
    for (final transaction in getTransactionsInRange(
      start: start,
      end: end,
      type: type,
    )) {
      totals.update(
        transaction.category,
        (total) => total + transaction.amount,
        ifAbsent: () => transaction.amount,
      );
    }
    return Map.unmodifiable(totals);
  }

  Map<DateTime, List<TransactionModel>> getTransactionsByPeriod({
    required TransactionPeriod period,
    DateTime? start,
    DateTime? end,
    TransactionType? type,
  }) {
    final grouped = <DateTime, List<TransactionModel>>{};
    for (final transaction in getTransactionsInRange(
      start: start,
      end: end,
      type: type,
    )) {
      final bucket = _periodStart(transaction.date, period);
      grouped.putIfAbsent(bucket, () => []).add(transaction);
    }
    final sortedKeys = grouped.keys.toList()..sort();
    return Map.unmodifiable({
      for (final key in sortedKeys)
        key: List<TransactionModel>.unmodifiable(grouped[key]!),
    });
  }

  Map<DateTime, double> getTotalsByPeriod({
    required TransactionPeriod period,
    DateTime? start,
    DateTime? end,
    TransactionType? type,
  }) {
    final totals = <DateTime, double>{};
    for (final transaction in getTransactionsInRange(
      start: start,
      end: end,
      type: type,
    )) {
      final bucket = _periodStart(transaction.date, period);
      totals.update(
        bucket,
        (total) => total + transaction.amount,
        ifAbsent: () => transaction.amount,
      );
    }
    final sortedKeys = totals.keys.toList()..sort();
    return Map.unmodifiable({for (final key in sortedKeys) key: totals[key]!});
  }

  Map<DateTime, double> getDailyExpenseTotals({
    DateTime? through,
    int days = 7,
  }) {
    if (days < 1) {
      throw ArgumentError.value(days, 'days', 'Must be greater than zero');
    }
    final lastDay = _dateOnly(through ?? DateTime.now());
    final firstDay = lastDay.subtract(Duration(days: days - 1));
    final totals = getTotalsByPeriod(
      period: TransactionPeriod.daily,
      start: firstDay,
      end: lastDay.add(const Duration(days: 1)),
      type: TransactionType.gasto,
    );
    return Map.unmodifiable({
      for (var index = 0; index < days; index++)
        firstDay.add(Duration(days: index)):
            totals[firstDay.add(Duration(days: index))] ?? 0,
    });
  }

  double getIncomeForRange({DateTime? start, DateTime? end}) =>
      _sumTransactions(type: TransactionType.ingreso, start: start, end: end);

  double getExpenseForRange({DateTime? start, DateTime? end}) =>
      _sumTransactions(type: TransactionType.gasto, start: start, end: end);

  double getBalanceForRange({DateTime? start, DateTime? end}) =>
      getIncomeForRange(start: start, end: end) -
      getExpenseForRange(start: start, end: end);

  Future<bool> addTransaction({
    required String title,
    required double amount,
    required TransactionType type,
    required String category,
    required String paymentMethod,
    required DateTime date,
    bool isRecurring = false,
    String? note,
    String frequency = 'Único / Eventual',
    String collectionDay = '',
    bool autoRegister = false,
    bool isNetAmount = true,
    double? grossAmount,
  }) async {
    final item = TransactionModel(
      title: title,
      amount: amount,
      type: type,
      category: category,
      paymentMethod: paymentMethod,
      date: date,
      isRecurring: isRecurring,
      note: note,
      frequency: frequency,
      collectionDay: collectionDay,
      autoRegister: autoRegister,
      isNetAmount: isNetAmount,
      grossAmount: grossAmount,
    );
    return _runMutation(
      () => _repository.insertTransaction(item),
      'Error al guardar transacción',
    );
  }

  Future<bool> updateTransaction(TransactionModel transaction) {
    return _runMutation(
      () => _repository.updateTransaction(transaction),
      'Error al actualizar transacción',
    );
  }

  Future<bool> deleteTransaction(int id) {
    return _runMutation(
      () => _repository.deleteTransaction(id),
      'Error al eliminar transacción',
    );
  }

  Future<bool> saveBudget(BudgetModel budget) {
    return _runMutation(
      () => _repository.insertOrUpdateBudget(budget),
      'Error al guardar presupuesto',
    );
  }

  Future<bool> deleteBudget(int id) {
    return _runMutation(
      () => _repository.deleteBudget(id),
      'Error al eliminar presupuesto',
    );
  }

  Future<bool> addSavingGoal(SavingGoalModel goal) {
    return _runMutation(
      () => _repository.insertSavingGoal(goal),
      'Error al guardar meta',
    );
  }

  Future<bool> updateSavingGoal(SavingGoalModel goal) {
    return _runMutation(
      () => _repository.updateSavingGoal(goal),
      'Error al actualizar meta',
    );
  }

  Future<bool> deleteSavingGoal(int id) {
    return _runMutation(
      () => _repository.deleteSavingGoal(id),
      'Error al eliminar meta',
    );
  }

  Future<bool> _runMutation(
    Future<int> Function() operation,
    String errorMessage,
  ) async {
    int affectedRows;
    try {
      affectedRows = await operation();
    } catch (error, stackTrace) {
      _loadError = error;
      debugPrint('$errorMessage: $error\n$stackTrace');
      notifyListeners();
      return false;
    }
    if (affectedRows == 0) return false;

    try {
      await _reloadData();
      _loadError = null;
    } catch (error, stackTrace) {
      _loadError = error;
      debugPrint(
        'Error al actualizar el estado financiero: $error\n$stackTrace',
      );
    } finally {
      notifyListeners();
    }
    return true;
  }

  Future<void> _reloadData() async {
    final transactions = await _repository.getAllTransactions();
    final budgets = await _repository.getAllBudgets(
      period: _monthKey(DateTime.now()),
    );
    final goals = await _repository.getAllGoals();

    _transactions = transactions;
    _budgets = budgets;
    _goals = goals;
  }

  double _sumTransactions({
    TransactionType? type,
    DateTime? start,
    DateTime? end,
  }) {
    return getTransactionsInRange(
      start: start,
      end: end,
      type: type,
    ).fold(0.0, (sum, transaction) => sum + transaction.amount);
  }

  static DateTime _periodStart(DateTime date, TransactionPeriod period) {
    final day = _dateOnly(date);
    return switch (period) {
      TransactionPeriod.daily => day,
      TransactionPeriod.weekly => day.subtract(
        Duration(days: day.weekday - DateTime.monday),
      ),
      TransactionPeriod.monthly => DateTime(day.year, day.month),
    };
  }

  static DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  static void _validateRange(DateTime? start, DateTime? end) {
    if (start != null && end != null && end.isBefore(start)) {
      throw ArgumentError('The end date must not be before the start date.');
    }
  }

  static String _monthKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}';
}
