import '../../data/models/transaction_model.dart';

enum StatisticsPeriod { week, month, year }

class ExpenseCategoryShare {
  final String category;
  final double amount;
  final double percentage;

  const ExpenseCategoryShare({
    required this.category,
    required this.amount,
    required this.percentage,
  });
}

class StatisticsChartData {
  final List<String> labels;
  final List<double> values;

  const StatisticsChartData({required this.labels, required this.values});

  double get maximum =>
      values.fold(0, (max, value) => value > max ? value : max);

  int get highestIndex {
    final index = values.indexOf(maximum);
    return index < 0 ? 0 : index;
  }
}

List<ExpenseCategoryShare> buildExpenseCategoryShares(
  Map<String, double> totals,
) {
  final positiveTotals =
      totals.entries.where((entry) => entry.value > 0).toList()..sort((a, b) {
        final byAmount = b.value.compareTo(a.value);
        return byAmount != 0 ? byAmount : a.key.compareTo(b.key);
      });
  final total = positiveTotals.fold<double>(
    0,
    (sum, entry) => sum + entry.value,
  );
  if (total == 0) return const [];

  return List.unmodifiable(
    positiveTotals.map(
      (entry) => ExpenseCategoryShare(
        category: entry.key,
        amount: entry.value,
        percentage: entry.value / total * 100,
      ),
    ),
  );
}

StatisticsChartData buildStatisticsChartData({
  required List<TransactionModel> transactions,
  required StatisticsPeriod period,
  required DateTime now,
}) {
  final labels = <String>[];
  final values = <double>[];

  switch (period) {
    case StatisticsPeriod.week:
      final today = _dateOnly(now);
      final start = today.subtract(const Duration(days: 6));
      const weekdays = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];
      for (var index = 0; index < 7; index++) {
        final day = start.add(Duration(days: index));
        labels.add(weekdays[day.weekday - 1]);
        values.add(
          _sumInRange(transactions, day, day.add(const Duration(days: 1))),
        );
      }
    case StatisticsPeriod.month:
      final monthStart = DateTime(now.year, now.month);
      final nextMonth = DateTime(now.year, now.month + 1);
      var weekStart = monthStart.subtract(
        Duration(days: monthStart.weekday - DateTime.monday),
      );
      var weekNumber = 1;
      while (weekStart.isBefore(nextMonth)) {
        final weekEnd = weekStart.add(const Duration(days: 7));
        final clippedStart = weekStart.isBefore(monthStart)
            ? monthStart
            : weekStart;
        final clippedEnd = weekEnd.isAfter(nextMonth) ? nextMonth : weekEnd;
        labels.add('S$weekNumber');
        values.add(_sumInRange(transactions, clippedStart, clippedEnd));
        weekStart = weekEnd;
        weekNumber++;
      }
    case StatisticsPeriod.year:
      for (var month = 1; month <= 12; month++) {
        final start = DateTime(now.year, month);
        labels.add('$month');
        values.add(
          _sumInRange(transactions, start, DateTime(now.year, month + 1)),
        );
      }
  }

  return StatisticsChartData(
    labels: List.unmodifiable(labels),
    values: List.unmodifiable(values),
  );
}

double _sumInRange(
  List<TransactionModel> transactions,
  DateTime start,
  DateTime end,
) {
  return transactions
      .where(
        (transaction) =>
            transaction.type == TransactionType.gasto &&
            !transaction.date.isBefore(start) &&
            transaction.date.isBefore(end),
      )
      .fold(0.0, (total, transaction) => total + transaction.amount);
}

DateTime _dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);
