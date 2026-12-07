import 'package:flutter/material.dart';
import '../services/usage_repository.dart';
import '../services/usage_analytics.dart';
import '../services/rule_engine.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});
  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  late DateTime selectedDay;

  @override
  void initState() {
    super.initState();
    selectedDay = DateTime(2026, 12, 2);
  }

  Future<void> pickDay() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDay,
      firstDate: DateTime(2026, 1, 1),
      lastDate: DateTime(2027, 12, 31),
    );
    if (picked != null) setState(() => selectedDay = picked);
  }

  void exportData() {
    final jsonData = UsageRepository.instance.exportToJson();

    debugPrint('--- EXPORTED JSON DATA ---');
    debugPrint(jsonData.toString());
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Data exported to console!'),
        backgroundColor: Color(0xFF35A879),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final all = UsageRepository.instance.all;
    final dayRecords = onDay(selectedDay)(all);
    final total = totalLitres(dayRecords);
    final breakdown = byCategory(dayRecords);
    final cumulative = runningTotal(litresList(dayRecords));
    final insights = evaluate(all, selectedDay);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Usage Report'),
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: exportData,
            tooltip: 'Export JSON',
          ),
          IconButton(
            icon: const Icon(Icons.calendar_today),
            onPressed: pickDay,
            tooltip: 'Change day',
          ),
        ],
      ),
      body: ListView(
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
            final isAlert = msg.startsWith('ALERT');
            final isOk = msg.startsWith('OK');
            final icon = isAlert ? Icons.warning_amber : isOk ? Icons.check_circle : Icons.lightbulb_outline;
            final color = isAlert ? const Color(0xFFD84315) : isOk ? const Color(0xFF35A879) : const Color(0xFFF9A825);
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(leading: Icon(icon, color: color), title: Text(msg)),
            );
          }),

          const SizedBox(height: 25),

          const Text('Activity Breakdown', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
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
      ),
    );
  }
}