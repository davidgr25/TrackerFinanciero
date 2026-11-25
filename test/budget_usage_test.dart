import 'package:flutter_test/flutter_test.dart';
import 'package:finanzas_app/providers/budget_usage.dart';

void main() {
  group('Umbrales de presupuesto', () {
    test('menos de 75% permanece en control', () {
      expect(
        assessBudgetUsage(spent: 749.9, limit: 1000).status,
        BudgetStatus.controlled,
      );
    });

    test('75% y hasta 90% inclusive muestran cuidado', () {
      expect(
        assessBudgetUsage(spent: 750, limit: 1000).status,
        BudgetStatus.warning,
      );
      expect(
        assessBudgetUsage(spent: 900, limit: 1000).status,
        BudgetStatus.warning,
      );
    });

    test('más de 90% muestra excedido, aunque no se supere el límite', () {
      expect(
        assessBudgetUsage(spent: 900.01, limit: 1000).status,
        BudgetStatus.exceeded,
      );
      final usage = assessBudgetUsage(spent: 1200, limit: 1000);
      expect(usage.status, BudgetStatus.exceeded);
      expect(usage.percentage, 120);
      expect(usage.progress, 1);
    });

    test('un límite cero solo se excede cuando hay gasto', () {
      expect(
        assessBudgetUsage(spent: 0, limit: 0).status,
        BudgetStatus.controlled,
      );
      final usage = assessBudgetUsage(spent: 1, limit: 0);
      expect(usage.status, BudgetStatus.exceeded);
      expect(usage.progress, 1);
    });
  });
}
