import 'dart:convert';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'config.dart';
import 'package:url_launcher/url_launcher.dart';

void main() {
  runApp(const NewsApp());
}

class NewsApp extends StatefulWidget {
  const NewsApp({super.key});
  @override
  State<NewsApp> createState() => _NewsAppState();
}

class _NewsAppState extends State<NewsApp> {
  ThemeMode _mode = ThemeMode.system;
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'News Reader',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo), useMaterial3: true),
      darkTheme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo, brightness: Brightness.dark), useMaterial3: true),
      themeMode: _mode,
      home: NewsHome(
        isDark: _mode == ThemeMode.dark,
        onToggleTheme: (v) => setState(() => _mode = v ? ThemeMode.dark : ThemeMode.light),
      ),
    );
  }
}

class NewsHome extends StatefulWidget {
  final bool isDark;
  final ValueChanged<bool> onToggleTheme;
  const NewsHome({super.key, required this.isDark, required this.onToggleTheme});

  @override
  State<NewsHome> createState() => _NewsHomeState();
}

class _NewsHomeState extends State<NewsHome> {
  final TextEditingController _queryCtrl = TextEditingController();
  String _country = defaultCountry;
  String _category = 'general';
  late Future<List<Article>> _future;

  final List<String> countries = const ['us','gb','au','ca','in','jp','de','fr','vn'];
  final List<String> categories = const ['general','business','entertainment','health','science','sports','technology'];

  @override
  void initState() {
    super.initState();
    _future = fetchTopHeadlines();
  }

  Future<List<Article>> fetchTopHeadlines({String? query}) async {
    final endpoint = Uri.https('newsapi.org', '/v2/top-headlines', {
      'country': _country,
      'category': _category,
      if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
      'pageSize': '50',
      'apiKey': newsApiKey,
    });

    try {
      final res = await http.get(endpoint).timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) {
        throw HttpException('HTTP ${res.statusCode}: ${res.body}');
      }
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (data['status'] != 'ok') {
        throw Exception('API error: ${data['message'] ?? 'unknown'}');
      }
      final List arts = data['articles'] ?? [];
      return arts.map((e) => Article.fromJson(e)).where((a) => a.title.isNotEmpty).toList();
    } on TimeoutException {
      throw Exception('Request timed out. Please try again.');
    } catch (e) {
      rethrow;
    }
  }

  void _search() {
    setState(() {
      _future = fetchTopHeadlines(query: _queryCtrl.text);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('News Reader'),
        actions: [
          DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _country,
              items: countries.map((c) => DropdownMenuItem(value: c, child: Text(c.toUpperCase()))).toList(),
              onChanged: (v) => setState(() { _country = v!; _future = fetchTopHeadlines(query: _queryCtrl.text); }),
            ),
          ),
          const SizedBox(width: 8),
          DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _category,
              items: categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
              onChanged: (v) => setState(() { _category = v!; _future = fetchTopHeadlines(query: _queryCtrl.text); }),
            ),
          ),
          const SizedBox(width: 12),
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
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _queryCtrl,
                    onSubmitted: (_) => _search(),
                    decoration: const InputDecoration(
                      hintText: 'Search news...',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.search),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(onPressed: _search, icon: const Icon(Icons.search), label: const Text('Search')),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Article>>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) {
                  return _ErrorView(
                    message: snap.error.toString(),
                    onRetry: () => setState(() => _future = fetchTopHeadlines(query: _queryCtrl.text)),
                  );
                }
                final list = snap.data ?? [];
                if (list.isEmpty) {
                  return const _EmptyView();
                }
                return ListView.builder(
                  itemCount: list.length,
                  itemBuilder: (context, i) {
                    final a = list[i];
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      child: ListTile(
                        leading: a.urlToImage != null
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: Image.network(
                                  a.urlToImage!,
                                  width: 72,
                                  height: 72,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => const Icon(Icons.broken_image),
                                ),
                              )
                            : const SizedBox(width: 0),
                        title: Text(a.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                        subtitle: Text(a.sourceName ?? '', maxLines: 1, overflow: TextOverflow.ellipsis),
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ArticleDetail(article: a))),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorView({required this.message, required this.onRetry, super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 64),
            const SizedBox(height: 12),
            Text('Oops, something went wrong.', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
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
          Icon(Icons.article_outlined, size: 64),
          SizedBox(height: 8),
          Text('No articles found.'),
        ],
      ),
    );
  }
}

class ArticleDetail extends StatelessWidget {
  final Article article;
  const ArticleDetail({super.key, required this.article});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(article.sourceName ?? 'Detail')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (article.urlToImage != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(article.urlToImage!, fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Icon(Icons.broken_image, size: 48)),
            ),
          const SizedBox(height: 12),
          Text(article.title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          if (article.description != null) Text(article.description!),
          const SizedBox(height: 12),
          if (article.url != null)
            FilledButton.icon(
              onPressed: () async {
                final uri = Uri.parse(article.url!);
                if (await canLaunchUrl(uri)) await launchUrl(uri, mode: LaunchMode.externalApplication);
              },
              icon: const Icon(Icons.open_in_new),
              label: const Text('Open in Browser'),
            ),
        ],
      ),
    );
  }
}

class Article {
  final String title;
  final String? description;
  final String? url;
  final String? urlToImage;
  final String? sourceName;

  Article({required this.title, this.description, this.url, this.urlToImage, this.sourceName});

  factory Article.fromJson(Map<String,dynamic> json) {
    return Article(
      title: (json['title'] ?? '') as String,
      description: json['description'] as String?,
      url: json['url'] as String?,
      urlToImage: json['urlToImage'] as String?,
      sourceName: (json['source'] != null ? (json['source']['name'] as String?) : null),
    );
  }
}

class HttpException implements Exception {
  final String message;
  HttpException(this.message);
  @override
  String toString() => message;
}
