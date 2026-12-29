import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Photo of a product category. Unknown categories get an icon.
class ProductImage extends StatelessWidget {
  const ProductImage({super.key, required this.category, this.height});

  final String category;
  final double? height;

  static String? assetFor(String category) {
    final name = category.toLowerCase();
    if (name.contains('envelope')) return _asset('envelopes');
    if (name.contains('file')) return _asset('file_carriers');
    if (name.contains('paper')) return _asset('paper');
    return null;
  }

  static String _asset(String name) => 'assets/images/products/$name.png';

  @override
  Widget build(BuildContext context) {
    final asset = assetFor(category);
    final placeholder = ColoredBox(
      color: AppColorsResolver.accentSoft(context),
      child: Center(
        child: Icon(
          Icons.inventory_2_outlined,
          size: 32,
          color: AppColorsResolver.link(context),
        ),
      ),
    );
    return SizedBox(
      height: height,
      width: double.infinity,
      child: asset == null
          ? placeholder
          : Image.asset(
              asset,
              fit: BoxFit.cover,
              excludeFromSemantics: true,
              errorBuilder: (_, _, _) => placeholder,
            ),
    );
  }
}
