final _thousands = RegExp(r'(\d)(?=(\d{3})+$)');

/// 12000 -> "12,000".
String formatCount(int n) =>
    '$n'.replaceAllMapped(_thousands, (m) => '${m[1]},');

/// "1,000 envelopes" from 1000 and the catalogue's "per envelope".
String formatQuantity(int n, String unit) {
  final noun = unit.startsWith('per ') ? unit.substring(4) : unit;
  final plural = n == 1 || noun.endsWith('s') ? noun : '${noun}s';
  return '${formatCount(n)} $plural';
}

/// Short label for a spec value: "80 gsm", "Size A4", "229 x 324 mm".
String formatSpec(String key, String value) => switch (key) {
  'gsm' => '$value gsm',
  'size' => 'Size $value',
  _ => value,
};
