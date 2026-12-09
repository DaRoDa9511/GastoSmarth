import 'package:flutter_test/flutter_test.dart';
import 'package:gastosmart/features/expenses/presentation/scanned_page.dart';

void main() {
  final now = DateTime(2026, 12, 7);

  test('un recibo de 2024 tiene fecha antigua', () {
    expect(isOldReceiptDate(DateTime(2024, 11, 24), now: now), isTrue);
  });

  test('un recibo de este mes o de hace 3 meses no tiene fecha antigua', () {
    expect(isOldReceiptDate(DateTime(2026, 11, 24), now: now), isFalse);
    expect(isOldReceiptDate(DateTime(2026, 9, 7), now: now), isFalse);
  });
}
