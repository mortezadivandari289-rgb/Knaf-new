import 'package:flutter_test/flutter_test.dart';
import 'package:shamsi_date/shamsi_date.dart';
import 'package:knaf/utils/jalali_format.dart';

void main() {
  test('Jalali conversion preserves the actual weekday', () {
    // 25 December 2026 is Friday.
    final original = DateTime(2026, 12, 25);
    final jalali = Jalali.fromDateTime(original);
    final restored = jalali.toDateTime();

    expect(original.weekday, DateTime.friday);
    expect(restored.year, original.year);
    expect(restored.month, original.month);
    expect(restored.day, original.day);
    expect(restored.weekday, DateTime.friday);
  });

  test('Jalali formatter does not display a Gregorian year', () {
    final formatted = formatJalaliDate(DateTime(2026, 12, 25));
    expect(formatted, startsWith('1405/'));
    expect(formatted, isNot(startsWith('2026/')));
  });
}
