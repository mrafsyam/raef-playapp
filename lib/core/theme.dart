import 'package:flutter/material.dart';

const kFont = 'Fredoka';

TextStyle txt(double size, {double weight = 600, Color color = const Color(0xFF3B2A1A), double? height}) => TextStyle(
  fontFamily: kFont,
  fontFamilyFallback: const ['Jawi'],
  fontSize: size,
  color: color,
  height: height,
  fontVariations: [FontVariation('wght', weight)],
  fontWeight: weight >= 600 ? FontWeight.w600 : FontWeight.w400,
);

Color hex(String? h, [Color fallback = const Color(0xFF4CAF50)]) {
  if (h == null) return fallback;
  var s = h.replaceAll('#', '');
  if (s.length == 6) s = 'FF$s';
  final v = int.tryParse(s, radix: 16);
  return v == null ? fallback : Color(v);
}

/// Scale factor based on the screen: ~1 on phones, bigger on tablets.
double uiScale(BuildContext context) {
  final s = MediaQuery.sizeOf(context).shortestSide;
  return (s / 400).clamp(0.85, 1.7);
}

class Palette {
  static const sky = Color(0xFF8FD3FF);
  static const skyTop = Color(0xFF5BB8F5);
  static const grass = Color(0xFF9BE08B);
  static const cream = Color(0xFFFFF8E7);
  static const ink = Color(0xFF3B2A1A);
  static const green = Color(0xFF43B649);
  static const red = Color(0xFFEF5350);
  static const yellow = Color(0xFFFFC928);
  static const orange = Color(0xFFFF9A3C);
  static const blue = Color(0xFF3D8BFD);
  static const purple = Color(0xFF9C6ADE);
  static const pink = Color(0xFFFF7EB6);
  static const tiles = [
    Color(0xFFFFE08A),
    Color(0xFFB8E7FF),
    Color(0xFFFFC7D9),
    Color(0xFFC9F2C0),
    Color(0xFFE2D4FF),
    Color(0xFFFFD3B0),
  ];

  /// Land colours for maps: stronger than [tiles] and never blue, so no
  /// state or country looks like the sea.
  static const mapTiles = [
    Color(0xFFFFD54F),
    Color(0xFFF48FB1),
    Color(0xFF9CCC65),
    Color(0xFFB39DDB),
    Color(0xFFFFB74D),
    Color(0xFF4DB6AC),
    Color(0xFFE6EE9C),
  ];
  static const sea = Color(0xFFBEE7FF);
}
