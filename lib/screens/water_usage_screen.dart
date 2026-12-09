import 'package:flutter/material.dart';
import '../models/water_usage.dart';
import '../services/database_helper.dart';
import '../widgets/usage_card.dart';
import 'add_usage_screen.dart';

class WaterUsageScreen extends StatefulWidget {
  const WaterUsageScreen({super.key});
  @override
  State<WaterUsageScreen> createState() => _WaterUsageScreenState();
}

class _WaterUsageScreenState extends State<WaterUsageScreen> {
  late Future<List<WaterUsage>> _future;

  @override
  void initState() {
    super.initState();
    _future = DatabaseHelper.instance.getAllUsages();
  }

  void _reload() {
    setState(() {
      _future = DatabaseHelper.instance.getAllUsages();
    });
  }

  // CREATE (no argument) or UPDATE (pass an existing record)
  Future<void> _openForm([WaterUsage? existing]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => AddUsageScreen(existing: existing)),
    );
    if (saved == true) _reload();
  }

  // DELETE
  Future<void> _delete(WaterUsage u) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete record?'),
        content: Text('Remove "${u.activity}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true) return;
    await DatabaseHelper.instance.deleteUsage(u.id!);
    if (!mounted) return;
    _reload();
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Record deleted')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Water Usage')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openForm(),
        child: const Icon(Icons.add),
      ),
      body: FutureBuilder<List<WaterUsage>>(
        future: _future,
        builder: (context, snapshot) {
          // 1) LOADING
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          // 2) ERROR
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 48),
                  const SizedBox(height: 8),
                  Text('Something went wrong:\n${snapshot.error}', textAlign: TextAlign.center),
                  const SizedBox(height: 8),
                  ElevatedButton(onPressed: _reload, child: const Text('Retry')),
                ],
              ),
            );
          }
          final items = snapshot.data ?? [];
          // 3) EMPTY
          if (items.isEmpty) {
            return const Center(
              child: Text('No water usage recorded yet.\nTap + to add your first record.',
                  textAlign: TextAlign.center),
            );
          }
          // 4) DATA
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            itemBuilder: (context, i) {
              final u = items[i];
              return UsageCard(
                usage: u,
                onEdit: () => _openForm(u),
                onDelete: () => _delete(u),
              );
            },
          );
        },
      ),
    );
  }
}