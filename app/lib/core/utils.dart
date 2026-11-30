import 'package:flutter/material.dart';

// Small formatting helpers shared by several screens.

/// 0.8731 -> "87.3%"
String formatPercent(double value) => '${(value * 100).toStringAsFixed(1)}%';

/// Nutrient amounts: at most 2 decimals, no trailing zeros.
/// 80.40 -> "80.4", 356.0 -> "356", 0.05 -> "0.05"
String formatAmount(double value) {
  var text = value.toStringAsFixed(2);
  if (text.contains('.')) {
    text = text.replaceFirst(RegExp(r'0+$'), '');
    text = text.replaceFirst(RegExp(r'\.$'), '');
  }
  return text;
}

const List<String> _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec', //
];

/// "Oct 13, 2026 · 2:05 PM"
String formatDateTime(DateTime dt) {
  final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
  final minute = dt.minute.toString().padLeft(2, '0');
  final period = dt.hour < 12 ? 'AM' : 'PM';
  return '${_months[dt.month - 1]} ${dt.day}, ${dt.year} · $hour12:$minute $period';
}

/// "#F4EFE1" -> Color. Falls back to grey if the text is not a valid color,
/// so a typo in varieties.json cannot crash the app.
Color colorFromHex(String hex) {
  final cleaned = hex.replaceFirst('#', '');
  final value = int.tryParse(cleaned, radix: 16);
  if (value == null || cleaned.length != 6) return Colors.grey;
  return Color(0xFF000000 | value);
}
