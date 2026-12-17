import 'dart:math';

import 'package:flutter/material.dart';

import 'package:raef_playapp/core/app_state.dart';
import 'package:raef_playapp/core/audio.dart';
import 'package:raef_playapp/core/models.dart';
import 'package:raef_playapp/core/strings.dart';
import 'package:raef_playapp/core/theme.dart';
import 'package:raef_playapp/widgets/common.dart';
import 'package:raef_playapp/widgets/gift_button.dart';
import 'package:raef_playapp/widgets/raef.dart';
import 'package:raef_playapp/screens/settings_screen.dart';
import 'stop_screen.dart';

/// Quick Game: Raef's adventure map. Each stop is a place; stars unlock the next one.
class AdventureScreen extends StatefulWidget {
  const AdventureScreen({super.key});
  @override
  State<AdventureScreen> createState() => _AdventureScreenState();
}

class _AdventureScreenState extends State<AdventureScreen> with TickerProviderStateMixin {
  final Map<String, int> shakes = {};
  bool _greeted = false;
  final _scroll = ScrollController();
  bool _canLeft = false;
  bool _canRight = false;

  /// Raef's walk from the place he stood last time to a newly opened one.
  late final AnimationController _walk = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800));
  int _walkFrom = 0;
  int _walkTo = 0;

  /// Bounce for the "play here next" arrow.
  late final AnimationController _bob = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
    ..repeat(reverse: true);

  List<Offset> _positions = const [];
  // Width of one place on the road, and how many places fit on screen at once.
  double _stepW = 1;
  int _perView = 1;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_edges);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _walk.dispose();
    _bob.dispose();
    super.dispose();
  }

  void _edges() {
    if (!_scroll.hasClients) return;
    final p = _scroll.position;
    final l = p.pixels > 8, r = p.pixels < p.maxScrollExtent - 8;
    if (l != _canLeft || r != _canRight) {
      setState(() {
        _canLeft = l;
        _canRight = r;
      });
    }
  }

  int _current(AppState st) {
    final stops = st.adventure.stops;
    var current = 0;
    for (var i = 0; i < stops.length; i++) {
      if (st.isUnlocked(stops[i])) current = i;
    }
    return current;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_greeted) {
      _greeted = true;
      final st = AppScope.read(context);
      final current = _current(st);
      _walkFrom = min(st.raefAt, current);
      _walkTo = current;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final lang = AppScope.read(context).lang;
        Sound.I.startMusic();
        Sound.I.say([Speech(tr('mapHello', lang), lang)]);
        // Open the map where Raef is.
        _centerOn(_walkFrom, jump: true);
        _edges();
        if (_walkTo > _walkFrom) {
          Future.delayed(const Duration(milliseconds: 600), () {
            if (!mounted) return;
            _centerOn(_walkTo);
            _walk.forward(from: 0).whenComplete(() => st.setRaefAt(_walkTo));
          });
        } else {
          st.setRaefAt(_walkTo);
        }
      });
    }
  }

  void _centerOn(int i, {bool jump = false}) {
    if (!_scroll.hasClients || i >= _positions.length) return;
    // Scroll by whole places so no place is ever cut by the edge or hidden under an arrow.
    final first = (i - (_perView - 1) ~/ 2).clamp(0, max(0, _positions.length - _perView));
    final target = (first * _stepW).clamp(0.0, _scroll.position.maxScrollExtent);
    jump
        ? _scroll.jumpTo(target)
        : _scroll.animateTo(target, duration: const Duration(milliseconds: 1200), curve: Curves.easeInOut);
  }

  void _page(int dir) {
    if (!_scroll.hasClients) return;
    final now = (_scroll.offset / _stepW).round();
    final step = max(1, _perView - 1);
    final t = ((now + dir * step) * _stepW).clamp(0.0, _scroll.position.maxScrollExtent);
    _scroll.animateTo(t, duration: const Duration(milliseconds: 500), curve: Curves.easeOut);
  }

  void _open(Stop s) {
    final st = AppScope.read(context);
    if (!st.isUnlocked(s)) {
      setState(() => shakes[s.id] = (shakes[s.id] ?? 0) + 1);
      Sound.I.play(Sfx.wrong);
      final need = s.unlockStars - st.totalStars;
      Sound.I.say([
        Speech(tr('locked', st.lang, args: {'n': '$need'}), st.lang),
      ]);
      return;
    }
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => StopScreen(stop: s)));
  }

  /// Where Raef stands along the road while walking (or still).
  Offset _raefPoint() {
    final pts = _positions;
    if (pts.isEmpty) return Offset.zero;
    if (_walkTo <= _walkFrom || !_walk.isAnimating && _walk.value == 0) return pts[_walkFrom];
    final t = Curves.easeInOut.transform(_walk.value) * (_walkTo - _walkFrom);
    final i = min(_walkFrom + t.floor(), _walkTo - 1);
    final f = t - t.floor();
    if (_walk.isCompleted) return pts[_walkTo];
    return Offset.lerp(pts[i], pts[i + 1], f)!;
  }

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final sc = uiScale(context);
    final stops = st.adventure.stops;
    final next = st.nextGame?.stop;
    final btn = 48 * sc.clamp(1.0, 1.3);
    return Scaffold(
      body: SkyBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(12 * sc, 8 * sc, 12 * sc, 0),
                child: SizedBox(
                  height: btn,
                  child: Row(
                    children: [
                      if (Navigator.of(context).canPop()) ...[
                        RoundButton(
                          icon: Icons.home_rounded,
                          color: Palette.yellow,
                          size: btn,
                          onTap: () => Navigator.of(context).pop(),
                        ),
                        SizedBox(width: 8 * sc),
                      ],
                      _StarCounter(stars: st.totalStars),
                      const Spacer(),
                      GiftButton(pending: st.giftsPending, size: btn, onTap: () => openGifts(context)),
                      SizedBox(width: 8 * sc),
                      RoundButton(
                        icon: st.music ? Icons.music_note_rounded : Icons.music_off_rounded,
                        onTap: () => st.setMusic(!st.music),
                        size: btn,
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, c) {
                    // The road runs sideways and fills the height between the bars.
                    final ns = (c.maxHeight / 340).clamp(0.75, 1.5);
                    final n = stops.length;
                    // Whole places per screen, with room for the edge arrows on both sides.
                    final x0 = 48 * uiScale(context).clamp(1.0, 1.3);
                    final avail = c.maxWidth - 2 * x0;
                    // A step is wide enough that the place before the first one is fully off screen.
                    final perView = max(1, min(n, (avail / max(190.0 * ns, 2 * (x0 + 82 * ns))).floor()));
                    final stepW = avail / perView;
                    final w = max(c.maxWidth, stepW * n + 2 * x0);
                    final h = c.maxHeight;
                    _stepW = stepW;
                    _perView = perView;
                    _positions = [
                      for (var i = 0; i < n; i++) Offset(x0 + stepW * i + stepW / 2, h * (i.isEven ? 0.3 : 0.64)),
                    ];
                    final raefH = 112 * ns;
                    final map = SizedBox(
                      width: w,
                      height: h,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned.fill(child: CustomPaint(painter: _PathPainter(_positions))),
                          for (var i = 0; i < n; i++)
                            Positioned(
                              left: _positions[i].dx - 70 * ns,
                              top: _positions[i].dy - 62 * ns,
                              width: 140 * ns,
                              child: Shake(
                                trigger: shakes[stops[i].id] ?? 0,
                                child: _StopNode(
                                  stop: stops[i],
                                  unlocked: st.isUnlocked(stops[i]),
                                  next: stops[i] == next,
                                  scale: ns,
                                  onTap: () => _open(stops[i]),
                                ),
                              ),
                            ),
                          // Bouncing arrow over the place to play next.
                          if (next != null)
                            AnimatedBuilder(
                              animation: _bob,
                              builder: (_, child) {
                                final p = _positions[stops.indexOf(next)];
                                return Positioned(
                                  left: p.dx - 18 * ns,
                                  top: p.dy - 62 * ns - 40 * ns - 8 * ns * _bob.value,
                                  child: child!,
                                );
                              },
                              child: IgnorePointer(
                                child: Text(
                                  '⬇',
                                  style: TextStyle(
                                    fontSize: 34 * ns,
                                    color: Palette.orange,
                                    shadows: const [Shadow(color: Colors.white, blurRadius: 6)],
                                  ),
                                ),
                              ),
                            ),
                          // Raef stands beside his place (never above it, so he
                          // can't slide under the top bar).
                          AnimatedBuilder(
                            animation: _walk,
                            builder: (_, child) {
                              final p = _raefPoint();
                              return Positioned(
                                left: p.dx + 40 * ns,
                                top: (p.dy + 34 * ns - raefH).clamp(0.0, h - raefH),
                                child: child!,
                              );
                            },
                            child: IgnorePointer(child: RaefFigure(height: raefH)),
                          ),
                        ],
                      ),
                    );
                    return Stack(
                      children: [
                        SingleChildScrollView(controller: _scroll, scrollDirection: Axis.horizontal, child: map),
                        if (_canLeft)
                          Positioned(
                            left: 0,
                            top: h / 2 - 34 * ns,
                            child: _EdgeArrow(left: true, onTap: () => _page(-1)),
                          ),
                        if (_canRight)
                          Positioned(
                            right: 0,
                            top: h / 2 - 34 * ns,
                            child: _EdgeArrow(left: false, onTap: () => _page(1)),
                          ),
                        Positioned(right: 12 * sc, bottom: 8 * sc, child: const ParentGateButton()),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Yellow tab at the edge of the map: "there's more this way".
class _EdgeArrow extends StatelessWidget {
  const _EdgeArrow({required this.left, required this.onTap});
  final bool left;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final sc = uiScale(context).clamp(1.0, 1.3);
    return Bouncy(
      onTap: onTap,
      child: Container(
        width: 40 * sc,
        height: 68 * sc,
        decoration: BoxDecoration(
          color: Palette.yellow,
          borderRadius: left
              ? const BorderRadius.horizontal(right: Radius.circular(20))
              : const BorderRadius.horizontal(left: Radius.circular(20)),
          boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 6, offset: Offset(0, 3))],
        ),
        child: Icon(
          left ? Icons.arrow_back_ios_new_rounded : Icons.arrow_forward_ios_rounded,
          color: Palette.ink,
          size: 26 * sc,
        ),
      ),
    );
  }
}

class _StarCounter extends StatelessWidget {
  const _StarCounter({required this.stars});
  final int stars;
  @override
  Widget build(BuildContext context) {
    final sc = uiScale(context).clamp(1.0, 1.3);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 14 * sc, vertical: 6 * sc),
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.9), borderRadius: BorderRadius.circular(30)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.star_rounded, color: Palette.yellow, size: 34 * sc),
          SizedBox(width: 4 * sc),
          Text('$stars', style: txt(26 * sc)),
        ],
      ),
    );
  }
}

class _StopNode extends StatelessWidget {
  const _StopNode({
    required this.stop,
    required this.unlocked,
    required this.onTap,
    required this.scale,
    this.next = false,
  });
  final double scale;
  final bool next;
  final Stop stop;
  final bool unlocked;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final sc = scale;
    final color = hex(stop.color);
    final earned = stop.games.fold<int>(0, (a, g) => a + st.starsFor(g));
    final size = 96 * sc;
    return Bouncy(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              // A ring around the place fills up as its games are won.
              if (unlocked)
                SizedBox(
                  width: size + 16 * sc,
                  height: size + 16 * sc,
                  child: CustomPaint(painter: _RingPainter(earned / max(1, stop.games.length * 3), 7 * sc)),
                ),
              Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: unlocked ? color : Colors.grey.shade400,
                  border: Border.all(color: Colors.white, width: 5 * sc),
                  boxShadow: [
                    if (next) const BoxShadow(color: Color(0xCCFFD400), blurRadius: 18, spreadRadius: 6),
                    const BoxShadow(color: Color(0x44000000), blurRadius: 8, offset: Offset(0, 5)),
                  ],
                ),
                alignment: Alignment.center,
                child: Opacity(
                  opacity: unlocked ? 1 : 0.45,
                  child: Text(stop.icon, style: TextStyle(fontSize: 50 * sc)),
                ),
              ),
              if (!unlocked)
                Positioned(
                  right: -4 * sc,
                  bottom: -4 * sc,
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 8 * sc, vertical: 3 * sc),
                    decoration: BoxDecoration(color: Palette.ink, borderRadius: BorderRadius.circular(14)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.lock_rounded, color: Colors.white, size: 16 * sc),
                        Icon(Icons.star_rounded, color: Palette.yellow, size: 16 * sc),
                        Text('${stop.unlockStars}', style: txt(15 * sc, color: Colors.white)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: 4 * sc),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 10 * sc, vertical: 3 * sc),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              resolveText(stop.title, st.lang),
              textAlign: TextAlign.center,
              maxLines: 2,
              style: txt(15 * sc, height: 1.1),
            ),
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.fraction, this.width);
  final double fraction;
  final double width;
  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromLTWH(width / 2, width / 2, size.width - width, size.height - width);
    final track = Paint()
      ..color = Colors.white.withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    canvas.drawArc(r, 0, 2 * pi, false, track);
    if (fraction <= 0) return;
    canvas.drawArc(
      r,
      -pi / 2,
      2 * pi * fraction.clamp(0.0, 1.0),
      false,
      track
        ..color = Palette.green
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_RingPainter o) => o.fraction != fraction;
}

class _PathPainter extends CustomPainter {
  _PathPainter(this.points);
  final List<Offset> points;
  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      final a = points[i - 1], b = points[i];
      final mid = (a.dy + b.dy) / 2;
      path.cubicTo(a.dx, mid, b.dx, mid, b.dx, b.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFFF3D9A4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 26
        ..strokeCap = StrokeCap.round,
    );
    final dash = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    for (final m in path.computeMetrics()) {
      for (double d = 0; d < m.length; d += 28) {
        canvas.drawPath(m.extractPath(d, d + 12), dash);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PathPainter old) => old.points != points;
}
