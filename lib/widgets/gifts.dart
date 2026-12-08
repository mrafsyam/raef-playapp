import 'dart:math';

import 'package:flutter/material.dart';

import '../core/models.dart';
import '../core/theme.dart';

/// Colours and names for the 4 gift ranks.
class GiftRank {
  static const colors = [
    [Color(0xFF78909C), Color(0xFFCFD8DC)], // common
    [Color(0xFF1E88E5), Color(0xFF90CAF9)], // rare
    [Color(0xFF8E24AA), Color(0xFFE1BEE7)], // epic
    [Color(0xFFFF8F00), Color(0xFFFFE082)], // legendary
  ];
  static const names = {
    'ms': ['Biasa', 'Jarang', 'Epik', 'Lagenda'],
    'en': ['Common', 'Rare', 'Epic', 'Legendary'],
    'zh': ['普通', '稀有', '史诗', '传说'],
  };
  static String name(int i, String lang) => (names[lang] ?? names['en']!)[i];
  static Color dark(int i) => colors[i][0];
  static Color light(int i) => colors[i][1];
}

/// The gift's picture (emoji or drawing), sized to [size].
class GiftIcon extends StatelessWidget {
  const GiftIcon(this.gift, {super.key, required this.size, this.silhouette = false});
  final Gift gift;
  final double size;
  final bool silhouette;

  @override
  Widget build(BuildContext context) {
    Widget w = gift.image != null
        ? Image.asset('assets/${gift.image}', width: size, height: size, fit: BoxFit.contain)
        : SizedBox(
            width: size,
            height: size,
            child: FittedBox(child: Text(gift.emoji ?? '🎁', style: const TextStyle(fontSize: 100, height: 1.15))),
          );
    if (silhouette) {
      w = ColorFiltered(colorFilter: const ColorFilter.mode(Color(0xFF263238), BlendMode.srcIn), child: w);
      w = Opacity(opacity: 0.35, child: w);
    }
    return w;
  }
}

/// Rotating light rays behind a reward.
class GloryRays extends StatefulWidget {
  const GloryRays({super.key, required this.color, this.rays = 14});
  final Color color;
  final int rays;
  @override
  State<GloryRays> createState() => _GloryRaysState();
}

class _GloryRaysState extends State<GloryRays> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 18))..repeat();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, _) => CustomPaint(painter: _RaysPainter(_c.value * 2 * pi, widget.color, widget.rays)),
  );
}

class _RaysPainter extends CustomPainter {
  _RaysPainter(this.angle, this.color, this.rays);
  final double angle;
  final Color color;
  final int rays;
  @override
  void paint(Canvas c, Size s) {
    final ctr = s.center(Offset.zero);
    final r = s.longestSide;
    final p = Paint()
      ..shader = RadialGradient(
        colors: [color.withValues(alpha: 0.55), color.withValues(alpha: 0)],
      ).createShader(Rect.fromCircle(center: ctr, radius: s.shortestSide * 0.7));
    for (var i = 0; i < rays; i++) {
      final a = angle + i * 2 * pi / rays;
      final path = Path()
        ..moveTo(ctr.dx, ctr.dy)
        ..lineTo(ctr.dx + cos(a - 0.09) * r, ctr.dy + sin(a - 0.09) * r)
        ..lineTo(ctr.dx + cos(a + 0.09) * r, ctr.dy + sin(a + 0.09) * r)
        ..close();
      c.drawPath(path, p);
    }
  }

  @override
  bool shouldRepaint(_RaysPainter o) => o.angle != angle;
}

/// Twinkling stars for the dark "treasure" backgrounds.
class Sparkles extends StatefulWidget {
  const Sparkles({super.key, this.count = 40});
  final int count;
  @override
  State<Sparkles> createState() => _SparklesState();
}

class _SparklesState extends State<Sparkles> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat();
  late final List<List<double>> pts = () {
    final r = Random(7);
    return [
      for (var i = 0; i < widget.count; i++) [r.nextDouble(), r.nextDouble(), r.nextDouble(), 1 + r.nextDouble() * 2.5],
    ];
  }();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: AnimatedBuilder(
      animation: _c,
      builder: (context, _) => CustomPaint(painter: _SparklePainter(pts, _c.value)),
    ),
  );
}

class _SparklePainter extends CustomPainter {
  _SparklePainter(this.pts, this.t);
  final List<List<double>> pts;
  final double t;
  @override
  void paint(Canvas c, Size s) {
    for (final p in pts) {
      final a = (sin((t + p[2]) * 2 * pi) + 1) / 2;
      final o = Offset(p[0] * s.width, p[1] * s.height);
      final r = p[3] * (0.6 + a);
      final paint = Paint()..color = Colors.white.withValues(alpha: 0.25 + 0.6 * a);
      c.drawCircle(o, r * 0.5, paint);
      c.drawLine(o - Offset(r * 2, 0), o + Offset(r * 2, 0), paint..strokeWidth = 1.2);
      c.drawLine(o - Offset(0, r * 2), o + Offset(0, r * 2), paint);
    }
  }

  @override
  bool shouldRepaint(_SparklePainter o) => o.t != t;
}

/// Raef wearing and holding his collected gifts. Sized by [height].
class RaefDressed extends StatelessWidget {
  const RaefDressed({super.key, required this.height, required this.worn});
  final double height;
  final List<Gift> worn;

  static const aspect = 424 / 1100;

  @override
  Widget build(BuildContext context) {
    final h = height;
    final w = h * aspect;
    final hasCape = worn.any((g) => g.wear?['cape'] == true);
    final hasShoes = worn.any((g) => g.wear?['shoes'] == true);
    final items = worn.where((g) => g.wear != null && g.wear!['x'] != null).toList();
    Widget at(double x, double y, double size, double rot, Widget child) => Positioned(
      left: x * w - size / 2,
      top: y * h - size / 2,
      width: size,
      height: size,
      child: Transform.rotate(angle: rot, child: child),
    );
    return SizedBox(
      width: w,
      height: h,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (hasCape) Positioned.fill(child: CustomPaint(painter: _CapePainter())),
          Positioned.fill(child: Image.asset('assets/images/raef_full.png', fit: BoxFit.contain)),
          if (hasShoes) ...[
            at(0.40, 0.95, w * 0.42, 0, const FittedBox(child: Text('👟', style: TextStyle(fontSize: 100)))),
            at(
              0.79,
              0.915,
              w * 0.42,
              0,
              Transform.flip(
                flipX: true,
                child: const FittedBox(child: Text('👟', style: TextStyle(fontSize: 100))),
              ),
            ),
          ],
          for (final g in items)
            at(
              (g.wear!['x'] as num).toDouble(),
              (g.wear!['y'] as num).toDouble(),
              w * (g.wear!['w'] as num).toDouble(),
              (g.wear!['r'] as num? ?? 0).toDouble(),
              GiftIcon(g, size: w * (g.wear!['w'] as num).toDouble()),
            ),
        ],
      ),
    );
  }
}

class _CapePainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final p = Path()
      ..moveTo(s.width * 0.30, s.height * 0.37)
      ..quadraticBezierTo(s.width * 0.62, s.height * 0.33, s.width * 0.88, s.height * 0.38)
      ..quadraticBezierTo(s.width * 1.15, s.height * 0.62, s.width * 1.02, s.height * 0.86)
      ..quadraticBezierTo(s.width * 0.6, s.height * 0.8, s.width * 0.06, s.height * 0.88)
      ..quadraticBezierTo(s.width * -0.1, s.height * 0.6, s.width * 0.30, s.height * 0.37)
      ..close();
    c.drawPath(
      p,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFE53935), Color(0xFFB71C1C)],
        ).createShader(Offset.zero & s),
    );
    c.drawPath(
      p,
      Paint()
        ..color = const Color(0xFF3B2A1A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = s.width * 0.015,
    );
    // gold star on the cape
    final ctr = Offset(s.width * 0.1, s.height * 0.7);
    final star = Path();
    for (var i = 0; i < 10; i++) {
      final r = (i.isEven ? 1.0 : 0.45) * s.width * 0.09;
      final a = -pi / 2 + i * pi / 5;
      final pt = ctr + Offset(cos(a), sin(a)) * r;
      i == 0 ? star.moveTo(pt.dx, pt.dy) : star.lineTo(pt.dx, pt.dy);
    }
    c.drawPath(star..close(), Paint()..color = Palette.yellow);
  }

  @override
  bool shouldRepaint(_CapePainter o) => false;
}
