class Household {
  final int? id;
  final String name;
  final int members;
  final double dailyLimitPerPerson;

  const Household({
    this.id,
    required this.name,
    required this.members,
    required this.dailyLimitPerPerson,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'members': members,
    'daily_limit_per_person': dailyLimitPerPerson,
  };

  factory Household.fromMap(Map<String, dynamic> m) => Household(
    id: m['id'] as int?,
    name: m['name'] as String,
    members: m['members'] as int,
    dailyLimitPerPerson: (m['daily_limit_per_person'] as num).toDouble(),
  );
}