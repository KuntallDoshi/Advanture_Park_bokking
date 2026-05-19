class Activity {
  final String id;
  final String name;
  final double price;
  final String type;
  final List<Activity> includes;

  // 🟢 CHANGED: Replaced 'bool selected' with 'int quantity'
  int quantity;

  Activity({
    required this.id,
    required this.name,
    required this.price,
    required this.type,
    required this.includes,
    this.quantity = 0, // Defaults to 0
  });

  factory Activity.fromJson(Map<String, dynamic> json) {
    return Activity(
      id: json['_id'] ?? '',
      name: json['activityName'] ?? 'Unknown',
      price: (json['price'] ?? 0).toDouble(),
      type: json['type'] ?? 'activity',
      includes: (json['includes'] as List<dynamic>? ?? [])
          .map((e) => Activity.fromJson(e))
          .toList(),
    );
  }
}
