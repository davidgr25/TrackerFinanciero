enum SavingGoalType { ahorro, deuda }

class SavingGoalModel {
  final int? id;
  final String? remoteId;
  final String title;
  // For savings this is the amount saved; for debt it is the remaining balance.
  final double currentAmount;
  // For savings this is the target; for debt this is the original balance.
  final double targetAmount;
  final DateTime targetDate;
  final SavingGoalType type;
  final double monthlyAmount;
  final double annualInterestRate;

  SavingGoalModel({
    this.id,
    this.remoteId,
    required this.title,
    required this.currentAmount,
    required this.targetAmount,
    required this.targetDate,
    this.type = SavingGoalType.ahorro,
    this.monthlyAmount = 0,
    this.annualInterestRate = 0,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'current_amount': currentAmount,
      'target_amount': targetAmount,
      'target_date': targetDate.toIso8601String(),
      'goal_type': type.name,
      'monthly_amount': monthlyAmount,
      'annual_interest_rate': annualInterestRate,
    };
  }

  factory SavingGoalModel.fromMap(Map<String, dynamic> map) {
    return SavingGoalModel(
      id: map['id'] as int?,
      remoteId: map['remote_id'] as String?,
      title: map['title'] as String,
      currentAmount: (map['current_amount'] as num).toDouble(),
      targetAmount: (map['target_amount'] as num).toDouble(),
      targetDate: DateTime.parse(map['target_date'] as String),
      type: SavingGoalType.values.byName(
        map['goal_type'] as String? ?? SavingGoalType.ahorro.name,
      ),
      monthlyAmount: (map['monthly_amount'] as num?)?.toDouble() ?? 0,
      annualInterestRate:
          (map['annual_interest_rate'] as num?)?.toDouble() ?? 0,
    );
  }
}
