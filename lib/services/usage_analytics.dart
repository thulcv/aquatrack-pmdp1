import '../models/water_usage.dart';

typedef Usages = List<WaterUsage>;

C Function(A) compose<A, B, C>(B Function(A) f, C Function(B) g) => (a) => g(f(a));

Usages Function(Usages) onDay(DateTime d) => (list) => list
    .where((u) => u.date.year == d.year && u.date.month == d.month && u.date.day == d.day)
    .toList();

double totalLitres(Usages list) => list.fold(0.0, (sum, u) => sum + u.litres);

Map<String, double> byCategory(Usages list) => list.fold(<String, double>{},
        (m, u) => {...m, u.category: (m[u.category] ?? 0) + u.litres});

List<double> litresList(Usages list) => list.map((u) => u.litres).toList();

double Function(Usages) dailyTotal(DateTime d) => compose(onDay(d), totalLitres);

Map<String, double> Function(Usages) dailyBreakdown(DateTime d) => compose(onDay(d), byCategory);

List<double> runningTotal(List<double> xs, [double acc = 0]) =>
    xs.isEmpty ? [] : [acc + xs.first, ...runningTotal(xs.sublist(1), acc + xs.first)];