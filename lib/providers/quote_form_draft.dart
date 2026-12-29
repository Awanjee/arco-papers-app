import 'package:flutter/widgets.dart';

import '../services/quote_request_service.dart';
import 'quote_list_provider.dart';

/// Contact details typed into the quote form. Kept above the shell so going
/// back to the catalogue, or logging in, does not lose them.
class QuoteFormDraft {
  final name = TextEditingController();
  final company = TextEditingController();
  final phone = TextEditingController();
  final email = TextEditingController();
  final notes = TextEditingController();

  /// Last request sent, shown until a new list is started.
  QuoteSubmitted? submitted;

  String? _userId;
  String? _sourceRequestId;

  /// Call when the form opens.
  void prepare({
    required String? userId,
    required String? userEmail,
    required QuoteListProvider list,
  }) {
    // A guest who logs in keeps the draft; the next person does not get it.
    if (_userId != null && _userId != userId) _clear();
    _userId = userId;
    if (email.text.isEmpty) email.text = userEmail ?? '';
    if (list.sourceRequestId != _sourceRequestId) {
      _sourceRequestId = list.sourceRequestId;
      if (_sourceRequestId != null) notes.text = list.notes;
    }
  }

  /// Contact details stay for a possible next request.
  void sent(QuoteSubmitted result) {
    submitted = result;
    _sourceRequestId = null;
    notes.clear();
  }

  void _clear() {
    for (final c in [name, company, phone, email, notes]) {
      c.clear();
    }
    submitted = null;
    _sourceRequestId = null;
  }

  void dispose() {
    for (final c in [name, company, phone, email, notes]) {
      c.dispose();
    }
  }
}
