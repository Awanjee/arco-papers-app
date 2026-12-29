import 'dart:async';

import 'package:flutter/foundation.dart';

import '../services/dio_factory.dart';
import 'auth_provider.dart';

/// Asks the API whether the signed-in account is the owner.
///
/// Anything other than a clear "owner" answer counts as not the owner.
class RoleProvider extends ChangeNotifier {
  String? _userId;
  bool _isOwner = false;
  int _attempt = 0;
  Timer? _retry;
  bool _disposed = false;

  bool get isOwner => _isOwner;

  void update(AuthProvider auth) {
    final userId = auth.userId;
    if (userId == _userId) return;
    _userId = userId;
    _isOwner = false;
    _attempt = 0;
    _retry?.cancel();
    if (userId != null) _load(auth, userId);
  }

  Future<void> _load(AuthProvider auth, String userId) async {
    try {
      final dio = createAuthenticatedDio(() => auth.accessToken);
      final response = await dio.get<Map<String, dynamic>>('/me');
      if (_disposed || userId != _userId) return;
      final data = response.data;
      _isOwner = data?['role'] == 'owner' && data?['user_id'] == userId;
      notifyListeners();
    } catch (_) {
      if (_disposed || userId != _userId || _attempt >= 3) return;
      _attempt++;
      _retry = Timer(
        Duration(seconds: 5 * _attempt),
        () => _load(auth, userId),
      );
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _retry?.cancel();
    super.dispose();
  }
}
