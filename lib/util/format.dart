import 'package:intl/intl.dart';

final _money = NumberFormat('#,##0', 'en_US');
final _dayMonth = DateFormat('d MMM');

/// "৳2,000". Whole-taka only (the source figures are whole numbers).
String money(num? v) => v == null ? '' : '৳${_money.format(v)}';

/// Accept plain decimals and Western or South Asian digit grouping.
/// Validate the groups before removing separators so 1,50 cannot become 150.
double? parseAmount(String text) {
  final value = text.trim().replaceFirst(RegExp(r'^৳ *'), '').replaceAllMapped(
    RegExp('[০-৯]'),
    (match) => (match[0]!.codeUnitAt(0) - '০'.codeUnitAt(0)).toString(),
  );
  if (!_amountPattern.hasMatch(value)) return null;
  final amount = double.tryParse(value.replaceAll(RegExp('[, ]'), ''));
  return amount != null && amount.isFinite ? amount : null;
}

final _amountPattern = RegExp(
  r'^(?:(?:'
  r'\d+' // Ungrouped
  r'|\d{1,3}(?:[, ]\d{3})+' // 1,500,000
  r'|\d{1,2}(?:[, ]\d{2})+[, ]\d{3}' // 15,00,000
  r')(?:\.\d*)?|\.\d+)$',
);

/// Compact form used in dense chips: 33000 -> "33k", 500 -> "500".
String moneyK(num? v) {
  if (v == null) return '';
  if (v >= 1000 && v % 100 == 0) {
    final k = v / 1000;
    final s = k == k.roundToDouble() ? k.toStringAsFixed(0) : k.toStringAsFixed(1);
    return '৳${s}k';
  }
  return money(v);
}

String shortDate(DateTime d) => _dayMonth.format(d);

/// Parses a leading money token like "10k", "33k", "800", "1.5k" from a line.
/// Returns null if no clear leading amount is present. Used only to feed the
/// budget/dealings totals — the original wording is always kept verbatim.
double? parseLeadingAmount(String text) {
  final m = RegExp(r'(\d+(?:\.\d+)?)\s*[kK]\b').firstMatch(text);
  if (m != null) return double.parse(m.group(1)!) * 1000;
  final n = RegExp(r'\b(\d{3,})\b').firstMatch(text);
  if (n != null) return double.parse(n.group(1)!);
  return null;
}
