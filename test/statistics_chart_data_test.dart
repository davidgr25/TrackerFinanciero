import 'package:flutter_test/flutter_test.dart';
import 'package:finanzas_app/data/models/transaction_model.dart';
import 'package:finanzas_app/views/statistics/statistics_chart_data.dart';

void main() {
  group('Distribución de gastos por categoría', () {
    test('incluye todas las categorías con gasto y calcula porcentajes', () {
      final shares = buildExpenseCategoryShares({
        'Alimentación': 60,
        'Transporte': 40,
        'Salud': 0,
        'Educación': 20,
      });

      expect(shares.map((share) => share.category), [
        'Alimentación',
        'Transporte',
        'Educación',
      ]);
      expect(shares[0].percentage, 50);
      expect(shares[1].percentage, closeTo(100 / 3, 0.000001));
      expect(shares[2].percentage, closeTo(100 / 6, 0.000001));
      expect(
        shares.fold<double>(0, (sum, share) => sum + share.percentage),
        closeTo(100, 0.000001),
      );
    });

    test('no genera secciones para totales vacíos o no positivos', () {
      expect(buildExpenseCategoryShares({}), isEmpty);
      expect(buildExpenseCategoryShares({'Salud': 0, 'Ocio': -2}), isEmpty);
    });
  });

  group('Comparación temporal de gastos', () {
    final transactions = [
      _expense(10, DateTime(2026, 1, 31)),
      _expense(10, DateTime(2026, 2, 1, 10)),
      _expense(20, DateTime(2026, 2, 2)),
      _expense(30, DateTime(2026, 2, 8, 23, 59)),
      _expense(40, DateTime(2026, 2, 9)),
      _expense(50, DateTime(2026, 2, 28)),
      _expense(100, DateTime(2026, 3, 1)),
      TransactionModel(
        title: 'Ingreso',
        amount: 999,
        type: TransactionType.ingreso,
        category: 'Sueldo',
        paymentMethod: 'Cuenta',
        date: DateTime(2026, 2, 2),
      ),
    ];

    test('agrupa el mes en semanas reales de lunes a domingo', () {
      final chart = buildStatisticsChartData(
        transactions: transactions,
        period: StatisticsPeriod.month,
        now: DateTime(2026, 2, 17),
      );

      expect(chart.labels, ['S1', 'S2', 'S3', 'S4', 'S5']);
      expect(chart.values, [10, 50, 40, 0, 50]);
      expect(chart.values.reduce((a, b) => a + b), 150);
    });

    test('el gráfico anual agrega por mes y excluye otros años e ingresos', () {
      final chart = buildStatisticsChartData(
        transactions: transactions,
        period: StatisticsPeriod.year,
        now: DateTime(2026, 2, 17),
      );

      expect(chart.labels, List.generate(12, (index) => '${index + 1}'));
      expect(chart.values[0], 10);
      expect(chart.values[1], 150);
      expect(chart.values[2], 100);
      expect(chart.values.skip(3), everyElement(0));
    });

    test(
      'el gráfico semanal devuelve los últimos siete días e incluye ceros',
      () {
        final chart = buildStatisticsChartData(
          transactions: transactions,
          period: StatisticsPeriod.week,
          now: DateTime(2026, 2, 2),
        );

        expect(chart.labels, ['M', 'X', 'J', 'V', 'S', 'D', 'L']);
        expect(chart.values, [0, 0, 0, 0, 10, 10, 20]);
        expect(chart.highestIndex, 6);
      },
    );
  });
}

TransactionModel _expense(double amount, DateTime date) {
  return TransactionModel(
    title: 'Gasto',
    amount: amount,
    type: TransactionType.gasto,
    category: 'Varios',
    paymentMethod: 'Efectivo',
    date: date,
  );
}
