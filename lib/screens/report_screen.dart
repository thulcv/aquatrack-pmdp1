import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/household.dart';
import '../models/water_usage.dart';
import '../services/database_helper.dart';
import '../services/usage_analytics.dart';
import '../services/rule_engine.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});
  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  late Future<(List<WaterUsage>, Household)> _future;
  DateTime selectedDay = DateTime.now();

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<(List<WaterUsage>, Household)> _load() async {
    final db = DatabaseHelper.instance;
    final usages = await db.getAllUsages();
    final household = await db.getDefaultHousehold();
    return (usages, household);
  }

  void _reload() => setState(() => _future = _load());

  Future<void> pickDay() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDay,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => selectedDay = picked);
  }

  Future<void> exportData() async {
    final usages = await DatabaseHelper.instance.getAllUsages();
    final json = jsonEncode(usages.map((u) => u.toMap()).toList());
    debugPrint('--- EXPORTED JSON DATA ---');
    debugPrint(json);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Data exported to console!'),
        backgroundColor: Color(0xFF35A879),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Usage Report'),
        actions: [
          IconButton(icon: const Icon(Icons.share), onPressed: exportData, tooltip: 'Export JSON'),
          IconButton(icon: const Icon(Icons.calendar_today), onPressed: pickDay, tooltip: 'Change day'),
        ],
      ),
      body: FutureBuilder<(List<WaterUsage>, Household)>(
        future: _future,
        builder: (context, snap) {
          // 1) LOADING
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          // 2) ERROR
          if (snap.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 48),
                  const SizedBox(height: 8),
                  Text('Could not load report:\n${snap.error}', textAlign: TextAlign.center),
                  const SizedBox(height: 8),
                  ElevatedButton(onPressed: _reload, child: const Text('Retry')),
                ],
              ),
            );
          }
          final (all, household) = snap.data!;
          // 3) EMPTY
          if (all.isEmpty) {
            return const Center(
              child: Text('No water usage recorded yet.\nAdd a record to see your report.', textAlign: TextAlign.center),
            );
          }
          // 4) DATA
          return _report(all, household);
        },
      ),
    );
  }

  Widget _report(List<WaterUsage> all, Household household) {
    final dayRecords = onDay(selectedDay)(all);
    final total = totalLitres(dayRecords);
    final breakdown = byCategory(dayRecords);
    final cumulative = runningTotal(litresList(dayRecords));
    final insights = evaluate(all, selectedDay, household);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          padding: const EdgeInsets.all(25),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF1689C5), Color(0xFF45B6D8)]),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Recorded Water Usage — ${selectedDay.day}/${selectedDay.month}/${selectedDay.year}',
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 12),
              Text(
                '${total.toStringAsFixed(1)} L',
                style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white),
              ),
            ],
          ),
        ),
        const SizedBox(height: 25),
        const Text('Rule-Based Insights', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        ...insights.map((msg) {
          final isAlert = msg.startsWith('R1');
          final isOk = msg.startsWith('OK');
          final icon = isAlert ? Icons.warning_amber : isOk ? Icons.check_circle : Icons.lightbulb_outline;
          final color = isAlert
              ? const Color(0xFFD84315)
              : isOk
              ? const Color(0xFF35A879)
              : const Color(0xFFF9A825);
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(leading: Icon(icon, color: color), title: Text(msg)),
          );
        }),
        const SizedBox(height: 25),
        const Text('Activity Breakdown', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        if (dayRecords.isEmpty)
          const Text('No records for this day. Use the calendar icon to pick another day.'),
        ...dayRecords.asMap().entries.map((entry) {
          final i = entry.key;
          final item = entry.value;
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(child: Text(item.activity)),
                      Text('${item.litres.toStringAsFixed(0)} L'),
                    ],
                  ),
                  const SizedBox(height: 6),
                  LinearProgressIndicator(
                    value: total > 0 ? item.litres / total : 0.0,
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Running total: ${cumulative[i].toStringAsFixed(0)} L',
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ),
          );
        }),
        const SizedBox(height: 25),
        const Text('Category Summary', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        ...breakdown.entries.map((e) => ListTile(
          dense: true,
          leading: const Icon(Icons.water_drop, color: Color(0xFF1689C5)),
          title: Text(e.key[0].toUpperCase() + e.key.substring(1)),
          trailing: Text('${e.value.toStringAsFixed(0)} L', style: const TextStyle(fontWeight: FontWeight.bold)),
        )),
      ],
    );
  }
}