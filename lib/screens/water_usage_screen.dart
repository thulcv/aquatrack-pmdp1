import 'package:flutter/material.dart';
import '../models/water_usage.dart';
import '../services/usage_repository.dart';
import '../widgets/usage_card.dart';
import 'add_usage_screen.dart';

class WaterUsageScreen extends StatefulWidget {
  const WaterUsageScreen({super.key});
  @override
  State<WaterUsageScreen> createState() => _WaterUsageScreenState();
}

class _WaterUsageScreenState extends State<WaterUsageScreen> {
  Future<void> openForm([WaterUsage? usage]) async {
    final result = await Navigator.push<WaterUsage>(context, MaterialPageRoute(builder: (_) => AddUsageScreen(usage: usage)));
    if (!mounted || result == null) return;
    setState(() {});
  }

  Future<void> delete(WaterUsage item) async {
    await UsageRepository.instance.remove(item.id);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final records = UsageRepository.instance.all;
    return Scaffold(
      appBar: AppBar(title: const Text('Water Usage')),
      floatingActionButton: FloatingActionButton(onPressed: () => openForm(), child: const Icon(Icons.add)),
      body: records.isEmpty
          ? const Center(child: Text('No water usage records yet.'))
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: records.length,
        itemBuilder: (context, index) {
          final item = records[index];
          return UsageCard(usage: item, onEdit: () => openForm(item), onDelete: () => delete(item));
        },
      ),
    );
  }
}