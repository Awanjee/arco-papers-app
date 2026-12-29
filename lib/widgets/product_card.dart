import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/product.dart';
import '../models/quote_list_item.dart';
import '../providers/navigation_provider.dart';
import '../providers/quote_list_provider.dart';
import '../shell/app_section.dart';
import '../theme/app_theme.dart';
import '../theme/arco_components.dart';
import '../utils/product_format.dart';
import 'product_image.dart';
import 'quantity_field.dart';
import 'whatsapp_button.dart';

class ProductCard extends StatefulWidget {
  const ProductCard({super.key, required this.product});

  final Product product;

  @override
  State<ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<ProductCard> {
  final _formKey = GlobalKey<FormState>();
  late final _quantity = TextEditingController(
    text: '${widget.product.minOrder}',
  );
  final _spec = TextEditingController();

  @override
  void dispose() {
    _quantity.dispose();
    _spec.dispose();
    super.dispose();
  }

  void _add() {
    if (!_formKey.currentState!.validate()) return;
    final product = widget.product;
    final quantity = QuantityField.parse(_quantity.text)!;
    final nav = context.read<NavigationProvider>();
    context.read<QuoteListProvider>().add(
      QuoteListItem(
        productId: product.id,
        productName: product.name,
        unit: product.unit,
        quantity: quantity,
        spec: _spec.text.trim(),
      ),
    );
    _spec.clear();
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          width: MediaQuery.sizeOf(context).width >= 600 ? 520 : null,
          persist: false,
          content: Text('Added ${formatCount(quantity)} x ${product.name}'),
          action: SnackBarAction(
            label: 'View list',
            textColor: AppColorsResolver.accent(context),
            onPressed: () => nav.go(AppSection.quoteList),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: AppDecorations.card(context),
      child: Form(
        key: _formKey,
        // Cards in a row share a height: extra space goes above the inputs.
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [_details(product), _inputs(product)],
        ),
      ),
    );
  }

  Widget _details(Product product) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProductImage(category: product.category, height: 140),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.s4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(product.name, style: AppText.h3For(context)),
              if (product.description.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.s1),
                Text(product.description, style: AppText.smallFor(context)),
              ],
              if (product.specs.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.s3),
                Wrap(
                  spacing: AppSpacing.s2,
                  runSpacing: AppSpacing.s2,
                  children: [
                    for (final e in product.specs.entries)
                      ArcoBadge(label: formatSpec(e.key, e.value)),
                  ],
                ),
              ],
              const SizedBox(height: AppSpacing.s3),
              Text(
                'Minimum order: ${formatQuantity(product.minOrder, product.unit)}',
                style: AppText.smallFor(context).copyWith(
                  color: AppColorsResolver.text1(context),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _inputs(Product product) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.s4,
        0,
        AppSpacing.s4,
        AppSpacing.s4,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          QuantityField(controller: _quantity, product: product),
          const SizedBox(height: AppSpacing.s3),
          TextField(
            controller: _spec,
            inputFormatters: [
              LengthLimitingTextInputFormatter(QuoteListItem.maxSpecLength),
            ],
            decoration: const InputDecoration(
              labelText: 'Size, printing or other needs (optional)',
            ),
          ),
          const SizedBox(height: AppSpacing.s4),
          ArcoButton(
            label: 'Add to quote',
            icon: Icons.add,
            expand: true,
            onPressed: _add,
          ),
          WhatsAppButton(
            padding: const EdgeInsets.only(top: AppSpacing.s2),
            variant: ArcoButtonVariant.ghost,
            expand: true,
            message:
                'Hello Arco Papers, I would like to ask about '
                '${product.name}.',
          ),
        ],
      ),
    );
  }
}
