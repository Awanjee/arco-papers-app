import 'package:flutter/foundation.dart';

import '../models/quote_list_item.dart';

/// The quote list a visitor is building, shared by the catalogue, the quote
/// list page and "request this again" in the customer area.
class QuoteListProvider extends ChangeNotifier {
  final List<QuoteListItem> _items = [];
  String? _sourceRequestId;
  String _notes = '';

  /// Claim tokens of requests sent as a guest in this visit. The customer area
  /// attaches them to the account after login, then removes them.
  final List<String> guestClaimTokens = [];

  List<QuoteListItem> get items => List.unmodifiable(_items);
  int get count => _items.length;
  bool get isEmpty => _items.isEmpty;

  /// Set when the list was loaded from an earlier request.
  String? get sourceRequestId => _sourceRequestId;
  String get notes => _notes;

  /// Same product and spec adds to the existing line.
  void add(QuoteListItem item) {
    final i = _items.indexWhere(
      (e) => e.productId == item.productId && e.spec == item.spec,
    );
    if (i >= 0) {
      _items[i] = _items[i].copyWith(
        quantity: _items[i].quantity + item.quantity,
      );
    } else {
      _items.add(item);
    }
    notifyListeners();
  }

  void updateAt(int index, {int? quantity, String? spec}) {
    _items[index] = _items[index].copyWith(quantity: quantity, spec: spec);
    notifyListeners();
  }

  void removeAt(int index) {
    _items.removeAt(index);
    if (_items.isEmpty) _sourceRequestId = null;
    notifyListeners();
  }

  /// Replaces the list with an earlier request, ready to edit and resend.
  void loadFrom({
    required String requestId,
    required List<QuoteListItem> items,
    String notes = '',
  }) {
    _items
      ..clear()
      ..addAll(items);
    _sourceRequestId = requestId;
    _notes = notes;
    notifyListeners();
  }

  void clear() {
    _items.clear();
    _sourceRequestId = null;
    _notes = '';
    notifyListeners();
  }
}
