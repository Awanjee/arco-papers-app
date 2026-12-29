import 'package:flutter/foundation.dart';

import '../models/product.dart';
import '../services/catalogue_service.dart';

/// Catalogue data, the visitor's current filters and the sales WhatsApp
/// number. Lives above the shell so switching sections keeps all three.
class CatalogueProvider extends ChangeNotifier {
  CatalogueProvider([CatalogueService? service])
    : _service = service ?? CatalogueService();

  /// Specs offered as filters, in this order.
  static const filterKeys = ['size', 'gsm'];

  final CatalogueService _service;
  bool _disposed = false;

  List<Product>? _products;
  bool _loading = false;
  String? _whatsAppNumber;

  String _search = '';
  String? _category;
  final Map<String, String> _specs = {};

  /// Null until loaded.
  List<Product>? get products => _products;
  bool get isLoading => _loading;
  String? get whatsAppNumber => _whatsAppNumber;
  String get search => _search;

  /// Null means all categories.
  String? get category => categories.contains(_category) ? _category : null;

  Future<void> load() async {
    if (_loading) return;
    _loading = true;
    notifyListeners();
    if (_whatsAppNumber == null) _loadWhatsAppNumber();
    try {
      _products = await _service.fetchProducts();
    } catch (e) {
      debugPrint('Catalogue failed to load: $e');
    }
    _loading = false;
    _notify();
  }

  Future<void> _loadWhatsAppNumber() async {
    try {
      _whatsAppNumber = await _service.fetchWhatsAppNumber();
      _notify();
    } catch (e) {
      debugPrint('Site settings failed to load: $e');
    }
  }

  Product? productById(String id) {
    for (final p in _products ?? const <Product>[]) {
      if (p.id == id) return p;
    }
    return null;
  }

  List<String> get categories =>
      {for (final p in _products ?? const <Product>[]) p.category}.toList()
        ..sort();

  Iterable<Product> get _inCategory => (_products ?? const <Product>[]).where(
    (p) => category == null || p.category == category,
  );

  /// Values to choose from within the current category.
  List<String> specOptions(String key) =>
      {for (final p in _inCategory) ?p.specs[key]}.toList()..sort((a, b) {
        final x = num.tryParse(a), y = num.tryParse(b);
        return x != null && y != null ? x.compareTo(y) : a.compareTo(b);
      });

  /// The chosen value, ignored where the current category does not have it.
  String? specFilter(String key) =>
      specOptions(key).contains(_specs[key]) ? _specs[key] : null;

  List<Product> get filtered {
    final words = _search.toLowerCase().split(RegExp(r'\s+'));
    final specs = {for (final k in filterKeys) k: specFilter(k)};
    return _inCategory.where((p) {
      if (specs.entries.any(
        (e) => e.value != null && p.specs[e.key] != e.value,
      )) {
        return false;
      }
      final text = [
        p.name,
        p.category,
        p.description,
        ...p.specs.values,
      ].join(' ').toLowerCase();
      return words.every(text.contains);
    }).toList();
  }

  void setSearch(String value) {
    _search = value.trim();
    notifyListeners();
  }

  void setCategory(String? value) {
    _category = value;
    notifyListeners();
  }

  /// Choosing the current value again removes the filter.
  void toggleSpec(String key, String value) {
    specFilter(key) == value ? _specs.remove(key) : _specs[key] = value;
    notifyListeners();
  }

  /// Shows one category (or everything) with no other filter.
  void resetFilters({String? category}) {
    _search = '';
    _specs.clear();
    _category = category;
    notifyListeners();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
