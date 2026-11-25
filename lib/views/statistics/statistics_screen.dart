import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/theme/theme_colors.dart';
import '../../data/models/transaction_model.dart';
import '../../providers/finance_provider.dart';
import 'statistics_chart_data.dart';

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  String _selectedPeriod = 'Mes';
  static const _chartColors = [
    AppColors.chartSeries1,
    AppColors.chartSeries2,
    AppColors.chartSeries3,
    AppColors.chartSeries4,
    AppColors.chartSeries5,
    AppColors.mint,
    AppColors.warning,
    AppColors.exceeded,
  ];

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FinanceProvider>();
    final currency = NumberFormat.currency(locale: 'es_MX', symbol: '\$');
    final now = DateTime.now();
    final (periodStart, periodEnd) = _periodRange(now);
    final expenseTotals = provider.getTotalsByCategory(
      start: periodStart,
      end: periodEnd,
      type: TransactionType.gasto,
    );
    final incomeTotals = provider.getTotalsByCategory(
      start: periodStart,
      end: periodEnd,
      type: TransactionType.ingreso,
    );
    final expenseShares = buildExpenseCategoryShares(expenseTotals);
    final periodExpense = provider.getExpenseForRange(
      start: periodStart,
      end: periodEnd,
    );
    final periodIncome = provider.getIncomeForRange(
      start: periodStart,
      end: periodEnd,
    );
    final incomeSources = incomeTotals.entries
        .map((entry) => (entry.key, entry.value))
        .toList();
    final mainIncome = incomeSources.isEmpty
        ? null
        : incomeSources.reduce((a, b) => a.$2 >= b.$2 ? a : b);
    final chartData = buildStatisticsChartData(
      transactions: provider.transactions,
      period: switch (_selectedPeriod) {
        'Semana' => StatisticsPeriod.week,
        'Año' => StatisticsPeriod.year,
        _ => StatisticsPeriod.month,
      },
      now: now,
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              DateFormat('MMMM yyyy', 'es_MX').format(now),
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
            const Text(
              'Estadísticas',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          // Pestañas de período
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                _buildPeriodTab('Semana'),
                _buildPeriodTab('Mes'),
                _buildPeriodTab('Año'),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Distribución real de egresos por categoría
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                SizedBox(
                  height: 180,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      if (expenseShares.isNotEmpty)
                        PieChart(
                          PieChartData(
                            sectionsSpace: 3,
                            centerSpaceRadius: 60,
                            sections: List.generate(
                              expenseShares.length,
                              (index) => PieChartSectionData(
                                color:
                                    _chartColors[index % _chartColors.length],
                                value: expenseShares[index].amount,
                                showTitle: false,
                                radius: 20,
                              ),
                            ),
                          ),
                        )
                      else
                        Container(
                          width: 140,
                          height: 140,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.border,
                              width: 20,
                            ),
                          ),
                        ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'Gastos',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            currency.format(periodExpense),
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (expenseShares.isEmpty)
                            const Text(
                              'Sin datos',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 11,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (expenseShares.isEmpty)
                  const Text(
                    'No hay gastos registrados en este periodo.',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  )
                else
                  ...List.generate(expenseShares.length, (index) {
                    final share = expenseShares[index];
                    return _buildLegendItem(
                      share.category,
                      share.amount,
                      share.percentage,
                      _chartColors[index % _chartColors.length],
                      currency,
                    );
                  }),
              ],
            ),
          ),
          const SizedBox(height: 16),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Concentración de ingresos',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                if (incomeSources.isEmpty)
                  const Text(
                    'Aún no hay ingresos registrados',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  )
                else ...[
                  Text(
                    incomeSources
                        .map((source) {
                          final percentage = periodIncome == 0
                              ? 0
                              : source.$2 / periodIncome * 100;
                          return '${source.$1}: ${percentage.toStringAsFixed(0)}%';
                        })
                        .join(' • '),
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  if (mainIncome != null &&
                      periodIncome > 0 &&
                      mainIncome.$2 / periodIncome * 100 >= 80) ...[
                    const SizedBox(height: 12),
                    Text(
                      'Tu mayor flujo de ingreso es ${mainIncome.$1}: ${(mainIncome.$2 / periodIncome * 100).toStringAsFixed(0)}% del total. Considera diversificar fuentes de liquidez.',
                      style: const TextStyle(
                        color: AppColors.warning,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Proyección mensual',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      currency.format(provider.projectedMonthlyIncome),
                      style: const TextStyle(
                        color: AppColors.mint,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Basada en ingresos recurrentes registrados',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Comparación temporal de gastos
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        switch (_selectedPeriod) {
                          'Semana' => 'Gasto diario · últimos 7 días',
                          'Año' => 'Gasto por mes',
                          _ => 'Gasto por semana',
                        },
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.warningBg,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        chartData.maximum == 0
                            ? 'Sin gastos'
                            : '${chartData.labels[chartData.highestIndex]} fue la más alta',
                        style: const TextStyle(
                          color: AppColors.warning,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: List.generate(chartData.values.length, (index) {
                      final amount = chartData.values[index];
                      final height = chartData.maximum == 0
                          ? 8.0
                          : 8 + amount / chartData.maximum * 87;
                      final label = _selectedPeriod == 'Año'
                          ? DateFormat(
                              'MMM',
                              'es_MX',
                            ).format(DateTime(now.year, index + 1))
                          : chartData.labels[index];
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: _BarItem(
                          week: label,
                          amount: NumberFormat.compactCurrency(
                            locale: 'es_MX',
                            symbol: '\$',
                          ).format(amount),
                          height: height,
                          isHigh: amount > 0 && index == chartData.highestIndex,
                        ),
                      );
                    }),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPeriodTab(String label) {
    final isSelected = _selectedPeriod == label;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedPeriod = label),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.mint : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: isSelected
                  ? AppColors.textOnMint
                  : AppColors.textSecondary,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  (DateTime, DateTime) _periodRange(DateTime now) {
    late DateTime start;
    late DateTime end;
    switch (_selectedPeriod) {
      case 'Semana':
        final today = DateTime(now.year, now.month, now.day);
        start = today.subtract(const Duration(days: 6));
        end = today.add(const Duration(days: 1));
      case 'Año':
        start = DateTime(now.year);
        end = DateTime(now.year + 1);
      default:
        start = DateTime(now.year, now.month);
        end = DateTime(now.year, now.month + 1);
    }
    return (start, end);
  }

  static Widget _buildLegendItem(
    String title,
    double amount,
    double percentage,
    Color color,
    NumberFormat format,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Row(
              children: [
                CircleAvatar(radius: 5, backgroundColor: color),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Text(
            '${format.format(amount)} · ${percentage.toStringAsFixed(1)}%',
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

class _BarItem extends StatelessWidget {
  final String week;
  final String amount;
  final double height;
  final bool isHigh;

  const _BarItem({
    required this.week,
    required this.amount,
    required this.height,
    this.isHigh = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          amount,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
        ),
        const SizedBox(height: 6),
        Container(
          width: 44,
          height: height,
          decoration: BoxDecoration(
            color: isHigh ? AppColors.mint : AppColors.chartBaseBar,
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          week,
          style: TextStyle(
            color: isHigh ? AppColors.mint : AppColors.textSecondary,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
