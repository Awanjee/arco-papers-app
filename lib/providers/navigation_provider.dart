import 'package:flutter/foundation.dart';

import '../shell/app_section.dart';

/// Current section of the shell. Any screen can move the user with
/// `context.read<NavigationProvider>().go(AppSection.quoteList)`.
class NavigationProvider extends ChangeNotifier {
  AppSection _section = AppSection.home;

  AppSection get section => _section;

  void go(AppSection section) {
    if (section == _section) return;
    _section = section;
    notifyListeners();
  }
}
