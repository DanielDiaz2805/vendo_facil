import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// 1234567 → "1.234.567"
String groupDigits(int value) {
  final s = value.abs().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return '${value < 0 ? '-' : ''}$b';
}

/// 45000 → "$45.000"
String money(int value) =>
    value < 0 ? '-\$${groupDigits(-value)}' : '\$${groupDigits(value)}';

/// "$45.000" o "45.000" → 45000
int parseMoney(String text) =>
    int.tryParse(text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

const _monthsShort = [
  'ene', 'feb', 'mar', 'abr', 'may', 'jun',
  'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
];
const _monthsLong = [
  'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio',
  'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre',
];
const _weekdays = [
  'lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo',
];

String shortDate(DateTime d) => '${d.day} ${_monthsShort[d.month - 1]}';

String longDate(DateTime d) => '${d.day} de ${_monthsLong[d.month - 1]}';

String weekdayDate(DateTime d) =>
    '${_weekdays[d.weekday - 1]}, ${d.day} de ${_monthsLong[d.month - 1]}';

String monthName(DateTime d) => _monthsLong[d.month - 1];

String capitalize(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// Días calendario entre hoy y [d] (negativo si ya pasó).
int daysUntil(DateTime d) => DateUtils.dateOnly(d)
    .difference(DateUtils.dateOnly(DateTime.now()))
    .inDays;

/// "hoy", "mañana", "en 3 días", "ayer", "hace 12 días"
String relativeDay(DateTime d) {
  final n = daysUntil(d);
  if (n == 0) return 'hoy';
  if (n == 1) return 'mañana';
  if (n == -1) return 'ayer';
  if (n > 1) return 'en $n días';
  return 'hace ${-n} días';
}

String initials(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
  if (parts.isEmpty) return '?';
  final list = parts.toList();
  final first = list.first[0];
  final last = list.length > 1 ? list.last[0] : '';
  return (first + last).toUpperCase();
}

String plural(int n, String one, String many) => '$n ${n == 1 ? one : many}';

/// Formatea mientras se escribe: 45000 → 45.000
class ThousandsFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return const TextEditingValue();
    if (digits.length > 12) digits = digits.substring(0, 12);
    final text = groupDigits(int.parse(digits));
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
