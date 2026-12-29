import 'package:dio/dio.dart';

import '../models/product.dart';
import 'dio_factory.dart';

/// Public catalogue and site settings. No login needed.
class CatalogueService {
  CatalogueService([Dio? dio]) : _dio = dio ?? createAuthenticatedDio(null);

  final Dio _dio;

  Future<List<Product>> fetchProducts() async {
    final response = await _dio.get<List<dynamic>>('/catalogue');
    return [
      for (final p in response.data!)
        Product.fromJson(p as Map<String, dynamic>),
    ];
  }

  /// Digits for a wa.me link, or null when there is no number to show.
  Future<String?> fetchWhatsAppNumber() async {
    final response = await _dio.get<Map<String, dynamic>>('/public/config');
    final number = response.data?['sales_whatsapp'];
    return number is String && RegExp(r'^\d{10,15}$').hasMatch(number)
        ? number
        : null;
  }
}
