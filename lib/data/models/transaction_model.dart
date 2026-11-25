enum TransactionType { gasto, ingreso }

class TransactionModel {
  final int? id;
  final String? remoteId;
  final String title;
  final double amount;
  final TransactionType type;
  final String category;
  final String paymentMethod;
  final DateTime date;
  final bool isRecurring;
  final String? note;
  final String frequency;
  final String collectionDay;
  final bool autoRegister;
  final bool isNetAmount;
  final double? grossAmount;

  TransactionModel({
    this.id,
    this.remoteId,
    required this.title,
    required this.amount,
    required this.type,
    required this.category,
    required this.paymentMethod,
    required this.date,
    this.isRecurring = false,
    this.note,
    this.frequency = 'Único / Eventual',
    this.collectionDay = '',
    this.autoRegister = false,
    this.isNetAmount = true,
    this.grossAmount,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'amount': amount,
      'type': type.name,
      'category': category,
      'payment_method': paymentMethod,
      'date': date.toIso8601String(),
      'is_recurring': isRecurring ? 1 : 0,
      'note': note,
      'frequency': frequency,
      'collection_day': collectionDay,
      'auto_register': autoRegister ? 1 : 0,
      'is_net_amount': isNetAmount ? 1 : 0,
      'gross_amount': grossAmount,
    };
  }

  factory TransactionModel.fromMap(Map<String, dynamic> map) {
    return TransactionModel(
      id: map['id'] as int?,
      remoteId: map['remote_id'] as String?,
      title: map['title'] as String,
      amount: (map['amount'] as num).toDouble(),
      type: TransactionType.values.byName(map['type'] as String),
      category: map['category'] as String,
      paymentMethod: map['payment_method'] as String,
      date: DateTime.parse(map['date'] as String),
      isRecurring: (map['is_recurring'] as int) == 1,
      note: map['note'] as String?,
      frequency: map['frequency'] as String? ?? 'Único / Eventual',
      collectionDay: map['collection_day'] as String? ?? '',
      autoRegister: (map['auto_register'] as int? ?? 0) == 1,
      isNetAmount: (map['is_net_amount'] as int? ?? 1) == 1,
      grossAmount: (map['gross_amount'] as num?)?.toDouble(),
    );
  }
}
