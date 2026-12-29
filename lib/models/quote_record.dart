/// A quote request that has been sent, as returned by the API.
library;

enum QuoteStatus {
  waiting('new', customerLabel: 'Waiting for prices', ownerLabel: 'New'),
  priced('priced', customerLabel: 'Prices ready', ownerLabel: 'Priced'),
  accepted('accepted', customerLabel: 'Ordered', ownerLabel: 'Ordered'),
  declined('declined', customerLabel: 'Declined', ownerLabel: 'Declined'),
  closed('closed', customerLabel: 'Closed', ownerLabel: 'Closed');

  const QuoteStatus(
    this.apiValue, {
    required this.customerLabel,
    required this.ownerLabel,
  });

  final String apiValue;
  final String customerLabel;
  final String ownerLabel;

  static QuoteStatus parse(String value) =>
      values.firstWhere((s) => s.apiValue == value, orElse: () => closed);
}

class QuoteRecordItem {
  /// Only present for the owner.
  final String? id;

  /// Null when the product has been removed from the catalogue.
  final String? productId;
  final String productName;
  final String unit;
  final int quantity;
  final String spec;
  final double? unitPrice;
  final double? lineTotal;

  const QuoteRecordItem({
    this.id,
    this.productId,
    required this.productName,
    required this.unit,
    required this.quantity,
    this.spec = '',
    this.unitPrice,
    this.lineTotal,
  });

  /// "per ream", whether the catalogue says "ream" or "per ream".
  String get perUnit => unit.startsWith('per ') ? unit : 'per $unit';

  factory QuoteRecordItem.fromJson(Map<String, dynamic> json) =>
      QuoteRecordItem(
        id: json['id'] as String?,
        productId: json['product_id'] as String?,
        productName: json['product_name'] as String,
        unit: json['unit'] as String,
        quantity: json['quantity'] as int,
        spec: json['spec'] as String? ?? '',
        unitPrice: (json['unit_price'] as num?)?.toDouble(),
        lineTotal: (json['line_total'] as num?)?.toDouble(),
      );
}

class QuoteRecord {
  final String id;
  final String reference;
  final QuoteStatus status;
  final String createdAt;
  final String notes;
  final String ownerNote;

  /// Which set of prices this is. Kept as the API's exact text, because it is
  /// sent back when accepting.
  final String? pricedAt;
  final double? total;
  final List<QuoteRecordItem> items;

  const QuoteRecord({
    required this.id,
    required this.reference,
    required this.status,
    required this.createdAt,
    this.notes = '',
    this.ownerNote = '',
    this.pricedAt,
    this.total,
    required this.items,
  });

  QuoteRecord.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      reference = json['reference'] as String,
      status = QuoteStatus.parse(json['status'] as String),
      createdAt = json['created_at'] as String,
      notes = json['notes'] as String? ?? '',
      ownerNote = json['owner_note'] as String? ?? '',
      pricedAt = json['priced_at'] as String?,
      total = (json['total'] as num?)?.toDouble(),
      items = [
        for (final i in json['items'] as List<dynamic>)
          QuoteRecordItem.fromJson(i as Map<String, dynamic>),
      ];
}

/// The owner's view, with contact details.
class InboxQuote extends QuoteRecord {
  final String name;
  final String company;
  final String phone;
  final String email;

  /// False when it was sent by a guest, who cannot see prices in the app.
  final bool hasAccount;

  InboxQuote.fromJson(super.json)
    : name = json['name'] as String,
      company = json['company'] as String,
      phone = json['phone'] as String,
      email = json['email'] as String,
      hasAccount = json['has_account'] as bool,
      super.fromJson();

  bool get isOpen =>
      status == QuoteStatus.waiting || status == QuoteStatus.priced;
}
