import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/product.dart';
import '../theme/app_theme.dart';
import '../utils/product_format.dart';

/// Whole-number quantity. Below the product's minimum it warns but accepts.
class QuantityField extends StatefulWidget {
  const QuantityField({
    super.key,
    required this.controller,
    this.product,
    this.onChanged,
  });

  final TextEditingController controller;

  /// Null while the catalogue is not loaded: no minimum to warn about.
  final Product? product;

  /// Called with valid quantities only.
  final ValueChanged<int>? onChanged;

  /// Same limit as the API.
  static const max = 100000000;

  static int? parse(String text) {
    final n = int.tryParse(text);
    return n != null && n > 0 && n <= max ? n : null;
  }

  @override
  State<QuantityField> createState() => _QuantityFieldState();
}

class _QuantityFieldState extends State<QuantityField> {
  @override
  Widget build(BuildContext context) {
    final quantity = QuantityField.parse(widget.controller.text);
    final product = widget.product;
    final low =
        product != null && quantity != null && quantity < product.minOrder;
    return TextFormField(
      controller: widget.controller,
      keyboardType: TextInputType.number,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(9),
      ],
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: (v) =>
          QuantityField.parse(v ?? '') == null ? 'Enter a quantity' : null,
      onChanged: (v) {
        setState(() {});
        final n = QuantityField.parse(v);
        if (n != null) widget.onChanged?.call(n);
      },
      decoration: InputDecoration(
        labelText: 'Quantity',
        helperText: low
            ? 'Below the minimum of ${formatCount(product.minOrder)}. '
                  'We will confirm if it is possible.'
            : null,
        helperMaxLines: 3,
        helperStyle: AppText.smallFor(
          context,
        ).copyWith(color: AppColorsResolver.warning(context)),
      ),
    );
  }
}
