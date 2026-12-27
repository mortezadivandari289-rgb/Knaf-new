/// نرمال‌سازی و اعتبارسنجی شماره موبایل ایران
class PhoneFormat {
  PhoneFormat._();

  /// فقط ارقام؛ تبدیل ۰۹۸ / +98 / 98 به ۰۹
  static String normalize(String input) {
    var s = input.trim();
    const fa = '۰۱۲۳۴۵۶۷۸۹';
    const ar = '٠١٢٣٤٥٦٧٨٩';
    final buf = StringBuffer();
    for (final ch in s.split('')) {
      final iFa = fa.indexOf(ch);
      if (iFa >= 0) {
        buf.write(iFa);
        continue;
      }
      final iAr = ar.indexOf(ch);
      if (iAr >= 0) {
        buf.write(iAr);
        continue;
      }
      if (ch.codeUnitAt(0) >= 48 && ch.codeUnitAt(0) <= 57) {
        buf.write(ch);
      }
    }
    s = buf.toString();
    if (s.startsWith('0098')) s = s.substring(4);
    if (s.startsWith('98') && s.length >= 12) s = s.substring(2);
    if (s.startsWith('9') && s.length == 10) s = '0$s';
    return s;
  }

  /// فرمت استاندارد: 09xxxxxxxxx (۱۱ رقم)
  static bool isValidIranMobile(String input) {
    final n = normalize(input);
    return RegExp(r'^09\d{9}$').hasMatch(n);
  }

  static String? validateMessage(String? input) {
    if (input == null || input.trim().isEmpty) {
      return 'شماره موبایل را وارد کنید';
    }
    if (!isValidIranMobile(input)) {
      return 'شماره موبایل اشتباه است. مثال صحیح: 09123456789';
    }
    return null;
  }

  /// نمایش خوانا: 0912 345 6789
  static String display(String input) {
    final n = normalize(input);
    if (n.length != 11) return input;
    return '${n.substring(0, 4)} ${n.substring(4, 7)} ${n.substring(7)}';
  }
}
