import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/navigation_provider.dart';
import '../../shell/app_section.dart';
import '../../theme/app_theme.dart';
import '../../theme/arco_components.dart';
import '../../widgets/public_page.dart';
import '../../widgets/whatsapp_button.dart';

/// About and contact. States only facts the business has confirmed.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const _facts = [
    ('What we make', 'Envelopes, paper and file carriers.'),
    ('Where we work', 'Islamabad, Rawalpindi and Lahore.'),
    ('Custom printing', 'Available on envelopes.'),
    ('Delivery', 'Across Pakistan for bulk orders.'),
    ('Payment', 'Business bank transfer accepted.'),
  ];

  @override
  Widget build(BuildContext context) {
    return PublicPage(
      maxWidth: 760,
      children: [
        const SizedBox(height: AppSpacing.s4),
        const ArcoSectionHead(
          title: 'About Arco Papers',
          subtitle:
              'We are a family paper manufacturer in Islamabad, Pakistan. We '
              'supply organisations such as hospitals and universities.',
        ),
        const SizedBox(height: AppSpacing.s6),
        ArcoCard(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4),
          child: Column(
            children: [
              for (final (i, (title, text)) in _facts.indexed) ...[
                if (i > 0) const ArcoDivider(),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.s4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 130,
                        child: Text(title, style: AppText.labelFor(context)),
                      ),
                      Expanded(
                        child: Text(text, style: AppText.bodyFor(context)),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.s8),
        Text('Contact us', style: AppText.h2For(context)),
        const SizedBox(height: AppSpacing.s2),
        Text(
          'Send us your list and our sales team will review it and reply with '
          'a price. Prices depend on quantity, so we do not publish them.',
          style: AppText.bodyFor(
            context,
          ).copyWith(color: AppColorsResolver.text2(context)),
        ),
        const SizedBox(height: AppSpacing.s5),
        Wrap(
          spacing: AppSpacing.s3,
          runSpacing: AppSpacing.s3,
          children: [
            ArcoButton(
              label: 'Request a quote',
              onPressed: () =>
                  context.read<NavigationProvider>().go(AppSection.quoteList),
            ),
            const WhatsAppButton(
              message: 'Hello Arco Papers, I have a question.',
            ),
          ],
        ),
      ],
    );
  }
}
