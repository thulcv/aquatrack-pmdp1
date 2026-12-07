abstract class WaterUsage {
  final String id;
  final DateTime date;
  final String note;
  const WaterUsage(this.id, this.date, this.note);

  String get category;
  double get litres;
  String get activity;
}

class ShowerUsage extends WaterUsage {
  final int minutes;
  const ShowerUsage(super.id, super.date, this.minutes, [super.note = '']);
  @override
  String get category => 'shower';
  @override
  double get litres => minutes * 9.0;
  @override
  String get activity => 'Shower ($minutes min)';
}

class LaundryUsage extends WaterUsage {
  final int loads;
  const LaundryUsage(super.id, super.date, this.loads, [super.note = '']);
  @override
  String get category => 'laundry';
  @override
  double get litres => loads * 60.0;
  @override
  String get activity => 'Laundry ($loads load${loads == 1 ? '' : 's'})';
}

class GardenUsage extends WaterUsage {
  final int minutes;
  const GardenUsage(super.id, super.date, this.minutes, [super.note = '']);
  @override
  String get category => 'garden';
  @override
  double get litres => minutes * 15.0;
  @override
  String get activity => 'Garden ($minutes min)';
}

class KitchenUsage extends WaterUsage {
  final double measuredLitres;
  const KitchenUsage(super.id, super.date, this.measuredLitres,
      [super.note = '']);
  @override
  String get category => 'kitchen';
  @override
  double get litres => measuredLitres;
  @override
  String get activity => 'Kitchen (${measuredLitres.toStringAsFixed(0)} L)';
}