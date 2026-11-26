const _faDigits = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];

/// Converts latin digits in [s] to Persian digits and '.' to the Persian decimal separator.
String toFa(String s) {
  final b = StringBuffer();
  for (final c in s.runes) {
    final ch = String.fromCharCode(c);
    final d = int.tryParse(ch);
    if (d != null) {
      b.write(_faDigits[d]);
    } else if (ch == '.') {
      b.write('٫');
    } else {
      b.write(ch);
    }
  }
  return b.toString();
}

String faNum(num n, {int frac = 0}) => toFa(n.toStringAsFixed(frac));

String faDateTime(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  String two(int v) => v.toString().padLeft(2, '0');
  return toFa('${d.year}/${two(d.month)}/${two(d.day)} ${two(d.hour)}:${two(d.minute)}');
}
