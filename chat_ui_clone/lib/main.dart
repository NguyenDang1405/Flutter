import 'dart:async';
import 'package:flutter/material.dart';

void main() => runApp(const ChatApp());

class ChatApp extends StatefulWidget {
  const ChatApp({super.key});
  @override
  State<ChatApp> createState() => _ChatAppState();
}

class _ChatAppState extends State<ChatApp> {
  ThemeMode _mode = ThemeMode.system;
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Chat UI Clone',
      theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue), useMaterial3: true),
      darkTheme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue, brightness: Brightness.dark), useMaterial3: true),
      themeMode: _mode,
      home: ChatScreen(
        isDark: _mode == ThemeMode.dark,
        onToggleTheme: (v) => setState(() => _mode = v ? ThemeMode.dark : ThemeMode.light),
      ),
    );
  }
}

class ChatScreen extends StatefulWidget {
  final bool isDark;
  final ValueChanged<bool> onToggleTheme;
  const ChatScreen({super.key, required this.isDark, required this.onToggleTheme});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _textCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  final List<Message> _messages = [
    Message(text: "Chào! 👋", isMe: false, time: DateTime.now().subtract(const Duration(minutes: 10))),
    Message(text: "Hello!", isMe: true, time: DateTime.now().subtract(const Duration(minutes: 9, seconds: 30))),
    Message(text: "Chiểu rảnh không, đi ăn nha.", isMe: true, time: DateTime.now().subtract(const Duration(minutes: 9))),
    Message(text: "Ok.", isMe: false, time: DateTime.now().subtract(const Duration(minutes: 8))),
  ];

  @override
  void initState() {
    super.initState();
    // Optional: mock incoming replies
  }

  void _send() {
    final text = _textCtrl.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _messages.add(Message(text: text, isMe: true, time: DateTime.now()));
      _textCtrl.clear();
    });
    _jumpToBottomSmooth();
    // mock reply
    Future.delayed(const Duration(seconds: 1), () {
      setState(() {
        _messages.add(Message(text: "Auto-reply: \"$text\"", isMe: false, time: DateTime.now()));
      });
      _jumpToBottomSmooth();
    });
  }

  void _jumpToBottomSmooth() {
    // delay to wait ListView to build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent + 80,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            const CircleAvatar(radius: 16, child: Text('NH')),
            const SizedBox(width: 8),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: const [
              Text('Ngoc huy', style: TextStyle(fontWeight: FontWeight.w600)),
              Text('online', style: TextStyle(fontSize: 12)),
            ]),
          ],
        ),
        actions: [
          IconButton(onPressed: () {}, icon: const Icon(Icons.call_outlined)),
          IconButton(onPressed: () {}, icon: const Icon(Icons.videocam_outlined)),
          Row(children: [
            const Icon(Icons.light_mode, size: 18),
            Switch(value: widget.isDark, onChanged: widget.onToggleTheme),
            const Icon(Icons.dark_mode, size: 18),
            const SizedBox(width: 8),
          ]),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollCtrl,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final m = _messages[index];
                final isFirstInGroup = index == 0 || _messages[index - 1].isMe != m.isMe;
                return MessageBubble(
                  message: m,
                  isFirstInGroup: isFirstInGroup,
                );
              },
            ),
          ),
          _Composer(
            controller: _textCtrl,
            onSend: _send,
          ),
        ],
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onSend;
  const _Composer({super.key, required this.controller, required this.onSend});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
        child: Row(
          children: [
            IconButton(onPressed: () {}, icon: const Icon(Icons.add_circle_outline)),
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  color: Theme.of(context).colorScheme.surfaceVariant,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: controller,
                        minLines: 1,
                        maxLines: 4,
                        decoration: const InputDecoration(
                          hintText: "Message",
                          border: InputBorder.none,
                        ),
                        onSubmitted: (_) => onSend(),
                      ),
                    ),
                    IconButton(onPressed: onSend, icon: const Icon(Icons.send)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class MessageBubble extends StatelessWidget {
  final Message message;
  final bool isFirstInGroup;
  const MessageBubble({super.key, required this.message, required this.isFirstInGroup});

  @override
  Widget build(BuildContext context) {
    final align = message.isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start;
    final radius = BorderRadius.only(
      topLeft: Radius.circular(message.isMe ? 16 : 4),
      topRight: Radius.circular(message.isMe ? 4 : 16),
      bottomLeft: const Radius.circular(16),
      bottomRight: const Radius.circular(16),
    );

    final bubbleColor = message.isMe
        ? Theme.of(context).colorScheme.primaryContainer
        : Theme.of(context).colorScheme.surfaceVariant;

    final textColor = message.isMe
        ? Theme.of(context).colorScheme.onPrimaryContainer
        : Theme.of(context).colorScheme.onSurfaceVariant;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        message.isMe ? 64 : 12,
        isFirstInGroup ? 8 : 2,
        message.isMe ? 12 : 64,
        2,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: message.isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!message.isMe && isFirstInGroup)
            const Padding(
              padding: EdgeInsets.only(right: 8.0),
              child: CircleAvatar(radius: 14, child: Text('AB', style: TextStyle(fontSize: 11))),
            )
          else if (!message.isMe)
            const SizedBox(width: 36),
          Flexible(
            child: Column(
              crossAxisAlignment: align,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(color: bubbleColor, borderRadius: radius),
                  child: Text(message.text, style: TextStyle(color: textColor)),
                ),
                const SizedBox(height: 4),
                Text(
                  _fmtTime(message.time),
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Theme.of(context).textTheme.labelSmall?.color?.withOpacity(0.7),
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String _fmtTime(DateTime d) {
  final h = d.hour.toString().padLeft(2, '0');
  final m = d.minute.toString().padLeft(2, '0');
  return '$h:$m';
}

class Message {
  final String text;
  final bool isMe;
  final DateTime time;
  Message({required this.text, required this.isMe, required this.time});
}
