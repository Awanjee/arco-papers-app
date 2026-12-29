/// A unit price typed by the owner, held as whole ten-thousandths of a rupee
/// so that totals match the API's exact arithmetic.
class PriceInput {
  const PriceInput._(this._units, this.apiText);

  final int _units;

  /// Plain decimal text for the API, e.g. "1250.50".
  final String apiText;

  static const _max = 10000000;

  // Commas only as thousands or lakh separators: "1,5" is rejected rather than
  // read as 15.
  static final _format = RegExp(
    r'^(\d+|\d{1,3}(,\d{2,3})*,\d{3})(\.\d{1,4})?$',
  );

  /// Null unless [text] is a price above zero with at most 4 decimals.
  static PriceInput? tryParse(String text) {
    final trimmed = text.trim();
    if (!_format.hasMatch(trimmed)) return null;
    final plain = trimmed.replaceAll(',', '');
    final value = double.parse(plain);
    if (value <= 0 || value > _max) return null;
    return PriceInput._((value * 10000).round(), plain);
  }

  /// Line total in paisa, half a paisa rounded up.
  int linePaisa(int quantity) => (_units * quantity + 50) ~/ 100;

  /// How an existing price is put back into the field for editing.
  static String editText(double? price) {
    if (price == null) return '';
    return price
        .toStringAsFixed(4)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }
}
