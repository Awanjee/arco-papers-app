/// A catalogue product as the API's GET /catalogue returns it.
/// Deliberately has no price: only the sales team quotes one.
class Product {
  final String id;
  final String name;
  final String category;
  final String description;

  /// For example "per envelope".
  final String unit;
  final int minOrder;

  /// For example {"size": "A4", "gsm": "80"}.
  final Map<String, String> specs;

  const Product({
    required this.id,
    required this.name,
    required this.category,
    required this.unit,
    required this.minOrder,
    this.description = '',
    this.specs = const {},
  });

  factory Product.fromJson(Map<String, dynamic> json) => Product(
    id: json['id'] as String,
    name: json['name'] as String,
    category: json['category'] as String,
    description: json['description'] as String? ?? '',
    unit: json['unit'] as String,
    minOrder: json['min_order'] as int,
    specs: {
      for (final e in (json['specs'] as Map<String, dynamic>? ?? {}).entries)
        e.key: '${e.value}',
    },
  );
}
