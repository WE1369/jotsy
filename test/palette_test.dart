import 'package:flutter_test/flutter_test.dart';
import 'package:folia/style.dart';

double contrast(Color first, Color second) {
  final a = first.computeLuminance() + .05;
  final b = second.computeLuminance() + .05;
  return a > b ? a / b : b / a;
}

void main() {
  for (final dark in [false, true]) {
    final p = Paper(dark);
    test('text and action contrast in ${dark ? 'night' : 'day'} mode', () {
      for (final ink in [p.ink, p.sub, p.accent, p.orange, p.gold, p.violet]) {
        expect(contrast(ink, p.bg), greaterThanOrEqualTo(4.5));
      }
      expect(contrast(p.onAccent, p.accent), greaterThanOrEqualTo(4.5));
      expect(contrast(p.accent, p.soft), greaterThanOrEqualTo(4.5));
      expect(contrast(p.sub, p.card), greaterThanOrEqualTo(4.5));
    });
  }
}
