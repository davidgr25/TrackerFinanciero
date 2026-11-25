import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/theme/theme_colors.dart';
import '../../data/models/budget_model.dart';
import '../../data/models/transaction_model.dart';
import '../../providers/budget_usage.dart';
import '../../providers/finance_provider.dart';
import 'transactions_screen.dart';

class HomeScreen extends StatelessWidget {
  final VoidCallback? onOpenBudgets;

  const HomeScreen({super.key, this.onOpenBudgets});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FinanceProvider>();
    final currencyFormat = NumberFormat.currency(locale: 'es_MX', symbol: '\$');
    final today = DateTime.now();
    final todayOnly = DateTime(today.year, today.month, today.day);
    final weekStart = todayOnly.subtract(const Duration(days: 6));
    final weeklyExpenses = provider
        .getDailyExpenseTotals(through: todayOnly)
        .values
        .toList();
    final weeklyTotal = weeklyExpenses.fold(
      0.0,
      (total, amount) => total + amount,
    );
    final maxWeeklyExpense = weeklyExpenses.fold(
      0.0,
      (maximum, amount) => amount > maximum ? amount : maximum,
    );
    final weeklyLabels = List<String>.generate(7, (index) {
      final weekday = weekStart.add(Duration(days: index)).weekday;
      return const ['L', 'M', 'X', 'J', 'V', 'S', 'D'][weekday - 1];
    });
    final currentMonthStart = DateTime(today.year, today.month);
    final previousMonthStart = DateTime(today.year, today.month - 1);
    final nextMonthStart = DateTime(today.year, today.month + 1);
    final categoryTotals = provider.getTotalsByCategory(
      type: TransactionType.gasto,
      start: currentMonthStart,
      end: nextMonthStart,
    );
    final topCategory = categoryTotals.entries.isEmpty
        ? null
        : categoryTotals.entries.reduce((a, b) => a.value >= b.value ? a : b);
    final previousCategoryTotal = topCategory == null
        ? 0.0
        : provider.getTotalsByCategory(
                type: TransactionType.gasto,
                start: previousMonthStart,
                end: currentMonthStart,
              )[topCategory.key] ??
              0.0;
    final insight = _buildSpendingInsight(
      topCategory?.key,
      topCategory?.value ?? 0,
      previousCategoryTotal,
    );
    final budgetAlerts = provider.budgets
        .map((budget) => (budget, provider.getBudgetUsage(budget, today)))
        .where((entry) => entry.$2.status != BudgetStatus.controlled)
        .toList();

    if (provider.isLoading) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: CircularProgressIndicator(color: AppColors.mint)),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              DateFormat('MMMM yyyy', 'es_MX').format(today),
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
            const Text(
              'Resumen',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Alertas de presupuesto',
            icon: Badge(
              isLabelVisible: budgetAlerts.isNotEmpty,
              label: Text('${budgetAlerts.length}'),
              child: const Icon(
                Icons.notifications_none,
                color: AppColors.textPrimary,
              ),
            ),
            onPressed: () =>
                _showBudgetAlerts(context, budgetAlerts, currencyFormat),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          // Tarjeta Saldo Disponible con gradiente
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF134E3F), Color(0xFF151F1C)],
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Saldo disponible',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  currencyFormat.format(provider.availableBalance),
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 34,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    // Ingresos
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceHigh.withOpacity(0.6),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            const CircleAvatar(
                              radius: 14,
                              backgroundColor: AppColors.mint,
                              child: Icon(
                                Icons.arrow_upward,
                                size: 16,
                                color: AppColors.textOnMint,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Ingresos',
                                  style: TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 11,
                                  ),
                                ),
                                Text(
                                  currencyFormat.format(provider.totalIncome),
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Gastos
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceHigh.withOpacity(0.6),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            const CircleAvatar(
                              radius: 14,
                              backgroundColor: AppColors.mint,
                              child: Icon(
                                Icons.arrow_downward,
                                size: 16,
                                color: AppColors.textOnMint,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Gastos',
                                  style: TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 11,
                                  ),
                                ),
                                Text(
                                  currencyFormat.format(provider.totalExpense),
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Tarjeta últimos 7 días
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Últimos 7 días',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      currencyFormat.format(weeklyTotal),
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    ...List.generate(7, (index) {
                      final amount = weeklyExpenses[index];
                      final height = maxWeeklyExpense == 0
                          ? 8.0
                          : 8 + (amount / maxWeeklyExpense * 77);
                      return _buildWeeklyBar(
                        weeklyLabels[index],
                        height,
                        isHighlighted: index == 6,
                      );
                    }),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Banner de Alerta / Insight
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF332A15),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF5A481B)),
            ),
            child: Row(
              children: [
                const Icon(Icons.lightbulb_outline, color: AppColors.warning),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    insight,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Movimientos recientes
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Movimientos recientes',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const TransactionsScreen(),
                  ),
                ),
                child: const Text(
                  'Ver todo',
                  style: TextStyle(color: AppColors.mint),
                ),
              ),
            ],
          ),
          ...provider.transactions
              .take(5)
              .map((t) => _buildTransactionTile(t, currencyFormat))
              .toList(),
        ],
      ),
    );
  }

  void _showBudgetAlerts(
    BuildContext context,
    List<(BudgetModel, BudgetUsage)> alerts,
    NumberFormat currencyFormat,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final provider = context.read<FinanceProvider>();
        final now = DateTime.now();
        return SafeArea(
          child: Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.75,
            ),
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Alertas de presupuesto',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Cerrar',
                      onPressed: () => Navigator.pop(sheetContext),
                      icon: const Icon(
                        Icons.close,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                if (alerts.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 28),
                    child: Column(
                      children: [
                        Icon(
                          Icons.notifications_none,
                          color: AppColors.mint,
                          size: 40,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'No tienes presupuestos en estado Cuidado o Excedido.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  )
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: alerts.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 10),
                      itemBuilder: (_, index) {
                        final (budget, usage) = alerts[index];
                        final isExceeded =
                            usage.status == BudgetStatus.exceeded;
                        final color = isExceeded
                            ? AppColors.exceeded
                            : AppColors.warning;
                        final spent = provider.getMonthlyExpenseByCategory(
                          budget.category,
                          now,
                        );
                        final percentage = budget.limitAmount > 0
                            ? '${usage.percentage.toStringAsFixed(0)}%'
                            : 'Sin límite';
                        return Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                isExceeded
                                    ? Icons.error_outline
                                    : Icons.warning_amber_rounded,
                                color: color,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${isExceeded ? 'Excedido' : 'Cuidado'} · ${budget.category}',
                                      style: TextStyle(
                                        color: color,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '$percentage · ${currencyFormat.format(spent)} de ${currencyFormat.format(budget.limitAmount)}',
                                      style: const TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                if (onOpenBudgets != null) ...[
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: () {
                      Navigator.pop(sheetContext);
                      onOpenBudgets!();
                    },
                    child: const Text('Ver presupuestos'),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  static String _buildSpendingInsight(
    String? category,
    double currentAmount,
    double previousAmount,
  ) {
    if (category == null) {
      return 'Aún no hay gastos registrados este mes.';
    }
    if (previousAmount == 0 && currentAmount > 0) {
      return 'Este mes comenzaste a gastar en $category: \$${currentAmount.toStringAsFixed(2)}.';
    }
    if (previousAmount == 0) {
      return 'Todavía no hay datos suficientes para comparar tus gastos.';
    }
    final percentage = ((currentAmount - previousAmount) / previousAmount * 100)
        .round();
    if (percentage > 0) {
      return 'Gastaste $percentage% más en $category que el mes pasado.';
    }
    if (percentage < 0) {
      return 'Gastaste ${percentage.abs()}% menos en $category que el mes pasado.';
    }
    return 'Gastaste lo mismo en $category que el mes pasado.';
  }

  static Widget _buildWeeklyBar(
    String day,
    double height, {
    bool isHighlighted = false,
  }) {
    return Column(
      children: [
        Container(
          width: 24,
          height: height,
          decoration: BoxDecoration(
            color: isHighlighted ? AppColors.mint : AppColors.chartBaseBar,
            borderRadius: BorderRadius.circular(6),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          day,
          style: TextStyle(
            color: isHighlighted ? AppColors.mint : AppColors.textSecondary,
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  static Widget _buildTransactionTile(TransactionModel t, NumberFormat format) {
    final isIncome = t.type == TransactionType.ingreso;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: AppColors.surfaceHigh,
            child: Icon(
              isIncome ? Icons.arrow_upward : Icons.local_cafe_outlined,
              color: isIncome ? AppColors.mint : AppColors.textPrimary,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.title,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '${t.category} • ${t.paymentMethod}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '${isIncome ? '+' : '-'}${format.format(t.amount)}',
            style: TextStyle(
              color: isIncome ? AppColors.mint : AppColors.textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}
