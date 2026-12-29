import 'package:dio/dio.dart';

import '../models/quote_record.dart';

/// The signed-in customer's own quote requests.
class MyQuotesService {
  MyQuotesService(this._dio);

  final Dio _dio;

  Future<List<QuoteRecord>> list() async {
    final response = await _dio.get<List<dynamic>>('/my/quote-requests');
    return [
      for (final row in response.data!)
        QuoteRecord.fromJson(row as Map<String, dynamic>),
    ];
  }

  /// Attaches a request sent as a guest to this account. False if the token
  /// matches nothing, for example because it was already used.
  Future<bool> claim(String token) async {
    try {
      await _dio.post<void>('/my/quote-requests/claim', data: {'token': token});
      return true;
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return false;
      rethrow;
    }
  }

  Future<void> accept(QuoteRecord quote) => _decide(quote, 'accept');

  Future<void> decline(QuoteRecord quote) => _decide(quote, 'decline');

  Future<void> _decide(QuoteRecord quote, String action) => _dio.post<void>(
    '/my/quote-requests/${quote.id}/$action',
    data: {'priced_at': quote.pricedAt},
  );
}

/// Every customer's quote requests. The API refuses anyone but the owner.
class QuoteInboxService {
  QuoteInboxService(this._dio);

  final Dio _dio;

  Future<List<InboxQuote>> list({QuoteStatus? status}) async {
    final response = await _dio.get<List<dynamic>>(
      '/admin/quote-requests',
      queryParameters: {if (status != null) 'status': status.apiValue},
    );
    return [
      for (final row in response.data!)
        InboxQuote.fromJson(row as Map<String, dynamic>),
    ];
  }

  Future<InboxQuote> get(String id) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/admin/quote-requests/$id',
    );
    return InboxQuote.fromJson(response.data!);
  }

  /// [prices] maps item id to a plain decimal such as "12.50". Kept as text so
  /// that no digit is lost on the way.
  Future<InboxQuote> sendPrices(
    String id, {
    required Map<String, String> prices,
    String note = '',
  }) async {
    final response = await _dio.put<Map<String, dynamic>>(
      '/admin/quote-requests/$id/prices',
      data: {
        'items': [
          for (final e in prices.entries)
            {'item_id': e.key, 'unit_price': e.value},
        ],
        'owner_note': note,
      },
    );
    return InboxQuote.fromJson(response.data!);
  }

  Future<InboxQuote> close(String id) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/admin/quote-requests/$id/close',
    );
    return InboxQuote.fromJson(response.data!);
  }
}

/// A sentence to show the user for a failed call.
String describeQuoteError(Object error) {
  if (error is! DioException) return 'Something went wrong. Please try again.';
  final response = error.response;
  if (response == null) {
    return 'No answer from the server. Check your connection and try again.';
  }
  if (response.statusCode == 401) {
    return 'Your session has expired. Log out and log in again.';
  }
  final data = response.data;
  if (response.statusCode == 409 && data is Map && data['detail'] is String) {
    return data['detail'] as String;
  }
  return 'Something went wrong. Please try again.';
}
