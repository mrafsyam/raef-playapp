import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/audio.dart';
import '../core/models.dart';
import '../core/splashes.dart';
import '../core/theme.dart';
import 'common.dart';
import 'raef.dart';

/// How long a splash stays before the next screen (a tap skips it).
const kSplashTime = Duration(milliseconds: 2000);

Route<T> _fadeRoute<T>(WidgetBuilder b) => PageRouteBuilder<T>(
  transitionDuration: const Duration(milliseconds: 280),
  reverseTransitionDuration: const Duration(milliseconds: 220),
  pageBuilder: (c, _, __) => b(c),
  transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
);

/// Opens [next] behind a splash. Back from [next] returns to where we were,
/// because the splash replaces itself. No splash found = opens straight away.
Future<void> openWithSplash(
  BuildContext context,
  SplashDef? splash,
  WidgetBuilder next, {
  bool replace = false,
  String? subtitle,
}) {
  final nav = Navigator.of(context);
  final Route<void> route = splash == null
      ? MaterialPageRoute(builder: next)
      : _fadeRoute((_) => SplashScreen(splash: splash, next: next, subtitle: subtitle));
  return replace ? nav.pushReplacement(route) : nav.push(route);
}

/// Shows a splash on its own and closes it again (e.g. "Next Stop!").
Future<void> showSplash(BuildContext context, SplashDef? splash, {String? subtitle, bool replace = false}) {
  if (splash == null) return Future.value();
  final nav = Navigator.of(context);
  final r = _fadeRoute<void>((_) => SplashScreen(splash: splash, subtitle: subtitle));
  return replace ? nav.pushReplacement(r) : nav.push(r);
}

Future<void> openPackWithSplash(BuildContext context, Pack pack, WidgetBuilder next, {bool replace = false}) =>
    openWithSplash(context, Splashes.I.forPack(pack), next, replace: replace);

/// Full screen: Raf's picture (or a placeholder) zooms slowly, Raef bounces in
/// from the left, the title pops in at the top and Raef says it.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.splash, this.next, this.subtitle, this.hold = false});
  final SplashDef splash;

  /// Screen to open afterwards. Null = just close.
  final WidgetBuilder? next;
  final String? subtitle;

  /// Stay on screen (for screenshots and tests).
  final bool hold;
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: kSplashTime);
  Timer? _say;
  bool _left = false;

  @override
  void initState() {
    super.initState();
    _c.forward();
    if (!widget.hold) _c.addStatusListener((s) => s == AnimationStatus.completed ? _go() : null);
    Sound.I.play(Sfx.whoosh);
    _say = Timer(const Duration(milliseconds: 450), () {
      if (!mounted) return;
      final lang = AppScope.read(context).lang;
      Sound.I.say([
        Speech(widget.splash.titleFor(lang), lang),
        if (widget.subtitle != null) Speech(widget.subtitle!, lang),
      ]);
    });
  }

  void _go() {
    if (_left || !mounted) return;
    _left = true;
    final nav = Navigator.of(context);
    if (widget.next != null) {
      nav.pushReplacement(_fadeRoute(widget.next!));
    } else {
      nav.pop();
    }
  }

  @override
  void dispose() {
    _say?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = AppScope.of(context).lang;
    final s = widget.splash;
    return Scaffold(
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        // A tap skips, but not straight away, so the tap that opened it doesn't.
        onTap: () => _c.value > 0.15 ? _go() : null,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => LayoutBuilder(
            builder: (context, box) => _SplashFrame(
              splash: s,
              title: s.titleFor(lang),
              subtitle: widget.subtitle,
              t: _c.value,
              size: box.biggest,
            ),
          ),
        ),
      ),
    );
  }
}

double _seg(double t, double a, double b) => ((t - a) / (b - a)).clamp(0.0, 1.0);

class _SplashFrame extends StatelessWidget {
  const _SplashFrame({
    required this.splash,
    required this.title,
    required this.subtitle,
    required this.t,
    required this.size,
  });
  final SplashDef splash;
  final String title;
  final String? subtitle;
  final double t;
  final Size size;

  @override
  Widget build(BuildContext context) {
    final w = size.width, h = size.height;
    final ms = t * kSplashTime.inMilliseconds;
    // Timings (Raf's plan): picture zooms 1.0 → 1.06 over 1.6 s; Raef slides up
    // from the bottom left with an elastic bounce (0.16-1.2 s), then rocks
    // gently ±3°; the title pops in (0.48-1.28 s). 0.4 s to look, then go.
    final zoom = 1.0 + 0.06 * Curves.easeOut.transform(_seg(ms, 0, 1600));
    final raefIn = Curves.elasticOut.transform(_seg(ms, 160, 1200));
    final rockIn = _seg(ms, 1100, 1400);
    final rock = sin((ms - 1100) / 900 * 2 * pi) * 3 * pi / 180 * rockIn;
    final pop = Curves.easeOutBack.transform(_seg(ms, 480, 1280));
    final prop = Curves.easeOutBack.transform(_seg(ms, 250, 800));
    final hasPic = splash.picture != null;

    // Where the 16:9 picture lands with BoxFit.cover, so Raef's layer sits
    // exactly where Raf drew him.
    final k = max(w / 16, h / 9);
    final pic = Rect.fromCenter(center: Offset(w / 2, h / 2), width: 16 * k, height: 9 * k);
    String? raefAsset;
    Rect? raefRect;
    if (splash.raefLayer != null) {
      raefAsset = splash.raefLayer;
      final b = splash.raefBox ?? const Rect.fromLTWH(0.08, 0.3, 0.25, 0.64);
      raefRect = Rect.fromLTWH(
        pic.left + b.left * pic.width,
        pic.top + b.top * pic.height,
        b.width * pic.width,
        b.height * pic.height,
      );
    } else if (!hasPic) {
      final pose = celebratePoses[splash.pose % celebratePoses.length];
      raefAsset = pose.$1;
      final rh = h * 0.62;
      raefRect = Rect.fromLTWH(w * 0.08, h * 0.94 - rh, rh * pose.$2, rh);
    }

    final raef = raefAsset == null || raefRect == null
        ? null
        : Positioned.fromRect(
            rect: raefRect,
            child: FractionalTranslation(
              translation: Offset(-0.15, 0.4) * (1 - raefIn),
              child: Opacity(
                opacity: _seg(ms, 160, 260),
                child: Transform.rotate(
                  angle: rock,
                  alignment: Alignment.bottomCenter,
                  child: Image.asset(raefAsset, fit: BoxFit.contain),
                ),
              ),
            ),
          );

    return Stack(
      fit: StackFit.expand,
      children: [
        // Picture and Raef zoom together, like a slow camera push.
        ClipRect(
          child: Transform.scale(
            scale: zoom,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (hasPic)
                  Image.asset(splash.picture!, fit: BoxFit.cover)
                else
                  SkyBackground(child: CustomPaint(painter: _HillsPainter(splash.color))),
                ?raef,
              ],
            ),
          ),
        ),
        if (!hasPic)
          Positioned(
            right: w * 0.12,
            bottom: h * 0.1 + (1 - prop) * -h * 0.4,
            child: Transform.scale(
              scale: 0.6 + 0.4 * prop,
              child: Container(
                width: h * 0.36,
                height: h * 0.36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.9),
                  shape: BoxShape.circle,
                  border: Border.all(color: splash.color, width: h * 0.015),
                  boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 14, offset: Offset(0, 6))],
                ),
                child: Text(splash.emoji, style: TextStyle(fontSize: h * 0.18)),
              ),
            ),
          ),
        // Title in the calm top middle.
        Positioned(
          top: h * 0.07,
          left: w * 0.1,
          right: w * 0.1,
          child: Opacity(
            opacity: _seg(ms, 480, 640),
            child: Transform.scale(
              scale: pop,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _Outlined(title, size: h * 0.16, fill: Colors.white, stroke: splash.color),
                  if (subtitle != null) ...[
                    SizedBox(height: h * 0.02),
                    _Outlined(subtitle!, size: h * 0.085, fill: Palette.ink, stroke: Colors.white),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Big kid title: thick outline behind a filled word, plus a soft shadow.
class _Outlined extends StatelessWidget {
  const _Outlined(this.text, {required this.size, required this.fill, required this.stroke});
  final String text;
  final double size;
  final Color fill;
  final Color stroke;
  @override
  Widget build(BuildContext context) {
    final base = txt(size, weight: 700, height: 1.05);
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Stack(
        children: [
          Text(
            text,
            textAlign: TextAlign.center,
            style: base.copyWith(
              foreground: Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = size * 0.16
                ..strokeJoin = StrokeJoin.round
                ..color = stroke,
              shadows: const [Shadow(color: Color(0x44000000), blurRadius: 10, offset: Offset(0, 4))],
            ),
          ),
          Text(
            text,
            textAlign: TextAlign.center,
            style: base.copyWith(color: fill),
          ),
        ],
      ),
    );
  }
}

/// Placeholder ground: two soft hills, tinted by the splash colour.
class _HillsPainter extends CustomPainter {
  _HillsPainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size s) {
    final far = Paint()..color = Color.lerp(const Color(0xFFB9E4A8), color, 0.15)!;
    final near = Paint()..color = Color.lerp(const Color(0xFF8FD17E), color, 0.2)!;
    final line = Paint()
      ..color = const Color(0xFF6B4A2E).withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    final p1 = Path()
      ..moveTo(0, s.height * 0.7)
      ..quadraticBezierTo(s.width * 0.3, s.height * 0.55, s.width * 0.6, s.height * 0.68)
      ..quadraticBezierTo(s.width * 0.85, s.height * 0.78, s.width, s.height * 0.62)
      ..lineTo(s.width, s.height)
      ..lineTo(0, s.height)
      ..close();
    final p2 = Path()
      ..moveTo(0, s.height * 0.86)
      ..quadraticBezierTo(s.width * 0.45, s.height * 0.74, s.width, s.height * 0.84)
      ..lineTo(s.width, s.height)
      ..lineTo(0, s.height)
      ..close();
    canvas.drawPath(p1, far);
    canvas.drawPath(p1, line);
    canvas.drawPath(p2, near);
    canvas.drawPath(p2, line);
  }

  @override
  bool shouldRepaint(_HillsPainter old) => old.color != color;
}
