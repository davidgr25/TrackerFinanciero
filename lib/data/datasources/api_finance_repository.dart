import '../models/budget_model.dart';
import '../models/saving_goal_model.dart';
import '../models/transaction_model.dart';
import 'api_client.dart';
import 'finance_repository.dart';

class ApiFinanceRepository implements FinanceRepository {
  final ApiClient _client;
  final Map<int, String> _transactionIds = {};
  final Map<int, String> _budgetIds = {};
  final Map<int, String> _goalIds = {};

  ApiFinanceRepository(this._client);

  @override
  Future<List<TransactionModel>> getAllTransactions() async {
    final rows = await _getRows('/api/transactions');
    _transactionIds.clear();
    return [
      for (var index = 0; index < rows.length; index++)
        _transactionFromJson(rows[index], index + 1),
    ];
  }

  @override
  Future<List<BudgetModel>> getAllBudgets({String? period}) async {
    final path = period == null
        ? '/api/budgets'
        : '/api/budgets?period=${Uri.encodeQueryComponent(period)}';
    final rows = await _getRows(path);
    _budgetIds.clear();
    return [
      for (var index = 0; index < rows.length; index++)
        _budgetFromJson(rows[index], index + 1),
    ];
  }

  @override
  Future<List<SavingGoalModel>> getAllGoals() async {
    final rows = await _getRows('/api/goals');
    _goalIds.clear();
    return [
      for (var index = 0; index < rows.length; index++)
        _goalFromJson(rows[index], index + 1),
    ];
  }

  @override
  Future<int> insertTransaction(TransactionModel item) async {
    await _client.postAuthenticated(
      '/api/transactions',
      _transactionPayload(item),
    );
    return 1;
  }

  @override
  Future<int> updateTransaction(TransactionModel item) async {
    final remoteId = item.remoteId;
    if (remoteId == null) {
      throw StateError('La transacción remota no tiene identificador.');
    }
    await _client.put('/api/transactions/$remoteId', _transactionPayload(item));
    return 1;
  }

  @override
  Future<int> deleteTransaction(int id) async {
    await _client.delete(
      '/api/transactions/${_requiredId(_transactionIds, id)}',
    );
    return 1;
  }

  @override
  Future<int> insertOrUpdateBudget(BudgetModel budget) async {
    final payload = {
      'category': budget.category,
      'period': budget.period,
      'limitAmount': budget.limitAmount,
    };
    if (budget.remoteId == null) {
      await _client.postAuthenticated('/api/budgets', payload);
    } else {
      await _client.put('/api/budgets/${budget.remoteId}', payload);
    }
    return 1;
  }

  @override
  Future<int> deleteBudget(int id) async {
    await _client.delete('/api/budgets/${_requiredId(_budgetIds, id)}');
    return 1;
  }

  @override
  Future<int> insertSavingGoal(SavingGoalModel goal) async {
    await _client.postAuthenticated('/api/goals', _goalPayload(goal));
    return 1;
  }

  @override
  Future<int> updateSavingGoal(SavingGoalModel goal) async {
    final remoteId = goal.remoteId;
    if (remoteId == null) {
      throw StateError('La meta remota no tiene identificador.');
    }
    await _client.put('/api/goals/$remoteId', _goalPayload(goal));
    return 1;
  }

  @override
  Future<int> deleteSavingGoal(int id) async {
    await _client.delete('/api/goals/${_requiredId(_goalIds, id)}');
    return 1;
  }

  Future<List<Map<String, dynamic>>> _getRows(String path) async {
    final response = await _client.get(path);
    if (response is! List<dynamic>) {
      throw const ApiException('La API devolvió una lista no válida.');
    }
    return response.map((row) {
      if (row is! Map<String, dynamic>) {
        throw const ApiException('La API devolvió un registro no válido.');
      }
      return row;
    }).toList();
  }

  TransactionModel _transactionFromJson(Map<String, dynamic> row, int localId) {
    final remoteId = row['id'] as String;
    _transactionIds[localId] = remoteId;
    return TransactionModel.fromMap({
      'id': localId,
      'remote_id': remoteId,
      'title': row['title'],
      'amount': row['amount'],
      'type': row['type'],
      'category': row['category'],
      'payment_method': row['paymentMethod'],
      'date': row['date'],
      'is_recurring': row['isRecurring'] == true ? 1 : 0,
      'note': row['note'],
      'frequency': row['frequency'],
      'collection_day': row['collectionDay'],
      'auto_register': row['autoRegister'] == true ? 1 : 0,
      'is_net_amount': row['isNetAmount'] == true ? 1 : 0,
      'gross_amount': row['grossAmount'],
    });
  }

  BudgetModel _budgetFromJson(Map<String, dynamic> row, int localId) {
    final remoteId = row['id'] as String;
    _budgetIds[localId] = remoteId;
    return BudgetModel.fromMap({
      'id': localId,
      'remote_id': remoteId,
      'category': row['category'],
      'period': row['period'],
      'limit_amount': row['limitAmount'],
    });
  }

  SavingGoalModel _goalFromJson(Map<String, dynamic> row, int localId) {
    final remoteId = row['id'] as String;
    _goalIds[localId] = remoteId;
    return SavingGoalModel.fromMap({
      'id': localId,
      'remote_id': remoteId,
      'title': row['title'],
      'current_amount': row['currentAmount'],
      'target_amount': row['targetAmount'],
      'target_date': row['targetDate'],
      'goal_type': row['type'],
      'monthly_amount': row['monthlyAmount'],
      'annual_interest_rate': row['annualInterestRate'],
    });
  }

  Map<String, Object?> _transactionPayload(TransactionModel item) => {
    'title': item.title,
    'amount': item.amount,
    'type': item.type.name,
    'category': item.category,
    'paymentMethod': item.paymentMethod,
    'date': item.date.toUtc().toIso8601String(),
    'isRecurring': item.isRecurring,
    'note': item.note,
    'frequency': item.frequency,
    'collectionDay': item.collectionDay,
    'autoRegister': item.autoRegister,
    'isNetAmount': item.isNetAmount,
    'grossAmount': item.grossAmount,
  };

  Map<String, Object?> _goalPayload(SavingGoalModel goal) => {
    'title': goal.title,
    'currentAmount': goal.currentAmount,
    'targetAmount': goal.targetAmount,
    'targetDate': goal.targetDate.toUtc().toIso8601String(),
    'type': goal.type.name,
    'monthlyAmount': goal.monthlyAmount,
    'annualInterestRate': goal.annualInterestRate,
  };

  String _requiredId(Map<int, String> ids, int localId) {
    final remoteId = ids[localId];
    if (remoteId == null) {
      throw StateError('No se encontró el identificador remoto $localId.');
    }
    return remoteId;
  }
}
