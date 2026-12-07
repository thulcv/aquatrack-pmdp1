import 'usage_analytics.dart';

const Map<String, double> facts = {
  'householdSize': 4,
  'perPersonDailyLimitL': 200,
  'gardenShareLimit': 0.30,
  'showerPerPersonLimitL': 100,
};

class DayContext {
  final double total;
  final Map<String, double> breakdown;
  const DayContext(this.total, this.breakdown);
  double part(String c) => breakdown[c] ?? 0;
}

class Rule {
  final String id, advice;
  final bool Function(DayContext) condition;
  const Rule(this.id, this.advice, this.condition);
}

final List<Rule> rules = [
  Rule('R1', 'ALERT: Daily limit exceeded. Reduce usage tomorrow.',
          (c) => c.total > facts['householdSize']! * facts['perPersonDailyLimitL']!),
  Rule('R2', 'TIP: Garden uses too much water.',
          (c) => c.total > 0 && c.part('garden') / c.total > facts['gardenShareLimit']!),
  Rule('R3', 'TIP: Showers too long. Aim for 5 minutes per person.',
          (c) => c.part('shower') / facts['householdSize']! > facts['showerPerPersonLimitL']!),
];

List<String> evaluate(Usages all, DateTime day) {
  final todays = onDay(day)(all);
  final ctx = DayContext(totalLitres(todays), byCategory(todays));
  final fired = rules.where((r) => r.condition(ctx)).map((r) => '${r.id}: ${r.advice}').toList();
  return fired.isEmpty ? ['OK: Water usage is efficient. Keep it up!'] : fired;
}