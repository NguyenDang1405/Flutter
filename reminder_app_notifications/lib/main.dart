import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter_timezone/flutter_timezone.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.instance.init();
  runApp(const ReminderApp());
}

class ReminderApp extends StatefulWidget {
  const ReminderApp({super.key});
  @override
  State<ReminderApp> createState() => _ReminderAppState();
}

class _ReminderAppState extends State<ReminderApp> {
  ThemeMode _mode = ThemeMode.system;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Reminder App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: Colors.orange), useMaterial3: true),
      darkTheme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: Colors.orange, brightness: Brightness.dark), useMaterial3: true),
      themeMode: _mode,
      home: ReminderHome(
        isDark: _mode == ThemeMode.dark,
        onToggleTheme: (v) => setState(() => _mode = v ? ThemeMode.dark : ThemeMode.light),
      ),
    );
  }
}

class ReminderHome extends StatefulWidget {
  final bool isDark;
  final ValueChanged<bool> onToggleTheme;
  const ReminderHome({super.key, required this.isDark, required this.onToggleTheme});

  @override
  State<ReminderHome> createState() => _ReminderHomeState();
}

class _ReminderHomeState extends State<ReminderHome> {
  List<Reminder> _reminders = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('reminders_v1');
    if (raw != null) {
      final list = (jsonDecode(raw) as List).map((e) => Reminder.fromJson(e)).toList();
      _reminders = list;
    }
    setState(() => _loading = false);
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('reminders_v1', jsonEncode(_reminders.map((e) => e.toJson()).toList()));
  }

  Future<void> _addOrEdit({Reminder? edit}) async {
    final res = await showDialog<Reminder>(
      context: context,
      builder: (_) => ReminderEditor(existing: edit),
    );
    if (res == null) return;
    setState(() {
      if (edit == null) {
        _reminders.add(res);
      } else {
        final idx = _reminders.indexWhere((r) => r.id == edit.id);
        if (idx != -1) _reminders[idx] = res;
      }
    });
    await _persist();
    await NotificationService.instance.scheduleReminder(res);
  }

  Future<void> _delete(Reminder r) async {
    setState(() => _reminders.removeWhere((e) => e.id == r.id));
    await _persist();
    await NotificationService.instance.cancel(r.id);
  }

  Future<void> _toggle(Reminder r, bool enabled) async {
    final idx = _reminders.indexWhere((e) => e.id == r.id);
    if (idx == -1) return;
    setState(() => _reminders[idx] = r.copyWith(enabled: enabled));
    await _persist();
    if (enabled) {
      await NotificationService.instance.scheduleReminder(_reminders[idx]);
    } else {
      await NotificationService.instance.cancel(r.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reminder App'),
        actions: [
          IconButton(
            tooltip: 'Request notification permission',
            onPressed: () => NotificationService.instance.requestPermissions(),
            icon: const Icon(Icons.notifications_active_outlined),
          ),
          Row(children: [
            const Icon(Icons.light_mode, size: 18),
            Switch(value: widget.isDark, onChanged: widget.onToggleTheme),
            const Icon(Icons.dark_mode, size: 18),
            const SizedBox(width: 8),
          ]),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _addOrEdit(),
        child: const Icon(Icons.add),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _reminders.isEmpty
              ? const _EmptyView()
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: _reminders.length,
                  separatorBuilder: (_, __) => const Divider(height: 0),
                  itemBuilder: (context, i) {
                    final r = _reminders[i];
                    return ListTile(
                      leading: const Icon(Icons.alarm),
                      title: Text(r.title.isEmpty ? '(No title)' : r.title),
                      subtitle: Text(_fmtDateTime(r.dateTime)),
                      trailing: Switch(
                        value: r.enabled,
                        onChanged: (v) => _toggle(r, v),
                      ),
                      onTap: () => _addOrEdit(edit: r),
                      onLongPress: () => _delete(r),
                    );
                  },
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
          Icon(Icons.notifications_off_outlined, size: 64),
          SizedBox(height: 12),
          Text('No reminders yet'),
          Text('Tap + to schedule one.'),
        ],
      ),
    );
  }
}

class ReminderEditor extends StatefulWidget {
  final Reminder? existing;
  const ReminderEditor({super.key, this.existing});

  @override
  State<ReminderEditor> createState() => _ReminderEditorState();
}

class _ReminderEditorState extends State<ReminderEditor> {
  late TextEditingController _titleCtrl;
  late DateTime _date;
  late TimeOfDay _time;
  bool _repeatDaily = false;

  @override
  void initState() {
    super.initState();
    final r = widget.existing;
    _titleCtrl = TextEditingController(text: r?.title ?? '');
    final dt = r?.dateTime ?? DateTime.now().add(const Duration(minutes: 1));
    _date = DateTime(dt.year, dt.month, dt.day);
    _time = TimeOfDay(hour: dt.hour, minute: dt.minute);
    _repeatDaily = r?.repeatDaily ?? false;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time,
    );
    if (picked != null) setState(() => _time = picked);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'New Reminder' : 'Edit Reminder'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _titleCtrl,
            decoration: const InputDecoration(labelText: 'Title'),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: TextButton.icon(onPressed: _pickDate, icon: const Icon(Icons.calendar_today), label: Text(_fmtDate(_date)))),
              const SizedBox(width: 8),
              Expanded(child: TextButton.icon(onPressed: _pickTime, icon: const Icon(Icons.schedule), label: Text(_fmtTime(_time)))),
            ],
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            value: _repeatDaily,
            onChanged: (v) => setState(() => _repeatDaily = v),
            title: const Text('Repeat daily'),
          ),
          const SizedBox(height: 8),
          const Text('Note: Make sure notifications are allowed in system settings and the app is not restricted in background.'),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: () {
            final id = widget.existing?.id ?? DateTime.now().millisecondsSinceEpoch ~/ 1000;
            final dt = DateTime(_date.year, _date.month, _date.day, _time.hour, _time.minute);
            final r = Reminder(id: id, title: _titleCtrl.text.trim(), dateTime: dt, enabled: true, repeatDaily: _repeatDaily);
            Navigator.pop(context, r);
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

String _fmtDateTime(DateTime d) => '${_fmtDate(d)} ${_fmtTime(TimeOfDay(hour: d.hour, minute: d.minute))}';
String _fmtDate(DateTime d) => '${d.year}-${d.month.toString().padLeft(2,'0')}-${d.day.toString().padLeft(2,'0')}';
String _fmtTime(TimeOfDay t) => '${t.hour.toString().padLeft(2,'0')}:${t.minute.toString().padLeft(2,'0')}';

/// ---------------- Model ----------------
class Reminder {
  final int id;
  final String title;
  final DateTime dateTime;
  final bool enabled;
  final bool repeatDaily;

  Reminder({required this.id, required this.title, required this.dateTime, required this.enabled, required this.repeatDaily});

  Reminder copyWith({int? id, String? title, DateTime? dateTime, bool? enabled, bool? repeatDaily}) {
    return Reminder(
      id: id ?? this.id,
      title: title ?? this.title,
      dateTime: dateTime ?? this.dateTime,
      enabled: enabled ?? this.enabled,
      repeatDaily: repeatDaily ?? this.repeatDaily,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'dateTime': dateTime.toIso8601String(),
    'enabled': enabled,
    'repeatDaily': repeatDaily,
  };

  factory Reminder.fromJson(Map<String, dynamic> json) => Reminder(
    id: json['id'] as int,
    title: (json['title'] ?? '') as String,
    dateTime: DateTime.parse(json['dateTime'] as String),
    enabled: json['enabled'] as bool? ?? true,
    repeatDaily: json['repeatDaily'] as bool? ?? false,
  );
}

/// ---------------- Notification Service ----------------
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    // Timezone init
    tz.initializeTimeZones();
    final String localTz = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(localTz));

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const init = InitializationSettings(android: androidInit, iOS: iosInit);
    await _plugin.initialize(init);
    await requestPermissions();
    _initialized = true;
  }

  Future<void> requestPermissions() async {
    // Android 13+ needs runtime permission
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestNotificationsPermission();
    // iOS handled in DarwinInitializationSettings
  }

  Future<void> scheduleReminder(Reminder r) async {
    final details = NotificationDetails(
      android: const AndroidNotificationDetails(
        'reminder_channel',
        'Reminders',
        channelDescription: 'Reminder notifications',
        importance: Importance.max,
        priority: Priority.high,
      ),
      iOS: const DarwinNotificationDetails(),
    );

    final tzDateTime = tz.TZDateTime.from(r.dateTime, tz.local);
    if (r.repeatDaily) {
      await _plugin.zonedSchedule(
        r.id,
        'Reminder',
        r.title.isEmpty ? 'It\'s time!' : r.title,
        _nextInstanceOfTime(tzDateTime),
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      );
    } else {
      await _plugin.zonedSchedule(
        r.id,
        'Reminder',
        r.title.isEmpty ? 'It\'s time!' : r.title,
        tzDateTime.isAfter(tz.TZDateTime.now(tz.local))
            ? tzDateTime
            : tz.TZDateTime.now(tz.local).add(const Duration(seconds: 3)),
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      );
    }
  }

  tz.TZDateTime _nextInstanceOfTime(tz.TZDateTime time) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day, time.hour, time.minute);
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  Future<void> cancel(int id) async => _plugin.cancel(id);
  Future<void> cancelAll() async => _plugin.cancelAll();
}
