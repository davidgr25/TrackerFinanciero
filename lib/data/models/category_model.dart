import 'transaction_model.dart';

class CategoryModel {
  final int? id;
  final String name;
  final TransactionType type;

  const CategoryModel({this.id, required this.name, required this.type});

  Map<String, dynamic> toMap() => {'id': id, 'name': name, 'type': type.name};

  factory CategoryModel.fromMap(Map<String, dynamic> map) {
    return CategoryModel(
      id: map['id'] as int?,
      name: map['name'] as String,
      type: TransactionType.values.byName(map['type'] as String),
    );
  }
}
