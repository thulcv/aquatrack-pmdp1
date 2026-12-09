// OOP hierarchy: abstract WaterUsage with 4 subclasses (polymorphic `litres`).
abstract class WaterUsage {
  final int? id;
  final int householdId;
  final DateTime date;
  final String note;

  const WaterUsage({
    this.id,
    required this.householdId,
    required this.date,
    this.note = '',
  });

  String get category;
  String get unit;
  double get quantity; // minutes, loads or litres
  double get litres; // each subclass calculates its own volume

  /// Display name used by cards and the report, e.g. "Shower - 8 minutes"
  String get activity {
    final name = category[0].toUpperCase() + category.substring(1);
    final q = quantity == quantity.roundToDouble()
        ? quantity.toInt().toString()
        : quantity.toStringAsFixed(1);
    return '$name - $q $unit';
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'household_id': householdId,
    'category': category,
    'quantity': quantity,
    'litres': litres,
    'date': date.toIso8601String(),
    'note': note,
  };

  factory WaterUsage.fromMap(Map<String, dynamic> m) => WaterUsage.build(
    category: m['category'] as String,
    quantity: (m['quantity'] as num).toDouble(),
    id: m['id'] as int?,
    householdId: m['household_id'] as int,
    date: DateTime.parse(m['date'] as String),
    note: (m['note'] as String?) ?? '',
  );

  /// Picks the right subclass from the category.
  static WaterUsage build({
    required String category,
    required double quantity,
    int? id,
    required int householdId,
    required DateTime date,
    String note = '',
  }) {
    switch (category) {
      case 'shower':
        return ShowerUsage(id: id, householdId: householdId, date: date, note: note, minutes: quantity);
      case 'laundry':
        return LaundryUsage(id: id, householdId: householdId, date: date, note: note, loads: quantity);
      case 'garden':
        return GardenUsage(id: id, householdId: householdId, date: date, note: note, minutes: quantity);
      case 'kitchen':
        return KitchenUsage(id: id, householdId: householdId, date: date, note: note, measuredLitres: quantity);
      default:
        throw ArgumentError('Unknown category: $category');
    }
  }
}

class ShowerUsage extends WaterUsage {
  final double minutes;
  static const double flowRate = 9.0; // L/min
  const ShowerUsage({super.id, required super.householdId, required super.date, super.note, required this.minutes});
  @override
  String get category => 'shower';
  @override
  String get unit => 'minutes';
  @override
  double get quantity => minutes;
  @override
  double get litres => minutes * flowRate;
}

class LaundryUsage extends WaterUsage {
  final double loads;
  static const double litresPerLoad = 60.0;
  const LaundryUsage({super.id, required super.householdId, required super.date, super.note, required this.loads});
  @override
  String get category => 'laundry';
  @override
  String get unit => 'loads';
  @override
  double get quantity => loads;
  @override
  double get litres => loads * litresPerLoad;
}

class GardenUsage extends WaterUsage {
  final double minutes;
  static const double hoseRate = 15.0; // L/min
  const GardenUsage({super.id, required super.householdId, required super.date, super.note, required this.minutes});
  @override
  String get category => 'garden';
  @override
  String get unit => 'minutes';
  @override
  double get quantity => minutes;
  @override
  double get litres => minutes * hoseRate;
}

class KitchenUsage extends WaterUsage {
  final double measuredLitres;
  const KitchenUsage({super.id, required super.householdId, required super.date, super.note, required this.measuredLitres});
  @override
  String get category => 'kitchen';
  @override
  String get unit => 'litres';
  @override
  double get quantity => measuredLitres;
  @override
  double get litres => measuredLitres;
}