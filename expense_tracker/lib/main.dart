import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'db.dart';
import 'models.dart';
import 'utils.dart';
import 'chart_pie.dart';
import 'chart_bar.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ExpenseDB.init();
  runApp(const ExpenseTrackerApp());
}

class ExpenseTrackerApp extends StatefulWidget {
  const ExpenseTrackerApp({super.key});

  @override
  State<ExpenseTrackerApp> createState() => _ExpenseTrackerAppState();
}

class _ExpenseTrackerAppState extends State<ExpenseTrackerApp> {
  bool dark = false;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Expense Tracker Plus',
      debugShowCheckedModeBanner: false,
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      theme: ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal)),
      darkTheme: ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal, brightness: Brightness.dark)),
      home: ExpenseHome(
        onToggleTheme: (v) => setState(() => dark = v),
        dark: dark,
      ),
    );
  }
}

class ExpenseHome extends StatelessWidget {
  final bool dark;
  final ValueChanged<bool> onToggleTheme;
  const ExpenseHome({super.key, required this.dark, required this.onToggleTheme});

  @override
  Widget build(BuildContext context) {
    final box = ExpenseDB.box;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Expense Tracker Plus'),
        actions: [
          Row(children: [
            const Icon(Icons.light_mode, size: 18),
            Switch(value: dark, onChanged: onToggleTheme),
            const Icon(Icons.dark_mode, size: 18),
            const SizedBox(width: 12),
          ]),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddDialog(context),
        child: const Icon(Icons.add),
      ),
      body: ValueListenableBuilder(
        valueListenable: box.listenable(),
        builder: (context, Box<Expense> box, _) {
          final expenses = box.values.cast<Expense>().toList();
          final total = expenses.fold<double>(0.0, (sum, e) => sum + e.amount);
          return ListView(
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text('Total this month: ${fmtMoney(total)}',
                    style: Theme.of(context).textTheme.headlineSmall),
              ),
              ExpensePieChart(expenses: expenses),
              ExpenseBarChart(expenses: expenses),
              const Divider(),
              ...expenses.map((e) => ListTile(
                    leading: const Icon(Icons.category, color: Colors.teal),
                    title: Text(e.title),
                    subtitle: Text('${e.category} • ${fmtDate(e.date)}'),
                    trailing: Text(fmtMoney(e.amount)),
                    onLongPress: () async => await ExpenseDB.delete(e),
                    onTap: () => _showAddDialog(context, edit: e),
                  )),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showAddDialog(BuildContext context, {Expense? edit}) async {
    final titleCtrl = TextEditingController(text: edit?.title ?? '');
    final amountCtrl = TextEditingController(text: edit?.amount.toString() ?? '');
    String category = edit?.category ?? expenseCategories.first;
    DateTime date = edit?.date ?? DateTime.now();

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(edit == null ? 'Add Expense' : 'Edit Expense'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Title')),
              TextField(controller: amountCtrl, decoration: const InputDecoration(labelText: 'Amount'), keyboardType: TextInputType.number),
              DropdownButton<String>(
                value: category,
                onChanged: (v) => setState(() => category = v!),
                items: expenseCategories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
              ),
              TextButton.icon(
                icon: const Icon(Icons.calendar_today),
                label: Text(fmtDate(date)),
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: date,
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2100),
                  );
                  if (picked != null) setState(() => date = picked);
                },
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            FilledButton(
                onPressed: () async {
                  final title = titleCtrl.text.trim();
                  final amt = double.tryParse(amountCtrl.text) ?? 0;
                  if (title.isEmpty || amt <= 0) return;
                  if (edit == null) {
                    await ExpenseDB.add(Expense(title: title, amount: amt, category: category, date: date));
                  } else {
                    await ExpenseDB.update(edit, title, amt, category, date);
                  }
                  if (context.mounted) Navigator.pop(context);
                },
                child: const Text('Save')),
          ],
        ),
      ),
    );
  }
}
