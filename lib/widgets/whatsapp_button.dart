import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../providers/catalogue_provider.dart';
import '../theme/arco_components.dart';

/// Opens a WhatsApp chat with sales. Takes no space when the API gives no
/// number. The number is never stored in this repo.
class WhatsAppButton extends StatelessWidget {
  const WhatsAppButton({
    super.key,
    required this.message,
    this.label = 'Ask on WhatsApp',
    this.variant = ArcoButtonVariant.secondary,
    this.size = ArcoButtonSize.md,
    this.expand = false,
    this.padding = EdgeInsets.zero,
  });

  final String message;
  final String label;
  final ArcoButtonVariant variant;
  final ArcoButtonSize size;
  final bool expand;

  /// Space around the button, dropped along with it when hidden.
  final EdgeInsets padding;

  static Uri link(String number, String message) =>
      Uri.parse('https://wa.me/$number?text=${Uri.encodeComponent(message)}');

  @override
  Widget build(BuildContext context) {
    final number = context.select((CatalogueProvider c) => c.whatsAppNumber);
    if (number == null) return const SizedBox.shrink();
    return Padding(
      padding: padding,
      child: ArcoButton(
        label: label,
        icon: Icons.chat_outlined,
        variant: variant,
        size: size,
        expand: expand,
        onPressed: () => launchUrl(
          link(number, message),
          mode: LaunchMode.externalApplication,
        ),
      ),
    );
  }
}
