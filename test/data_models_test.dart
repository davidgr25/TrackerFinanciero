import 'package:flutter_test/flutter_test.dart';
import 'package:finanzas_app/data/models/budget_model.dart';
import 'package:finanzas_app/data/models/category_model.dart';
import 'package:finanzas_app/data/models/saving_goal_model.dart';
import 'package:finanzas_app/data/models/transaction_model.dart';

void main() {
  group('Modelos de persistencia', () {
    test('categoría conserva nombre y tipo', () {
      const category = CategoryModel(
        id: 4,
        name: 'Transporte',
        type: TransactionType.gasto,
      );

      expect(CategoryModel.fromMap(category.toMap()).name, 'Transporte');
      expect(
        CategoryModel.fromMap(category.toMap()).type,
        TransactionType.gasto,
      );
    });

    test('presupuesto conserva su periodo mensual', () {
      final budget = BudgetModel(
        id: 2,
        category: 'Alimentación',
        period: '2026-11',
        limitAmount: 4500,
      );

      final restored = BudgetModel.fromMap(budget.toMap());
      expect(restored.category, 'Alimentación');
      expect(restored.period, '2026-11');
      expect(restored.limitAmount, 4500);
    });

    test('meta conserva los campos de proyección de deuda', () {
      final goal = SavingGoalModel(
        id: 3,
        title: 'Tarjeta',
        currentAmount: 8000,
        targetAmount: 12000,
        targetDate: DateTime(2027, 11),
        type: SavingGoalType.deuda,
        monthlyAmount: 1500,
        annualInterestRate: 24,
      );

      final restored = SavingGoalModel.fromMap(goal.toMap());
      expect(restored.type, SavingGoalType.deuda);
      expect(restored.currentAmount, 8000);
      expect(restored.monthlyAmount, 1500);
      expect(restored.annualInterestRate, 24);
    });

    test('datos antiguos de meta se interpretan como ahorro', () {
      final goal = SavingGoalModel.fromMap({
        'id': 1,
        'title': 'Fondo',
        'current_amount': 100,
        'target_amount': 500,
        'target_date': '2027-01-01T00:00:00.000',
      });

      expect(goal.type, SavingGoalType.ahorro);
      expect(goal.monthlyAmount, 0);
      expect(goal.annualInterestRate, 0);
    });
  });
}
