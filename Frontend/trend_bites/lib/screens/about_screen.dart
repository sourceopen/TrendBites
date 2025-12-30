import 'package:flutter/material.dart';
import '../app_info.dart';

class AboutScreen extends StatelessWidget {
  final Map<String, dynamic>? backendMeta;

  const AboutScreen({super.key, required this.backendMeta});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('About'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'TrendBites',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Quick bites of what’s trending',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),
            
            _infoRow('TrendBites ','Frontend'),
            _infoRow('Version', AppInfo.version),
            _infoRow('Build', AppInfo.buildNumber),

            //_infoRow('TrendBites ','Backend'),
            //_infoRow('Version', this.version),
            //_infoRow('Build', AppInfo.buildNumber),


            const SizedBox(height: 24),
            const Divider(),

            const SizedBox(height: 12),
            const Text(
              'Sources',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text('• Reddit'),
            const Text('• Hacker News'),

            const Spacer(),

            const Text(
              '© 2025 TrendBites',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
