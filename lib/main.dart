import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const ApiPracticeApp());
}

class ApiPracticeApp extends StatelessWidget {
  const ApiPracticeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lecture 7 — APIs & Networking',
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.indigo),
      home: const PostsScreen(),
      routes: {
        CurrencyScreen.route: (_) => const CurrencyScreen(),
        NewPostScreen.route: (_) => const NewPostScreen(),
      },
    );
  }
}

/// PART A, B, C  (Tasks 1–8)
class PostsScreen extends StatefulWidget {
  const PostsScreen({super.key});

  @override
  State<PostsScreen> createState() => _PostsScreenState();
}

class _PostsScreenState extends State<PostsScreen> {
  late Future<List<Map<String, dynamic>>> _postsFuture;

  @override
  void initState() {
    super.initState();
    _postsFuture = _fetchPosts();
  }

  Future<List<Map<String, dynamic>>> _fetchPosts() async {
    final res = await http.get(
      Uri.parse('https://jsonplaceholder.typicode.com/posts'),
    );

    if (res.statusCode != 200) {
      throw Exception('Failed to load posts: ${res.statusCode}');
    }

    final data = jsonDecode(res.body) as List;
    final list = data.cast<Map<String, dynamic>>();
    return list;
  }

  void _retry() {
    setState(() {
      _postsFuture = _fetchPosts();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Posts (JSONPlaceholder)'),
        actions: [
          IconButton(
            tooltip: 'New Post (Task 9–10)',
            onPressed: () => Navigator.pushNamed(context, NewPostScreen.route),
            icon: const Icon(Icons.add),
          ),
          IconButton(
            tooltip: 'Currency API (Task 11)',
            onPressed: () => Navigator.pushNamed(context, CurrencyScreen.route),
            icon: const Icon(Icons.currency_exchange),
          ),
        ],
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _postsFuture,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snap.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Error: ${snap.error}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.red),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _retry,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          final posts = snap.data ?? [];
          return ListView.separated(
            itemCount: posts.length,
            separatorBuilder: (_, __) => const Divider(height: 0),
            itemBuilder: (context, i) {
              final p = posts[i];
              return ListTile(
                title: Text(p['title'] ?? ''),
                subtitle: Text('Post #${p['id']} — user ${p['userId']}'),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PostDetailsScreen(
                        title: p['title'] ?? '',
                        body: p['body'] ?? '',
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

class PostDetailsScreen extends StatelessWidget {
  final String title;
  final String body;

  const PostDetailsScreen({super.key, required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Post Details')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(body),
          ],
        ),
      ),
    );
  }
}

/// PART D (Tasks 9–10)
class NewPostScreen extends StatefulWidget {
  static const route = '/new-post';
  const NewPostScreen({super.key});

  @override
  State<NewPostScreen> createState() => _NewPostScreenState();
}

class _NewPostScreenState extends State<NewPostScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtl = TextEditingController();
  final _bodyCtl = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _titleCtl.dispose();
    _bodyCtl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _submitting = true);
    final payload = {
      'title': _titleCtl.text.trim(),
      'body': _bodyCtl.text.trim(),
    };

    final endpoints = [
      Uri.parse('https://reqres.in/api/users'), // primary (ReqRes)
      Uri.parse('https://jsonplaceholder.typicode.com/posts'), // fallback
    ];

    Object? lastError;

    try {
      for (final uri in endpoints) {
        try {
          final res = await http.post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(payload),
          );

          if (res.statusCode >= 200 && res.statusCode < 300) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Post submitted successfully to ${uri.host}.')),
              );
            }
            return;
          } else {
            lastError = Exception('Submission failed (${res.statusCode}) to ${uri.host}');
          }
        } catch (e) {
          lastError = e;
        }
      }

      // All endpoints failed
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $lastError')),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New Post')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _titleCtl,
                decoration: const InputDecoration(labelText: 'Title'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Enter a title' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _bodyCtl,
                decoration: const InputDecoration(labelText: 'Body'),
                maxLines: 5,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Enter body text' : null,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _submitting ? null : _submit,
                icon: const Icon(Icons.send),
                label: Text(_submitting ? 'Submitting…' : 'Submit'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// PART E (Task 11)
class CurrencyScreen extends StatefulWidget {
  static const route = '/currency';
  const CurrencyScreen({super.key});

  @override
  State<CurrencyScreen> createState() => _CurrencyScreenState();
}

class _CurrencyScreenState extends State<CurrencyScreen> {
  final _dateCtl = TextEditingController();
  final _codeCtl = TextEditingController(text: 'all');
  bool _loading = false;
  Object? _error;
  List<Map<String, dynamic>> _rows = [];

  @override
  void dispose() {
    _dateCtl.dispose();
    _codeCtl.dispose();
    super.dispose();
  }

  Uri _buildEndpoint() {
    final base = 'https://cbu.uz/ru/arkhiv-kursov-valyut/json/';
    final date = _dateCtl.text.trim();
    final code = _codeCtl.text.trim().toUpperCase();

    if (date.isNotEmpty && code.isNotEmpty && code != 'ALL') {
      return Uri.parse('$base$code/$date/');
    }
    if (date.isNotEmpty && (code == 'ALL' || code.isEmpty)) {
      return Uri.parse('${base}all/$date/');
    }
    return Uri.parse(base);
  }

  Future<void> _fetch() async {
    setState(() {
      _loading = true;
      _error = null;
      _rows = [];
    });

    try {
      final uri = _buildEndpoint();
      final res = await http.get(uri);
      if (res.statusCode != 200) {
        throw Exception('HTTP ${res.statusCode}');
      }

      final data = jsonDecode(res.body);
      final list = (data is List) ? data : <dynamic>[data];

      final rows = list.map<Map<String, dynamic>>((e) {
        final m = e as Map<String, dynamic>;
        return {
          'name': m['CcyNm_RU'] ?? m['CcyNm_EN'] ?? m['CcyNm_UZ'] ?? '',
          'code': m['Ccy'] ?? '',
          'rateUZS': m['Rate'] ?? '',
          'date': m['Date'] ?? '',
        };
      }).toList();

      setState(() => _rows = rows);
    } catch (e) {
      setState(() => _error = e);
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('CBU.uz Currency Rates (UZS)')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _dateCtl,
                    decoration: const InputDecoration(
                      labelText: 'Date (YYYY-MM-DD) — empty = today',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 120,
                  child: TextField(
                    controller: _codeCtl,
                    decoration: const InputDecoration(
                      labelText: 'Code (USD/RUB/all)',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _loading ? null : _fetch,
              icon: const Icon(Icons.cloud_download),
              label: const Text('Fetch Rates'),
            ),
            const SizedBox(height: 12),
            if (_loading) const LinearProgressIndicator(),
            if (_error != null)
              Text('Error: $_error', style: const TextStyle(color: Colors.red)),
            Expanded(
              child: _rows.isEmpty
                  ? const Center(child: Text('No data'))
                  : ListView.separated(
                      itemCount: _rows.length,
                      separatorBuilder: (_, __) => const Divider(height: 0),
                      itemBuilder: (context, i) {
                        final r = _rows[i];
                        return ListTile(
                          title: Text('${r['name']} (${r['code']})'),
                          subtitle: Text(
                            'Rate: ${r['rateUZS']} UZS — ${r['date']}',
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
