class BudgetModel {
  final int? id;
  final String? remoteId;
  final String category;
  final String period;
  final double limitAmount;

  BudgetModel({
    this.id,
    this.remoteId,
    required this.category,
    String? period,
    required this.limitAmount,
  }) : period = period ?? _currentPeriod();

  static String _currentPeriod() {
    final now = DateTime.now();
    return '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}';
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'category': category,
      'period': period,
      'limit_amount': limitAmount,
    };
  }

  factory BudgetModel.fromMap(Map<String, dynamic> map) {
    return BudgetModel(
      id: map['id'] as int?,
      remoteId: map['remote_id'] as String?,
      category: map['category'] as String,
      period: map['period'] as String,
      limitAmount: (map['limit_amount'] as num).toDouble(),
    );
  }
}
