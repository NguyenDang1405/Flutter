import 'package:hive_flutter/hive_flutter.dart';
import 'models.dart';

class ExpenseDB {
  static const boxName = 'expenses';

  static Future<void> init() async {
    await Hive.initFlutter();
    Hive.registerAdapter(ExpenseAdapter()); // generated in models.g.dart
    await Hive.openBox<Expense>(boxName);
  }

  static Box<Expense> get box => Hive.box<Expense>(boxName);

  static Future<void> add(Expense e) async {
    await box.add(e);
  }

  static Future<void> delete(Expense e) async {
    await e.delete();
  }

  static Future<void> update(Expense e, String title, double amount, String category, DateTime date) async {
    e
      ..title = title
      ..amount = amount
      ..category = category
      ..date = date;
    await e.save();
  }
}
