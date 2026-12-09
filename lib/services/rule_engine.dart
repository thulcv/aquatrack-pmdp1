import '../models/household.dart';
import 'usage_analytics.dart';

// ---------- Rule-based decision feature ----------

/// FACTS: household size and daily limit come from the database (households table);
/// the others are fixed thresholds.
const Map<String, double> facts = {
  'gardenShareLimit': 0.30, // garden > 30% of daily use = wasteful
  'showerPerPersonLimitL': 100, // litres of shower per person per day
  'showerFlowRateLpm': 9,
  'laundryLitresPerLoad': 60,
};

class DayContext {
  final double total;
  final Map<String, double> breakdown;
  final Household household;
  const DayContext(this.total, this.breakdown, this.household);
  double part(String c) => breakdown[c] ?? 0;
}

class Rule {
  final String id, advice;
  final bool Function(DayContext) condition;
  const Rule(this.id, this.advice, this.condition);
}

/// RULES (3 + 1 default)
final List<Rule> rules = [
  Rule('R1', 'ALERT: Daily limit exceeded. Reduce usage tomorrow.',
          (c) => c.total > c.household.members * c.household.dailyLimitPerPerson),
  Rule('R2', 'TIP: Garden uses too much water. Water early/late and shorter.',
          (c) => c.total > 0 && c.part('garden') / c.total > facts['gardenShareLimit']!),
  Rule('R3', 'TIP: Showers too long. Aim for 5 minutes per person.',
          (c) => c.part('shower') / c.household.members > facts['showerPerPersonLimitL']!),
];

/// Forward-chaining: fire every rule whose condition is true; default if none.
List<String> evaluate(Usages all, DateTime day, Household household) {
  final todays = onDay(day)(all);
  final ctx = DayContext(totalLitres(todays), byCategory(todays), household);
  final fired = rules.where((r) => r.condition(ctx)).map((r) => '${r.id}: ${r.advice}').toList();
  return fired.isEmpty ? ['OK: Water usage is efficient. Keep it up!'] : fired;
}