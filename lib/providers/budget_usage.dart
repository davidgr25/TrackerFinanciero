enum BudgetStatus { controlled, warning, exceeded }

class BudgetUsage {
  final BudgetStatus status;
  final double percentage;
  final double progress;

  const BudgetUsage({
    required this.status,
    required this.percentage,
    required this.progress,
  });
}

BudgetUsage assessBudgetUsage({required double spent, required double limit}) {
  final ratio = limit > 0 ? spent / limit : 0.0;
  final status = limit <= 0
      ? (spent > 0 ? BudgetStatus.exceeded : BudgetStatus.controlled)
      : ratio < 0.75
      ? BudgetStatus.controlled
      : ratio <= 0.90
      ? BudgetStatus.warning
      : BudgetStatus.exceeded;

  return BudgetUsage(
    status: status,
    percentage: ratio * 100,
    progress: limit <= 0 && spent > 0 ? 1 : ratio.clamp(0.0, 1.0),
  );
}
