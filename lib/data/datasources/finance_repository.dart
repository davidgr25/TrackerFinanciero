import '../models/budget_model.dart';
import '../models/saving_goal_model.dart';
import '../models/transaction_model.dart';

abstract interface class FinanceRepository {
  Future<List<TransactionModel>> getAllTransactions();

  Future<List<BudgetModel>> getAllBudgets({String? period});

  Future<List<SavingGoalModel>> getAllGoals();

  Future<int> insertTransaction(TransactionModel item);

  Future<int> updateTransaction(TransactionModel item);

  Future<int> deleteTransaction(int id);

  Future<int> insertOrUpdateBudget(BudgetModel budget);

  Future<int> deleteBudget(int id);

  Future<int> insertSavingGoal(SavingGoalModel goal);

  Future<int> updateSavingGoal(SavingGoalModel goal);

  Future<int> deleteSavingGoal(int id);
}
