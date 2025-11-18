import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(
    ChangeNotifierProvider(
      create: (_) => NotesProvider()..load(),
      child: const NotesApp(),
    ),
  );
}

class NotesApp extends StatefulWidget {
  const NotesApp({super.key});

  @override
  State<NotesApp> createState() => _NotesAppState();
}

class _NotesAppState extends State<NotesApp> {
  ThemeMode _mode = ThemeMode.system;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Notes (Provider)',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple, brightness: Brightness.dark),
        useMaterial3: true,
      ),
      themeMode: _mode,
      home: NotesHome(
        isDark: _mode == ThemeMode.dark,
        onToggleTheme: (v) => setState(() => _mode = v ? ThemeMode.dark : ThemeMode.light),
      ),
    );
  }
}

class NotesHome extends StatelessWidget {
  final bool isDark;
  final ValueChanged<bool> onToggleTheme;
  const NotesHome({super.key, required this.isDark, required this.onToggleTheme});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<NotesProvider>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notes (Provider)'),
        actions: [
          IconButton(
            onPressed: provider.notes.isNotEmpty ? provider.clearAll : null,
            tooltip: 'Clear all',
            icon: const Icon(Icons.delete_sweep_outlined),
          ),
          Row(children: [
            const Icon(Icons.light_mode, size: 18),
            Switch(value: isDark, onChanged: onToggleTheme),
            const Icon(Icons.dark_mode, size: 18),
            const SizedBox(width: 8),
          ]),
        ],
      ),
      body: provider.loading
          ? const Center(child: CircularProgressIndicator())
          : provider.notes.isEmpty
              ? const _EmptyView()
              : ListView.builder(
                  itemCount: provider.notes.length,
                  itemBuilder: (context, index) {
                    final n = provider.notes[index];
                    return Dismissible(
                      key: ValueKey(n.id),
                      background: Container(color: Colors.redAccent),
                      onDismissed: (_) => provider.delete(n.id),
                      child: ListTile(
                        title: Text(n.title.isEmpty ? '(Untitled)' : n.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                        subtitle: Text(
                          n.content,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: Text(_fmt(n.updatedAt), style: Theme.of(context).textTheme.labelSmall),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => NoteEditor(noteId: n.id)),
                        ),
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final id = provider.create();
          await Navigator.push(context, MaterialPageRoute(builder: (_) => NoteEditor(noteId: id, isNew: true)));
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  const _EmptyView({super.key});
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: const [
          Icon(Icons.note_alt_outlined, size: 64),
          SizedBox(height: 8),
          Text('No notes yet'),
          SizedBox(height: 4),
          Text('Tap + to create your first note'),
        ],
      ),
    );
  }
}

class NoteEditor extends StatefulWidget {
  final String noteId;
  final bool isNew;
  const NoteEditor({super.key, required this.noteId, this.isNew = false});

  @override
  State<NoteEditor> createState() => _NoteEditorState();
}

class _NoteEditorState extends State<NoteEditor> {
  late TextEditingController _titleCtrl;
  late TextEditingController _contentCtrl;

  @override
  void initState() {
    super.initState();
    final provider = context.read<NotesProvider>();
    final note = provider.byId(widget.noteId);
    _titleCtrl = TextEditingController(text: note?.title ?? '');
    _contentCtrl = TextEditingController(text: note?.content ?? '');
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _contentCtrl.dispose();
    super.dispose();
  }

  void _save() {
    final provider = context.read<NotesProvider>();
    provider.update(widget.noteId, title: _titleCtrl.text, content: _contentCtrl.text);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<NotesProvider>();
    final note = provider.byId(widget.noteId);
    if (note == null) {
      // If note was deleted while editing
      WidgetsBinding.instance.addPostFrameCallback((_) => Navigator.pop(context));
      return const SizedBox.shrink();
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(note.title.isEmpty ? 'New Note' : 'Edit Note'),
        actions: [
          IconButton(onPressed: _save, icon: const Icon(Icons.check)),
          IconButton(onPressed: () { provider.delete(widget.noteId); Navigator.pop(context); }, icon: const Icon(Icons.delete_outline)),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _titleCtrl,
              decoration: const InputDecoration(
                hintText: 'Title',
                border: InputBorder.none,
              ),
              style: Theme.of(context).textTheme.titleLarge,
              onChanged: (_) => _save(),
            ),
            const Divider(),
            Expanded(
              child: TextField(
                controller: _contentCtrl,
                decoration: const InputDecoration(
                  hintText: 'Start typing...',
                  border: InputBorder.none,
                ),
                keyboardType: TextInputType.multiline,
                maxLines: null,
                onChanged: (_) => _save(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _fmt(DateTime d) {
  return '${d.year}-${d.month.toString().padLeft(2,'0')}-${d.day.toString().padLeft(2,'0')} '
         '${d.hour.toString().padLeft(2,'0')}:${d.minute.toString().padLeft(2,'0')}';
}

/// ---------------- Provider & Model ----------------

class NotesProvider extends ChangeNotifier {
  final List<Note> _notes = [];
  bool loading = false;

  List<Note> get notes => List.unmodifiable(_notes);

  Note? byId(String id) => _notes.where((n) => n.id == id).cast<Note?>().firstWhere((e) => e != null, orElse: () => null);

  String create() {
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    _notes.insert(0, Note(id: id, title: '', content: '', updatedAt: DateTime.now()));
    notifyListeners();
    _persist();
    return id;
  }

  void update(String id, {String? title, String? content}) {
    final idx = _notes.indexWhere((n) => n.id == id);
    if (idx == -1) return;
    final n = _notes[idx];
    _notes[idx] = n.copyWith(
      title: title ?? n.title,
      content: content ?? n.content,
      updatedAt: DateTime.now(),
    );
    notifyListeners();
    _persist();
  }

  void delete(String id) {
    _notes.removeWhere((n) => n.id == id);
    notifyListeners();
    _persist();
  }

  void clearAll() {
    _notes.clear();
    notifyListeners();
    _persist();
  }

  Future<void> load() async {
    loading = true;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('notes_v1');
    if (raw != null) {
      final list = (jsonDecode(raw) as List).map((e) => Note.fromJson(e)).toList();
      _notes
        ..clear()
        ..addAll(list);
    }
    loading = false;
    notifyListeners();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('notes_v1', jsonEncode(_notes.map((e) => e.toJson()).toList()));
  }
}

class Note {
  final String id;
  final String title;
  final String content;
  final DateTime updatedAt;

  Note({required this.id, required this.title, required this.content, required this.updatedAt});

  Note copyWith({String? id, String? title, String? content, DateTime? updatedAt}) => Note(
        id: id ?? this.id,
        title: title ?? this.title,
        content: content ?? this.content,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'content': content,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory Note.fromJson(Map<String, dynamic> json) => Note(
        id: json['id'] as String,
        title: (json['title'] ?? '') as String,
        content: (json['content'] ?? '') as String,
        updatedAt: DateTime.parse(json['updatedAt'] as String),
      );
}
