import 'package:hive/hive.dart';

part 'models.g.dart';

@HiveType(typeId: 0)
class Expense extends HiveObject {
  @HiveField(0)
  String title;

  @HiveField(1)
  double amount;

  @HiveField(2)
  String category;

  @HiveField(3)
  DateTime date;

  Expense({
    required this.title,
    required this.amount,
    required this.category,
    required this.date,
  });
}

const List<String> expenseCategories = [
  'Food',
  'Transport',
  'Entertainment',
  'Others'
];
