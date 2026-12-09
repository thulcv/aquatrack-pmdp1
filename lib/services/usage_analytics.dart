import '../models/water_usage.dart';

// ---------- Functional-style processing (pure functions, no mutation) ----------

typedef Usages = List<WaterUsage>;

/// Function composition: compose(f, g)(x) == g(f(x))
C Function(A) compose<A, B, C>(B Function(A) f, C Function(B) g) => (a) => g(f(a));

/// Higher-order: returns a lambda that keeps only records for one day.
Usages Function(Usages) onDay(DateTime d) => (list) => list
    .where((u) => u.date.year == d.year && u.date.month == d.month && u.date.day == d.day)
    .toList();

/// fold/reduce: sum litres.
double totalLitres(Usages list) => list.fold(0.0, (sum, u) => sum + u.litres);

/// fold into a map: litres per category (shower, garden, ...).
Map<String, double> byCategory(Usages list) => list.fold(<String, double>{}, (m, u) => {
  ...m,
  u.category: (m[u.category] ?? 0) + u.litres,
});

/// map + lambda: litres per record.
List<double> litresList(Usages list) => list.map((u) => u.litres).toList();

/// Composed pipeline: records -> that day's records -> total litres.
double Function(Usages) dailyTotal(DateTime d) => compose(onDay(d), totalLitres);

/// Composed pipeline: records -> that day's records -> category breakdown.
Map<String, double> Function(Usages) dailyBreakdown(DateTime d) => compose(onDay(d), byCategory);

/// Recursion: running (cumulative) total of a list of numbers.
List<double> runningTotal(List<double> xs, [double acc = 0]) =>
    xs.isEmpty ? [] : [acc + xs.first, ...runningTotal(xs.sublist(1), acc + xs.first)];