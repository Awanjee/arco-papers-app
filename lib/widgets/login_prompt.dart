import 'package:flutter/material.dart';

import '../screens/auth/login_screen.dart';
import '../theme/app_theme.dart';
import '../theme/arco_components.dart';

/// Shown in place of a customer section when nobody is signed in.
class LoginPrompt extends StatelessWidget {
  const LoginPrompt({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.s8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.lock_outline,
                size: 40,
                color: AppColorsResolver.text3(context),
              ),
              const SizedBox(height: AppSpacing.s4),
              Text(
                message,
                textAlign: TextAlign.center,
                style: AppText.bodyFor(context),
              ),
              const SizedBox(height: AppSpacing.s5),
              ArcoButton(
                label: 'Log in or create account',
                onPressed: () => LoginScreen.open(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
