import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'app_info.dart';
import 'screens/about_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppInfo.init();
  runApp(const TrendBitesApp());
}


class TrendBitesApp extends StatelessWidget {
  const TrendBitesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TrendBites',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.blue,
      ),
      home: const TrendScreen(),
    );
  }
}

class TrendScreen extends StatefulWidget {
  const TrendScreen({super.key});

  @override
  State<TrendScreen> createState() => _TrendScreenState();
}

class _TrendScreenState extends State<TrendScreen> {
  final List<String> categories = [
    'tech',
    'gaming',
    'politics',
    'fashion',
    'crypto',
    'music',
    'movies'
  ];

  String selectedCategory = 'tech';
  bool isLoading = false;
  String? error;
  List<TrendItem> items = [];
  Map<String, dynamic>? _backendVersionMetaData;
  
  
  //static const String baseUrl = "http://localhost:3000";
  static const String baseUrl = "http://10.0.2.2:3000";

 

  @override
  void initState() {
    super.initState();   
    fetchTrends();
  }
   

  Future<void> fetchTrends() async {
    setState(() {
      isLoading = true;
      error = null;
    });

    try {
      final uri = Uri.parse('$baseUrl/trends?category=$selectedCategory');
      print('FETCHING: $uri');

      final response = await http.get(uri).timeout(const Duration(seconds: 5));

      if (response.statusCode != 200) {
        print('ERROR FETCHING: $uri');
        throw Exception('Server error ${response.statusCode}');
      }
      print('SUCCESSFULLY FETCHED: $uri');
      final data = jsonDecode(response.body);
      final List list = data['items'];

      items = list.map((e) => TrendItem.fromJson(e)).toList();
    } catch (e) {
      error = e.toString();
    }

    setState(() {
      isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('TrendBites'),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => AboutScreen(backendMeta: _backendVersionMetaData)
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          _buildCategoryRow(),
          Expanded(child: _buildContent()),
        ],
      ),
    );
  }

  Widget _buildCategoryRow() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.all(8),
      child: Row(
        children: categories.map((cat) {
          final selected = cat == selectedCategory;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: ChoiceChip(
              label: Text(cat.toUpperCase()),
              selected: selected,
              onSelected: (_) {
                setState(() {
                  selectedCategory = cat;
                });
                fetchTrends();
              },
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildContent() {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(error!, style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: fetchTrends,
              child: const Text('Retry'),
            )
          ],
        ),
      );
    }

    if (items.isEmpty) {
      return const Center(child: Text('No trends found'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: items.length,
      itemBuilder: (context, index) {
        return TrendCard(item: items[index]);
      },
    );
  }
}

class TrendCard extends StatelessWidget {
  final TrendItem item;

  const TrendCard({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: item.url != null ? () => _open(item.url!) : null,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.title,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                item.summary,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 12),
              Text(
                item.source,
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _open(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}

class TrendItem {
  final String title;
  final String summary;
  final String source;
  final String? url;

  TrendItem({
    required this.title,
    required this.summary,
    required this.source,
    this.url,
  });

  factory TrendItem.fromJson(Map<String, dynamic> json) {
    return TrendItem(
      title: json['title'],
      summary: json['summary'],
      source: json['source'],
      url: json['url'],
    );
  }
}
