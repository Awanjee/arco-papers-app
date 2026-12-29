/// One line of the visitor's quote list. Deliberately has no price.
class QuoteListItem {
  /// Same limit as the API.
  static const maxSpecLength = 300;

  final String productId;
  final String productName;
  final String unit;
  final int quantity;

  /// Free text: printing, colour, size changes and so on.
  final String spec;

  const QuoteListItem({
    required this.productId,
    required this.productName,
    required this.unit,
    required this.quantity,
    this.spec = '',
  });

  QuoteListItem copyWith({int? quantity, String? spec}) => QuoteListItem(
    productId: productId,
    productName: productName,
    unit: unit,
    quantity: quantity ?? this.quantity,
    spec: spec ?? this.spec,
  );

  /// Matches the API's QuoteItemIn.
  Map<String, dynamic> toJson() => {
    'product_id': productId,
    'quantity': quantity,
    'spec': spec,
  };
}
