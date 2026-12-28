import 'package:flutter/material.dart';
import 'package:arcopapers_app/screens/quote_screen.dart';

import '../data/products_data.dart';
import '../models/product.dart';
import '../theme/app_theme.dart';
import '../theme/arco_components.dart';

class CatalogueScreen extends StatefulWidget {
  const CatalogueScreen({super.key});

  @override
  State<CatalogueScreen> createState() => _CatalogueScreenState();
}

class _CatalogueScreenState extends State<CatalogueScreen> {
  String _selectedCategory = 'All';

  List<String> get _categories => ['All', ...productsByCategory.keys];

  List<Product> get _filteredProducts {
    if (_selectedCategory == 'All') return catalogueProducts;
    return productsByCategory[_selectedCategory] ?? [];
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 44,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4),
            itemCount: _categories.length,
            separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.s2),
            itemBuilder: (context, index) {
              final cat = _categories[index];
              return ArcoChip(
                label: cat,
                selected: cat == _selectedCategory,
                onTap: () => setState(() => _selectedCategory = cat),
              );
            },
          ),
        ),
        const SizedBox(height: AppSpacing.s3),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.s4,
              0,
              AppSpacing.s4,
              AppSpacing.s4,
            ),
            itemCount: _filteredProducts.length,
            itemBuilder: (context, index) =>
                _ProductCard(product: _filteredProducts[index]),
          ),
        ),
      ],
    );
  }
}

class _ProductCard extends StatelessWidget {
  final Product product;

  const _ProductCard({required this.product});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s4),
      child: ArcoCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: AppColorsResolver.accentSoft(context),
                    borderRadius: AppRadius.rMd,
                  ),
                  child: product.imageAsset != null
                      ? Image.asset(
                          product.imageAsset!,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Icon(
                            Icons.inventory_2_outlined,
                            size: 19,
                            color: AppColorsResolver.link(context),
                          ),
                        )
                      : Icon(
                          Icons.inventory_2_outlined,
                          size: 19,
                          color: AppColorsResolver.link(context),
                        ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(product.name, style: AppText.h3For(context)),
                      const SizedBox(height: 3),
                      Text(
                        product.description,
                        style: AppText.smallFor(
                          context,
                        ).copyWith(color: AppColorsResolver.text3(context)),
                      ),
                    ],
                  ),
                ),
                ArcoBadge(
                  label: product.category,
                  variant: ArcoBadgeVariant.accent,
                  showDot: true,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s4),
            const ArcoDivider(),
            const SizedBox(height: AppSpacing.s4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'MIN ${product.minOrder} UNITS',
                  style: AppText.monoFor(
                    context,
                  ).copyWith(color: AppColorsResolver.link(context)),
                ),
                ArcoButton(
                  label: 'Add to quote',
                  variant: ArcoButtonVariant.secondary,
                  size: ArcoButtonSize.sm,
                  onPressed: () => _openQuote(context),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _openQuote(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: AppColorsResolver.canvas(context),
          appBar: const ArcoTopBar(title: 'Request Quote', showBrand: false),
          body: QuoteScreen(preselectedProduct: product),
        ),
      ),
    );
  }
}
