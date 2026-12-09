import 'package:flutter/material.dart';
import '../models/household.dart';
import '../models/water_usage.dart';
import '../services/database_helper.dart';
import '../services/usage_analytics.dart';
import '../services/rule_engine.dart';

class DailySummary extends StatefulWidget {
  const DailySummary({super.key});
  @override
  State<DailySummary> createState() => _DailySummaryState();
}

class _DailySummaryState extends State<DailySummary> {
  late Future<(List<WaterUsage>, Household)> _future;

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

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<(List<WaterUsage>, Household)>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return Text('Could not load summary: ${snap.error}');
        }
        final (usages, household) = snap.data!;
        final today = DateTime.now();
        final todays = onDay(today)(usages);
        if (todays.isEmpty) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('No usage recorded today. Add a record to see your summary.'),
            ),
          );
        }
        final total = totalLitres(todays);
        final breakdown = byCategory(todays);
        final advice = evaluate(usages, today, household);
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Today: ${total.toStringAsFixed(0)} L "
                    "(limit ${(household.members * household.dailyLimitPerPerson).toStringAsFixed(0)} L)"),
                const SizedBox(height: 8),
                ...breakdown.entries.map((e) => Text('${e.key}: ${e.value.toStringAsFixed(0)} L')),
                const Divider(),
                ...advice.map((a) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(a),
                )),
              ],
            ),
          ),
        );
      },
    );
  }
}