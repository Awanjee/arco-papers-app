import 'package:dio/dio.dart';

import '../models/quote_list_item.dart';
import 'dio_factory.dart';

class QuoteSubmitted {
  const QuoteSubmitted({required this.reference, this.claimToken});

  final String reference;

  /// Guests only: attaches the request to an account opened later.
  final String? claimToken;
}

/// A failed submit, with a message fit for the visitor.
class QuoteSubmitException implements Exception {
  const QuoteSubmitException(
    this.message, {
    this.unknownProductIds = const [],
    this.sessionExpired = false,
  });

  final String message;
  final List<String> unknownProductIds;
  final bool sessionExpired;

  @override
  String toString() => message;
}

class QuoteRequestService {
  QuoteRequestService({String? Function()? accessTokenProvider, Dio? dio})
    : _dio = dio ?? createAuthenticatedDio(accessTokenProvider);

  final Dio _dio;

  Future<QuoteSubmitted> submit({
    required String name,
    required String company,
    required String phone,
    required String email,
    required String notes,
    required List<QuoteListItem> items,
    String? sourceRequestId,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/quote-requests',
        data: {
          'name': name,
          'company': company,
          'phone': phone,
          'email': email,
          'notes': notes,
          'items': [for (final i in items) i.toJson()],
          'source_request_id': ?sourceRequestId,
        },
      );
      return QuoteSubmitted(
        reference: response.data!['reference'] as String,
        claimToken: response.data!['claim_token'] as String?,
      );
    } on DioException catch (e) {
      throw _toSubmitException(e);
    }
  }

  static QuoteSubmitException _toSubmitException(DioException e) {
    final status = e.response?.statusCode;
    final body = e.response?.data;
    final detail = body is Map ? body['detail'] : null;
    if (status == 401) {
      return const QuoteSubmitException(
        'Your login has expired. Log in again to send this request. '
        'Your list is kept.',
        sessionExpired: true,
      );
    }
    if (status == 422) {
      if (detail is Map && detail['unknown_product_ids'] is List) {
        return QuoteSubmitException(
          'Some products are no longer in the catalogue. Remove them and '
          'send again.',
          unknownProductIds: List<String>.from(
            detail['unknown_product_ids'] as List,
          ),
        );
      }
      return const QuoteSubmitException(
        'Some details were not accepted. Check your contact details and '
        'quantities, then send again.',
      );
    }
    if (detail is String && (status == 429 || status == 503)) {
      return QuoteSubmitException(detail);
    }
    return const QuoteSubmitException(
      'We could not send your request. Check your connection and try again. '
      'Your list is kept.',
    );
  }
}
