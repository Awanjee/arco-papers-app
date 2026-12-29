import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/catalogue_provider.dart';
import '../../providers/navigation_provider.dart';
import '../../shell/app_section.dart';
import '../../theme/app_theme.dart';
import '../../theme/arco_components.dart';
import '../../widgets/product_image.dart';
import '../../widgets/public_page.dart';

/// Home page. States only facts the business has confirmed.
class LandingScreen extends StatelessWidget {
  const LandingScreen({super.key});

  // Names match the catalogue's categories.
  static const _categories = [
    ('Envelopes', 'C4, C5 and DL, plain or with your printing.'),
    ('Paper', 'A4 reams for everyday printing and official documents.'),
    ('File Carriers', 'Standard and heavy duty, for offices and records.'),
  ];

  static const _steps = [
    ('Pick your products', 'Add what you need, with quantities and sizes.'),
    ('Send your list', 'Tell us who you are. No account needed.'),
    ('Get your price', 'Our sales team reviews the list and replies.'),
  ];

  @override
  Widget build(BuildContext context) {
    final wide = PublicPage.isWide(context);
    return PublicPage(
      children: [
        const _Hero(),
        const SizedBox(height: AppSpacing.s10),
        Text('What we make', style: AppText.h2For(context)),
        const SizedBox(height: AppSpacing.s4),
        EqualColumns(
          columns: wide ? 3 : 1,
          children: [
            for (final (name, text) in _categories)
              _CategoryTile(name: name, text: text),
          ],
        ),
        const SizedBox(height: AppSpacing.s10),
        Text('How it works', style: AppText.h2For(context)),
        const SizedBox(height: AppSpacing.s4),
        EqualColumns(
          columns: wide ? 3 : 1,
          children: [
            for (final (i, (title, text)) in _steps.indexed)
              ArcoCard(
                child: _IconText(
                  leading: Text(
                    '${i + 1}',
                    style: AppText.h2For(
                      context,
                    ).copyWith(color: AppColorsResolver.link(context)),
                  ),
                  title: title,
                  text: text,
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.s10),
        ArcoPanel(
          child: EqualColumns(
            columns: wide ? 3 : 1,
            gap: AppSpacing.s5,
            children: [
              for (final (icon, title, text) in const [
                (
                  Icons.print_outlined,
                  'Custom printing',
                  'Available on envelopes.',
                ),
                (
                  Icons.local_shipping_outlined,
                  'Delivery',
                  'Across Pakistan for bulk orders.',
                ),
                (
                  Icons.account_balance_outlined,
                  'Payment',
                  'Business bank transfer accepted.',
                ),
              ])
                _IconText(
                  leading: Icon(icon, color: AppColorsResolver.link(context)),
                  title: title,
                  text: text,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

void _openCatalogue(BuildContext context, [String? category]) {
  context.read<CatalogueProvider>().resetFilters(category: category);
  context.read<NavigationProvider>().go(AppSection.catalogue);
}

class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) {
    final wide = PublicPage.isWide(context);
    final light = AppColorsResolver.isLight(context);
    final ink = light ? AppColorsLight.featureInk : AppColors.text1;
    final sub = light ? AppColorsLight.featureSub : AppColors.text2;

    final text = Padding(
      padding: EdgeInsets.all(wide ? AppSpacing.s12 : AppSpacing.s6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Islamabad, Rawalpindi and Lahore',
            style: AppText.eyebrow.copyWith(color: sub),
          ),
          const SizedBox(height: AppSpacing.s3),
          Text(
            'Envelopes, paper and file carriers for your organisation',
            style: (wide ? AppText.display : AppText.h1).copyWith(color: ink),
          ),
          const SizedBox(height: AppSpacing.s4),
          Text(
            'We are a family paper manufacturer in Islamabad, supplying '
            'hospitals, universities and offices. Send us your list and our '
            'sales team will reply with a price.',
            style: AppText.bodyLg.copyWith(color: sub),
          ),
          const SizedBox(height: AppSpacing.s6),
          Wrap(
            spacing: AppSpacing.s3,
            runSpacing: AppSpacing.s3,
            children: [
              ArcoButton(
                label: 'Browse catalogue',
                size: ArcoButtonSize.lg,
                onPressed: () => _openCatalogue(context),
              ),
              ArcoButton(
                label: 'Request a quote',
                variant: ArcoButtonVariant.secondary,
                size: ArcoButtonSize.lg,
                onPressed: () =>
                    context.read<NavigationProvider>().go(AppSection.quoteList),
              ),
            ],
          ),
        ],
      ),
    );

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: light ? AppColorsLight.feature : AppColors.surface2,
        borderRadius: AppRadius.rXl,
      ),
      child: wide
          // The text decides the height and the image fills what it gets.
          ? Stack(
              children: [
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 420),
                        alignment: Alignment.centerLeft,
                        child: text,
                      ),
                    ),
                    const Spacer(flex: 2),
                  ],
                ),
                const Positioned.fill(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Spacer(flex: 3),
                      Expanded(
                        flex: 2,
                        child: ProductImage(category: 'Envelopes'),
                      ),
                    ],
                  ),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                text,
                const ProductImage(category: 'Envelopes', height: 180),
              ],
            ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({required this.name, required this.text});

  final String name;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: AppDecorations.card(context),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _openCatalogue(context, name),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ProductImage(category: name, height: 150),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.s4),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name, style: AppText.h3For(context)),
                          const SizedBox(height: AppSpacing.s1),
                          Text(text, style: AppText.smallFor(context)),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.arrow_forward,
                      size: 18,
                      color: AppColorsResolver.link(context),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IconText extends StatelessWidget {
  const _IconText({
    required this.leading,
    required this.title,
    required this.text,
  });

  final Widget leading;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 28, child: leading),
        const SizedBox(width: AppSpacing.s3),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppText.bodyFor(
                  context,
                ).copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: AppSpacing.s1),
              Text(text, style: AppText.smallFor(context)),
            ],
          ),
        ),
      ],
    );
  }
}
