import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const TodoApp());
}

class TodoApp extends StatefulWidget {
  const TodoApp({super.key});

  @override
  State<TodoApp> createState() => _TodoAppState();
}

class _TodoAppState extends State<TodoApp> {
  ThemeMode _mode = ThemeMode.system;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Todo (Local State)',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal, brightness: Brightness.dark),
        useMaterial3: true,
      ),
      themeMode: _mode,
      home: TodoHome(
        onToggleTheme: (isDark) => setState(() => _mode = isDark ? ThemeMode.dark : ThemeMode.light),
        isDark: _mode == ThemeMode.dark,
      ),
    );
  }
}

class TodoHome extends StatefulWidget {
  final bool isDark;
  final ValueChanged<bool> onToggleTheme;
  const TodoHome({super.key, required this.isDark, required this.onToggleTheme});

  @override
  State<TodoHome> createState() => _TodoHomeState();
}

class _TodoHomeState extends State<TodoHome> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  List<Todo> _todos = [];
  String _filter = 'all'; // all, active, done
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadTodos();
  }

  Future<void> _loadTodos() async {
    setState(() => _loading = true);
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('todos_v1');
    if (raw != null) {
      final list = (jsonDecode(raw) as List).map((e) => Todo.fromJson(e)).toList();
      _todos = list;
    }
    setState(() => _loading = false);
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('todos_v1', jsonEncode(_todos.map((e) => e.toJson()).toList()));
  }

  void _addTodo(String text) {
    if (text.trim().isEmpty) return;
    setState(() {
      _todos.insert(0, Todo(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        text: text.trim(),
        done: false,
        createdAt: DateTime.now(),
      ));
      _controller.clear();
    });
    _persist();
  }

  void _toggleDone(Todo t, bool? value) {
    setState(() {
      final idx = _todos.indexWhere((e) => e.id == t.id);
      if (idx != -1) _todos[idx] = _todos[idx].copyWith(done: value ?? false);
    });
    _persist();
  }

  void _deleteTodo(Todo t) {
    setState(() {
      _todos.removeWhere((e) => e.id == t.id);
    });
    _persist();
  }

  void _clearDone() {
    setState(() {
      _todos.removeWhere((e) => e.done);
    });
    _persist();
  }

  List<Todo> get _visibleTodos {
    switch (_filter) {
      case 'active':
        return _todos.where((e) => !e.done).toList();
      case 'done':
        return _todos.where((e) => e.done).toList();
      default:
        return _todos;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Todo (Local State)'),
        actions: [
          IconButton(
            tooltip: 'Clear completed',
            onPressed: _todos.any((e) => e.done) ? _clearDone : null,
            icon: const Icon(Icons.cleaning_services_outlined),
          ),
          Row(
            children: [
              const Icon(Icons.light_mode, size: 18),
              Switch(
                value: widget.isDark,
                onChanged: widget.onToggleTheme,
              ),
              const Icon(Icons.dark_mode, size: 18),
              const SizedBox(width: 8),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    focusNode: _focusNode,
                    onSubmitted: _addTodo,
                    decoration: const InputDecoration(
                      labelText: 'Add a task',
                      hintText: 'e.g. Finish homework',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: () => _addTodo(_controller.text),
                  icon: const Icon(Icons.add),
                  label: const Text('Add'),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                FilterChip(
                  label: const Text('All'),
                  selected: _filter == 'all',
                  onSelected: (_) => setState(() => _filter = 'all'),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('Active'),
                  selected: _filter == 'active',
                  onSelected: (_) => setState(() => _filter = 'active'),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('Done'),
                  selected: _filter == 'done',
                  onSelected: (_) => setState(() => _filter = 'done'),
                ),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: Text('${_todos.where((e) => !e.done).length} left'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _todos.isEmpty
                    ? const _EmptyView()
                    : ListView.builder(
                        itemCount: _visibleTodos.length,
                        itemBuilder: (context, index) {
                          final t = _visibleTodos[index];
                          return Dismissible(
                            key: ValueKey(t.id),
                            background: Container(color: Colors.redAccent),
                            onDismissed: (_) => _deleteTodo(t),
                            child: CheckboxListTile(
                              value: t.done,
                              onChanged: (v) => _toggleDone(t, v),
                              title: Text(
                                t.text,
                                style: TextStyle(
                                  decoration: t.done ? TextDecoration.lineThrough : null,
                                ),
                              ),
                              subtitle: Text(_fmt(t.createdAt)),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

String _fmt(DateTime d) {
  return '${d.year}-${d.month.toString().padLeft(2,'0')}-${d.day.toString().padLeft(2,'0')} '
         '${d.hour.toString().padLeft(2,'0')}:${d.minute.toString().padLeft(2,'0')}';
}

class _EmptyView extends StatelessWidget {
  const _EmptyView();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.checklist_outlined, size: 64),
          const SizedBox(height: 12),
          Text('No tasks yet', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          const Text('Add your first task with the input above.'),
        ],
      ),
    );
  }
}

class Todo {
  final String id;
  final String text;
  final bool done;
  final DateTime createdAt;

  Todo({required this.id, required this.text, required this.done, required this.createdAt});

  Todo copyWith({String? id, String? text, bool? done, DateTime? createdAt}) {
    return Todo(
      id: id ?? this.id,
      text: text ?? this.text,
      done: done ?? this.done,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'text': text,
        'done': done,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Todo.fromJson(Map<String, dynamic> json) => Todo(
        id: json['id'] as String,
        text: json['text'] as String,
        done: json['done'] as bool? ?? false,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}
