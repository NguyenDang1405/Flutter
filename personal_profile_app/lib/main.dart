import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  ThemeMode _themeMode = ThemeMode.system;

  void _toggleTheme(bool isDark) {
    setState(() {
      _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Personal Profile',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo, brightness: Brightness.dark),
        useMaterial3: true,
      ),
      themeMode: _themeMode,
      home: HomeScreen(
        onThemeChanged: _toggleTheme,
        themeMode: _themeMode,
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  final void Function(bool isDark) onThemeChanged;
  final ThemeMode themeMode;

  const HomeScreen({super.key, required this.onThemeChanged, required this.themeMode});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      ProfilePage(themeMode: widget.themeMode, onThemeChanged: widget.onThemeChanged),
      LinksPage(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Personal Profile'),
        actions: [
          Row(
            children: [
              const Icon(Icons.light_mode),
              Switch(
                value: widget.themeMode == ThemeMode.dark,
                onChanged: widget.onThemeChanged,
                thumbIcon: WidgetStateProperty.resolveWith<Icon?>(
                  (states) => Icon(widget.themeMode == ThemeMode.dark ? Icons.dark_mode : Icons.light_mode),
                ),
              ),
              const Icon(Icons.dark_mode),
              const SizedBox(width: 8),
            ],
          ),
        ],
      ),
      body: pages[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.person), label: 'Profile'),
          NavigationDestination(icon: Icon(Icons.link), label: 'Links'),
        ],
      ),
    );
  }
}

class ProfilePage extends StatelessWidget {
  final ThemeMode themeMode;
  final void Function(bool isDark) onThemeChanged;
  const ProfilePage({super.key, required this.themeMode, required this.onThemeChanged});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 800;
        final content = [
          const _HeaderCard(),
          const _SkillsCard(),
          const _AboutCard(),
          const _ContactCard(),
        ];

        if (isWide) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: GridView.count(
              crossAxisCount: 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 1.3,
              children: content,
            ),
          );
        } else {
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: content.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (_, i) => content[i],
          );
        }
      },
    );
  }
}

class LinksPage extends StatelessWidget {
  LinksPage({super.key});

  final List<_SocialLink> links = [
    _SocialLink(icon: Icons.web, label: 'Website', url: 'https://example.com'),
    _SocialLink(icon: Icons.alternate_email, label: 'Email', url: 'mailto:lengochuy1104@gmail.com'),
    _SocialLink(icon: Icons.code, label: 'GitHub', url: 'https://github.com/ngochuy-1104'),
    _SocialLink(icon: Icons.business, label: 'LinkedIn', url: 'https://www.linkedin.com/in/ngoc-huy-le-6110782a1/'),
  ];

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: links.length,
      itemBuilder: (context, index) {
        final l = links[index];
        return Card(
          child: ListTile(
            leading: Icon(l.icon),
            title: Text(l.label),
            subtitle: Text(l.url),
            trailing: const Icon(Icons.open_in_new),
            onTap: () => _launchUrl(l.url),
          ),
        );
      },
    );
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const CircleAvatar(
              radius: 48,
              backgroundImage: AssetImage('assets/profile.png'),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text('Ngoc Huy', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                  SizedBox(height: 8),
                  Text('Mobile Developer • Flutter • Cross-Platform', style: TextStyle(fontSize: 16)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SkillsCard extends StatelessWidget {
  const _SkillsCard();

  @override
  Widget build(BuildContext context) {
    final skills = ['Flutter', 'Dart', 'Firebase', 'REST API', 'UI/UX', 'Git'];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Skills', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: skills.map((s) => Chip(label: Text(s))).toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class _AboutCard extends StatelessWidget {
  const _AboutCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text('About Me', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            SizedBox(height: 8),
            Text(
              'A short bio goes here. You can talk about your interests, goals, and what you enjoy building. '
              'Keep it concise and friendly. This app demonstrates responsive UI, cards, list tiles, '
              'and a dark mode toggle.',
            ),
          ],
        ),
      ),
    );
  }
}

class _ContactCard extends StatelessWidget {
  const _ContactCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        children: const [
          ListTile(
            leading: Icon(Icons.email),
            title: Text('Email'),
            subtitle: Text('lengochuy1104@gmail.com'),
          ),
          Divider(height: 0),
          ListTile(
            leading: Icon(Icons.phone),
            title: Text('Phone'),
            subtitle: Text('+84 796 779 711'),
          ),
          Divider(height: 0),
          ListTile(
            leading: Icon(Icons.place),
            title: Text('Location'),
            subtitle: Text('Da Nang, Vietnam'),
          ),
        ],
      ),
    );
  }
}

class _SocialLink {
  final IconData icon;
  final String label;
  final String url;
  _SocialLink({required this.icon, required this.label, required this.url});
}

Future<void> _launchUrl(String url) async {
  final uri = Uri.parse(url);
  if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
    throw 'Could not launch $url';
  }
}
