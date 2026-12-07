import '../models/water_usage.dart';
import 'database_helper.dart';

class UsageRepository {
  UsageRepository._();
  static final UsageRepository instance = UsageRepository._();

  final List<WaterUsage> _cache = [];
  bool _loaded = false;
  int _nextId = 1;

  List<WaterUsage> get all => List.unmodifiable(_cache);

  Future<void> load() async {
    if (_loaded) return;
    final db = await DatabaseHelper.instance.db;
    final rows = await db.query('water_usage', orderBy: 'date DESC, id DESC');

    _cache
      ..clear()
      ..addAll(rows.map(_fromRow));

    int maxId = 0;
    for (final u in _cache) {
      final n = int.tryParse(u.id.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
      if (n > maxId) maxId = n;
    }
    _nextId = maxId + 1;
    _loaded = true;
  }

  String nextId() => 'U${(_nextId++).toString().padLeft(2, '0')}';

  Future<void> add(WaterUsage u) async {
    final db = await DatabaseHelper.instance.db;
    await db.insert('water_usage', _toRow(u));
    _cache.insert(0, u);
  }

  Future<void> update(WaterUsage u) async {
    final db = await DatabaseHelper.instance.db;
    await db.update('water_usage', _toRow(u), where: 'id = ?', whereArgs: [u.id]);
    final i = _cache.indexWhere((r) => r.id == u.id);
    if (i != -1) _cache[i] = u;
  }

  Future<void> remove(String id) async {
    final db = await DatabaseHelper.instance.db;
    await db.delete('water_usage', where: 'id = ?', whereArgs: [id]);
    _cache.removeWhere((r) => r.id == id);
  }

  Future<void> seedIfEmpty() async {
    await load();
    if (_cache.isNotEmpty) return;

    final d1 = DateTime(2026, 12, 1);
    final d2 = DateTime(2026, 12, 2);
    final d3 = DateTime(2026, 12, 3);
    final batch = <WaterUsage>[];

    for (final m in [8, 6, 7, 5]) { batch.add(ShowerUsage(nextId(), d1, m, 'family')); }
    batch.add(LaundryUsage(nextId(), d1, 1, 'full load'));
    batch.add(KitchenUsage(nextId(), d1, 90, 'cooking'));
    batch.add(KitchenUsage(nextId(), d1, 70, 'dishes'));

    for (final m in [15, 12, 14, 10]) { batch.add(ShowerUsage(nextId(), d2, m, 'long')); }
    batch.add(LaundryUsage(nextId(), d2, 1, 'morning'));
    batch.add(LaundryUsage(nextId(), d2, 1, 'evening'));
    batch.add(GardenUsage(nextId(), d2, 40, 'watering lawn'));
    batch.add(KitchenUsage(nextId(), d2, 100, 'cooking'));
    batch.add(KitchenUsage(nextId(), d2, 80, 'dishes'));

    for (final m in [6, 7, 5]) { batch.add(ShowerUsage(nextId(), d3, m, 'shower')); }
    batch.add(LaundryUsage(nextId(), d3, 1, 'full load'));
    batch.add(GardenUsage(nextId(), d3, 20, 'plants'));
    batch.add(KitchenUsage(nextId(), d3, 110, 'cooking'));
    batch.add(KitchenUsage(nextId(), d3, 60, 'dishes'));

    final db = await DatabaseHelper.instance.db;
    final b = db.batch();
    for (final u in batch) { b.insert('water_usage', _toRow(u)); }
    await b.commit();

    _cache
      ..clear()
      ..addAll(batch.reversed);
  }

  Map<String, dynamic> _toRow(WaterUsage u) {
    final row = <String, dynamic>{ 'id': u.id, 'type': u.category, 'date': u.date.toIso8601String(), 'note': u.note };
    if (u is ShowerUsage) row['minutes'] = u.minutes;
    if (u is GardenUsage) row['minutes'] = u.minutes;
    if (u is LaundryUsage) row['loads'] = u.loads;
    if (u is KitchenUsage) row['measured_litres'] = u.measuredLitres;
    return row;
  }

  WaterUsage _fromRow(Map<String, dynamic> r) {
    final id = r['id'] as String;
    final date = DateTime.parse(r['date'] as String);
    final note = (r['note'] as String?) ?? '';
    switch (r['type'] as String) {
      case 'shower': return ShowerUsage(id, date, (r['minutes'] as int?) ?? 0, note);
      case 'laundry': return LaundryUsage(id, date, (r['loads'] as int?) ?? 1, note);
      case 'garden': return GardenUsage(id, date, (r['minutes'] as int?) ?? 0, note);
      case 'kitchen':
      default: return KitchenUsage(id, date, ((r['measured_litres'] as num?) ?? 0).toDouble(), note);
    }
  }

  // --- Data Exchange Method (JSON Export) ---
  List<Map<String, dynamic>> exportToJson() {
    return _cache.map((u) => {
      'id': u.id,
      'category': u.category,
      'litres': u.litres,
      'date': u.date.toIso8601String(),
      'note': u.note,
    }).toList();
  }
}