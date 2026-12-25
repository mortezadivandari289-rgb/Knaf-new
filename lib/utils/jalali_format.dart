import 'package:shamsi_date/shamsi_date.dart';

String formatJalaliDate(DateTime dt) {
  final j = Jalali.fromDateTime(dt);
  final f = j.formatter;
  return '${f.yyyy}/${f.mm}/${f.dd}';
}

String formatJalaliDateTime(DateTime dt) {
  final j = Jalali.fromDateTime(dt);
  final f = j.formatter;
  final h = dt.hour.toString().padLeft(2, '0');
  final m = dt.minute.toString().padLeft(2, '0');
  return '${f.yyyy}/${f.mm}/${f.dd} – $h:$m';
}

String formatTime24(DateTime dt) {
  final h = dt.hour.toString().padLeft(2, '0');
  final m = dt.minute.toString().padLeft(2, '0');
  return '$h:$m';
}
