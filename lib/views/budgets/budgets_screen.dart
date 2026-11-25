import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/theme/theme_colors.dart';
import '../../data/models/saving_goal_model.dart';
import '../../data/models/budget_model.dart';
import '../../providers/budget_usage.dart';
import '../../providers/finance_provider.dart';
import '../transaction/transaction_amount_input.dart';

class BudgetsScreen extends StatefulWidget {
  const BudgetsScreen({super.key});

  @override
  State<BudgetsScreen> createState() => _BudgetsScreenState();
}

class _BudgetsScreenState extends State<BudgetsScreen> {
  static const _expenseCategories = [
    'Alimentación',
    'Transporte',
    'Servicios',
    'Ocio',
    'Salud',
    'Educación',
    'Compras',
    'Otros',
  ];

  Future<void> _editBudget({BudgetModel? budget}) async {
    final provider = context.read<FinanceProvider>();
    final existingCategories = provider.budgets
        .where((item) => item.id != budget?.id)
        .map((item) => item.category)
        .toSet();
    if (budget == null &&
        _expenseCategories.every(existingCategories.contains)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ya hay presupuestos para todas las categorías.'),
        ),
      );
      return;
    }
    final result = await showDialog<BudgetModel>(
      context: context,
      builder: (_) => _BudgetEditorDialog(
        categories: _expenseCategories,
        budget: budget,
        existingCategories: existingCategories,
      ),
    );
    if (result == null || !mounted) return;

    final saved = await provider.saveBudget(result);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          saved
              ? budget == null
                    ? 'Presupuesto creado'
                    : 'Presupuesto actualizado'
              : 'No se pudo guardar el presupuesto',
        ),
      ),
    );
  }

  Future<void> _deleteBudget(BudgetModel budget) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text(
          'Eliminar presupuesto',
          style: TextStyle(color: AppColors.textPrimary),
        ),
        content: Text(
          '¿Quieres eliminar el presupuesto de ${budget.category}?',
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Eliminar',
              style: TextStyle(color: AppColors.exceeded),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || budget.id == null || !mounted) return;

    final deleted = await context.read<FinanceProvider>().deleteBudget(
      budget.id!,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          deleted
              ? 'Presupuesto eliminado'
              : 'No se pudo eliminar el presupuesto',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FinanceProvider>();
    final currency = NumberFormat.currency(locale: 'es_MX', symbol: '\$');
    final now = DateTime.now();

    final attentionBudgets = provider.budgets
        .map((budget) => (budget, provider.getBudgetUsage(budget, now)))
        .where((entry) => entry.$2.status != BudgetStatus.controlled)
        .toList();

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
            Text(
              'Presupuestos',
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
            tooltip: 'Agregar presupuesto',
            icon: const Icon(
              Icons.add_circle_outline,
              color: AppColors.textPrimary,
            ),
            onPressed: () => _editBudget(),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          if (attentionBudgets.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Alertas de presupuesto',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...attentionBudgets.map((entry) {
                    final budget = entry.$1;
                    final usage = entry.$2;
                    final statusColor = usage.status == BudgetStatus.exceeded
                        ? AppColors.exceeded
                        : AppColors.warning;
                    final statusLabel = usage.status == BudgetStatus.exceeded
                        ? 'Excedido'
                        : 'Cuidado';
                    final percentageLabel = budget.limitAmount > 0
                        ? '${usage.percentage.toStringAsFixed(1)}%'
                        : 'sin límite';
                    final spent = provider.getMonthlyExpenseByCategory(
                      budget.category,
                      now,
                    );
                    return Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Row(
                        children: [
                          Icon(
                            usage.status == BudgetStatus.exceeded
                                ? Icons.error_outline
                                : Icons.warning_amber_rounded,
                            color: statusColor,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '$statusLabel: ${budget.category} · $percentageLabel (${currency.format(spent)} de ${currency.format(budget.limitAmount)})',
                              style: TextStyle(
                                color: statusColor,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],

          const Text(
            'Por categoría',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),

          // Lista de presupuestos con cálculo dinámico
          if (provider.budgets.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  const Text(
                    'Aún no tienes presupuestos para este mes.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => _editBudget(),
                    icon: const Icon(Icons.add),
                    label: const Text('Crear presupuesto'),
                  ),
                ],
              ),
            ),
          ...provider.budgets.map((b) {
            final spent = provider.getMonthlyExpenseByCategory(b.category, now);
            final usage = provider.getBudgetUsage(b, now);
            final badgeColor = switch (usage.status) {
              BudgetStatus.controlled => AppColors.inControl,
              BudgetStatus.warning => AppColors.warning,
              BudgetStatus.exceeded => AppColors.exceeded,
            };
            final statusText = switch (usage.status) {
              BudgetStatus.controlled => 'En control',
              BudgetStatus.warning => 'Cuidado',
              BudgetStatus.exceeded => 'Excedido',
            };

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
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
                        child: Row(
                          children: [
                            const CircleAvatar(
                              radius: 14,
                              backgroundColor: AppColors.surfaceHigh,
                              child: Icon(
                                Icons.category_outlined,
                                size: 16,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                b.category,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      PopupMenuButton<String>(
                        tooltip: 'Acciones de ${b.category}',
                        icon: const Icon(
                          Icons.more_vert,
                          color: AppColors.textSecondary,
                        ),
                        onSelected: (action) {
                          if (action == 'edit') {
                            _editBudget(budget: b);
                          } else if (action == 'delete') {
                            _deleteBudget(b);
                          }
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'edit', child: Text('Editar')),
                          PopupMenuItem(
                            value: 'delete',
                            child: Text('Eliminar'),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: badgeColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          statusText,
                          style: TextStyle(
                            color: badgeColor,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  LinearProgressIndicator(
                    value: usage.progress,
                    backgroundColor: AppColors.surfaceHigh,
                    color: badgeColor,
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(3),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${currency.format(spent)} de ${currency.format(b.limitAmount)}',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        b.limitAmount > 0
                            ? '${usage.percentage.toStringAsFixed(1)}%'
                            : 'Sin límite',
                        style: TextStyle(
                          color: badgeColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),

          const SizedBox(height: 16),
          const Text(
            'Metas de ahorro y deudas',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),

          // Metas de ahorro
          ...provider.goals.map((g) {
            final isDebt = g.type == SavingGoalType.deuda;
            final progress = g.targetAmount > 0
                ? (isDebt
                      ? (g.targetAmount - g.currentAmount) / g.targetAmount
                      : g.currentAmount / g.targetAmount)
                : 0.0;
            final ratio = progress.clamp(0.0, 1.0);
            final percentage = (ratio * 100).toInt();
            final amountPaid = g.targetAmount - g.currentAmount;
            final remaining = isDebt ? g.currentAmount : amountPaid;

            return Container(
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
                      Row(
                        children: [
                          const CircleAvatar(
                            radius: 16,
                            backgroundColor: Color(0xFF134E3F),
                            child: Icon(
                              Icons.track_changes,
                              color: AppColors.mint,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                g.title,
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                'Meta: ${DateFormat('dd MMM yyyy', 'es_MX').format(g.targetDate)}',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 11,
                                ),
                              ),
                              if (g.monthlyAmount > 0)
                                Text(
                                  '${isDebt ? 'Pago' : 'Aporte'} mensual: ${currency.format(g.monthlyAmount)}',
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 11,
                                  ),
                                ),
                              if (isDebt && g.annualInterestRate > 0)
                                Text(
                                  'Interés anual: ${g.annualInterestRate}%',
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 11,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                      Text(
                        '$percentage%',
                        style: const TextStyle(
                          color: AppColors.mint,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  LinearProgressIndicator(
                    value: ratio,
                    backgroundColor: AppColors.surfaceHigh,
                    color: AppColors.mint,
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(3),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        isDebt
                            ? '${currency.format(amountPaid)} pagados de ${currency.format(g.targetAmount)}'
                            : '${currency.format(g.currentAmount)} de ${currency.format(g.targetAmount)}',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        isDebt
                            ? 'Saldo ${currency.format(remaining)}'
                            : 'Faltan ${currency.format(remaining)}',
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _BudgetEditorDialog extends StatefulWidget {
  final List<String> categories;
  final Set<String> existingCategories;
  final BudgetModel? budget;

  const _BudgetEditorDialog({
    required this.categories,
    required this.existingCategories,
    this.budget,
  });

  @override
  State<_BudgetEditorDialog> createState() => _BudgetEditorDialogState();
}

class _BudgetEditorDialogState extends State<_BudgetEditorDialog> {
  late final TextEditingController _amountController;
  late String _category;
  String? _error;

  @override
  void initState() {
    super.initState();
    _category =
        widget.budget?.category ??
        widget.categories.firstWhere(
          (category) => !widget.existingCategories.contains(category),
          orElse: () => widget.categories.first,
        );
    _amountController = TextEditingController(
      text: widget.budget?.limitAmount.toStringAsFixed(2) ?? '',
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _submit() {
    final amount = parseCurrencyAmount(_amountController.text);
    if (amount == null || amount <= 0) {
      setState(() => _error = 'Ingresa un límite válido mayor a 0');
      return;
    }
    if (widget.existingCategories.contains(_category)) {
      setState(() => _error = 'Ya existe un presupuesto para esta categoría');
      return;
    }
    Navigator.pop(
      context,
      BudgetModel(
        id: widget.budget?.id,
        remoteId: widget.budget?.remoteId,
        category: _category,
        period: widget.budget?.period,
        limitAmount: amount,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      title: Text(
        widget.budget == null ? 'Nuevo presupuesto' : 'Editar presupuesto',
        style: const TextStyle(color: AppColors.textPrimary),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropdownButtonFormField<String>(
            initialValue: _category,
            dropdownColor: AppColors.surface,
            decoration: const InputDecoration(
              labelText: 'Categoría',
              labelStyle: TextStyle(color: AppColors.textSecondary),
            ),
            items: widget.categories
                .where(
                  (category) =>
                      category == widget.budget?.category ||
                      !widget.existingCategories.contains(category),
                )
                .map(
                  (category) =>
                      DropdownMenuItem(value: category, child: Text(category)),
                )
                .toList(),
            onChanged: (value) {
              if (value == null) return;
              setState(() {
                _category = value;
                _error = null;
              });
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _amountController,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: const [CurrencyAmountInputFormatter()],
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            decoration: const InputDecoration(
              labelText: 'Límite mensual',
              prefixText: '\$ ',
              helperText: 'Se aplicará al mes actual',
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(
              _error!,
              style: const TextStyle(color: AppColors.exceeded, fontSize: 12),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(widget.budget == null ? 'Crear' : 'Guardar'),
        ),
      ],
    );
  }
}
