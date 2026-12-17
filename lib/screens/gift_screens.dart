import 'dart:math';

import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/audio.dart';
import '../core/models.dart';
import '../core/strings.dart';
import '../core/theme.dart';
import '../widgets/common.dart';
import '../widgets/gift_button.dart';
import '../widgets/gifts.dart';

String _t(String lang, String ms, String en, String zh) => lang == 'ms' ? ms : (lang == 'zh' ? zh : en);

/// Dark "treasure room" background used by both gift screens.
class _TreasureBackground extends StatelessWidget {
  const _TreasureBackground({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: RadialGradient(center: Alignment(0, -0.3), radius: 1.2, colors: [Color(0xFF4A2C8C), Color(0xFF1B1446)]),
    ),
    child: Stack(
      children: [
        const Positioned.fill(child: Sparkles()),
        Positioned.fill(child: child),
      ],
    ),
  );
}

/// A gift card: rank colours, ribbon, glowing picture.
class GiftCard extends StatelessWidget {
  const GiftCard({super.key, required this.gift, required this.width, this.owned = true, this.glow = true});
  final Gift gift;
  final double width;
  final bool owned;
  final bool glow;
  @override
  Widget build(BuildContext context) {
    final lang = AppScope.of(context).lang;
    final r = gift.rankIndex;
    final h = width * 1.32;
    return SizedBox(
      width: width,
      height: h,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(width * 0.14),
          gradient: owned
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [GiftRank.light(r), GiftRank.dark(r)],
                )
              : const LinearGradient(colors: [Color(0xFF37305E), Color(0xFF2A2350)]),
          border: Border.all(color: owned ? Colors.white : Colors.white24, width: width * 0.025),
          boxShadow: owned && glow
              ? [BoxShadow(color: GiftRank.light(r).withValues(alpha: 0.8), blurRadius: width * 0.18, spreadRadius: 1)]
              : null,
        ),
        child: Column(
          children: [
            SizedBox(height: h * 0.05),
            Container(
              padding: EdgeInsets.symmetric(horizontal: width * 0.07, vertical: width * 0.015),
              decoration: BoxDecoration(
                color: owned ? Colors.white.withValues(alpha: 0.9) : Colors.white10,
                borderRadius: BorderRadius.circular(40),
              ),
              // Small cards show star dots only: the rank word would be too
              // small to read (and a 5-year-old can't read it anyway).
              child: Text(
                width >= 140 ? '${'★' * (r + 1)} ${GiftRank.name(r, lang).toUpperCase()}' : '★' * (r + 1),
                style: txt(
                  width >= 140 ? width * 0.085 : width * 0.16,
                  color: owned ? GiftRank.dark(r) : Colors.white60,
                ),
              ),
            ),
            Expanded(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (owned && r >= 2) Positioned.fill(child: GloryRays(color: Colors.white, rays: 10)),
                  GiftIcon(gift, size: width * (owned ? 0.62 : 0.78), silhouette: !owned),
                ],
              ),
            ),
            if (!owned) SizedBox(height: h * 0.06),
            if (owned)
              Padding(
                padding: EdgeInsets.fromLTRB(width * 0.06, 0, width * 0.06, h * 0.06),
                child: SizedBox(
                  height: h * 0.16,
                  child: FittedBox(
                    child: Text(
                      resolveText(gift.name, lang),
                      textAlign: TextAlign.center,
                      style: txt(40, color: owned ? Colors.white : Colors.white38).copyWith(
                        shadows: const [Shadow(color: Color(0x88000000), blurRadius: 4, offset: Offset(0, 2))],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Box colours for the 3 closed gift boxes: [box, shade, ribbon].
const _boxColors = [
  [Color(0xFFEF5350), Color(0xFFC62828), Color(0xFFFFD54F)], // red, gold ribbon
  [Color(0xFF42A5F5), Color(0xFF1565C0), Color(0xFFFFFFFF)], // blue, white ribbon
  [Color(0xFF66BB6A), Color(0xFF2E7D32), Color(0xFFFF80AB)], // green, pink ribbon
];

/// A closed gift box with a ribbon and bow. [lid] 0 = shut, 1 = lid flown off.
class GiftBox extends StatelessWidget {
  const GiftBox({super.key, required this.size, required this.colors, this.lid = 0});
  final double size;
  final List<Color> colors;
  final double lid;
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size(size, size), painter: _BoxPainter(colors, lid));
}

class _BoxPainter extends CustomPainter {
  _BoxPainter(this.c, this.lid);
  final List<Color> c;
  final double lid;
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final outline = Paint()
      ..color = const Color(0xFF3B2A1A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.022
      ..strokeJoin = StrokeJoin.round;
    // shadow
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.5, h * 0.96), width: w * 0.8, height: h * 0.07),
      Paint()..color = Colors.black.withValues(alpha: 0.25),
    );
    // body
    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.14, h * 0.42, w * 0.72, h * 0.52),
      Radius.circular(w * 0.05),
    );
    canvas.drawRRect(
      body,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [c[0], c[1]],
        ).createShader(body.outerRect),
    );
    // shade on the right side
    canvas.save();
    canvas.clipRRect(body);
    canvas.drawRect(
      Rect.fromLTWH(w * 0.64, h * 0.42, w * 0.22, h * 0.52),
      Paint()..color = Colors.black.withValues(alpha: 0.12),
    );
    canvas.restore();
    // body ribbon
    canvas.drawRect(Rect.fromLTWH(w * 0.44, h * 0.42, w * 0.12, h * 0.52), Paint()..color = c[2]);
    canvas.drawRRect(body, outline);
    canvas.drawLine(Offset(w * 0.44, h * 0.42), Offset(w * 0.44, h * 0.94), outline..strokeWidth = w * 0.012);
    canvas.drawLine(Offset(w * 0.56, h * 0.42), Offset(w * 0.56, h * 0.94), outline);
    outline.strokeWidth = w * 0.022;

    // lid (flies up and tips over when opening)
    canvas.save();
    final lift = Curves.easeOut.transform(lid) * h * 0.55;
    canvas.translate(w * 0.5 + lid * w * 0.25, h * 0.36 - lift);
    canvas.rotate(lid * 0.7);
    final lidRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(-w * 0.42, -h * 0.02, w * 0.84, h * 0.14),
      Radius.circular(w * 0.04),
    );
    canvas.drawRRect(lidRect, Paint()..color = c[0]);
    canvas.drawRect(Rect.fromLTWH(-w * 0.06, -h * 0.02, w * 0.12, h * 0.14), Paint()..color = c[2]);
    canvas.drawRRect(lidRect, outline);
    // bow: two loops and a knot
    final bow = Paint()..color = c[2];
    for (final side in [-1.0, 1.0]) {
      final loop = Path()
        ..moveTo(0, -h * 0.02)
        ..cubicTo(side * w * 0.05, -h * 0.2, side * w * 0.26, -h * 0.17, side * w * 0.2, -h * 0.06)
        ..cubicTo(side * w * 0.16, -h * 0.01, side * w * 0.06, -h * 0.02, 0, -h * 0.02);
      canvas.drawPath(loop, bow);
      canvas.drawPath(loop, outline);
    }
    canvas.drawCircle(Offset(0, -h * 0.03), w * 0.05, bow);
    canvas.drawCircle(Offset(0, -h * 0.03), w * 0.05, outline);
    canvas.restore();

    // shine on the body
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.19, h * 0.47, w * 0.06, h * 0.2), Radius.circular(w * 0.03)),
      Paint()..color = Colors.white.withValues(alpha: 0.35),
    );
  }

  @override
  bool shouldRepaint(_BoxPainter o) => o.lid != lid || o.c != c;
}

/// Pick 1 of 3 closed gift boxes. The picked box pops open and turns into its
/// gift; the other two go back into the pool for later picks.
class GiftPickScreen extends StatefulWidget {
  const GiftPickScreen({super.key});
  @override
  State<GiftPickScreen> createState() => _GiftPickScreenState();
}

class _GiftPickScreenState extends State<GiftPickScreen> with TickerProviderStateMixin {
  late List<Gift> offer;
  int? opened;
  late final AnimationController _in = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));
  late final AnimationController _idle = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))
    ..repeat();
  late final AnimationController _open = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));

  Gift? get picked => opened == null ? null : offer[opened!];

  /// The offer leads with its rarest gift; the boxes hide which is which.
  List<Gift> _shuffled() => AppScope.read(context).giftOffer()..shuffle(Random());

  @override
  void initState() {
    super.initState();
    offer = _shuffled();
    _in.forward();
    _open.addStatusListener((s) {
      if (s == AnimationStatus.completed && mounted) setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final lang = AppScope.read(context).lang;
      Sound.I.play(Sfx.unlock);
      Sound.I.say([Speech(tr('giftBox', lang), lang)]);
    });
  }

  @override
  void dispose() {
    _in.dispose();
    _idle.dispose();
    _open.dispose();
    super.dispose();
  }

  void _pick(int i) {
    if (opened != null) return;
    final st = AppScope.read(context);
    final g = offer[i];
    st.pickGift(g.id);
    setState(() => opened = i);
    Sound.I.play(Sfx.pop);
    _open.forward();
    Future.delayed(const Duration(milliseconds: 1000), () {
      if (!mounted) return;
      Sound.I.play(Sfx.win);
      final lang = st.lang;
      Sound.I.say([
        Speech(
          _t(
            lang,
            'Wah! ${resolveText(g.name, lang)}!',
            'Wow! ${resolveText(g.name, lang)}!',
            '哇!${resolveText(g.name, lang)}!',
          ),
          lang,
        ),
      ]);
    });
  }

  void _again() {
    setState(() {
      opened = null;
      offer = _shuffled();
    });
    _open.reset();
    _in.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final lang = st.lang;
    final sc = uiScale(context);
    final done = _open.isCompleted;
    return Scaffold(
      body: _TreasureBackground(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, c) {
              final box = min(c.maxWidth / 4.0, c.maxHeight * 0.5);
              return Stack(
                children: [
                  Column(
                    children: [
                      SizedBox(height: 12 * sc),
                      SizedBox(
                        height: 50 * sc,
                        child: FittedBox(
                          child: Text(
                            picked == null
                                ? '🎁 ${tr('giftBox', lang)}'
                                : _t(lang, '✨ Hadiah baru! ✨', '✨ New gift! ✨', '✨ 新礼物! ✨'),
                            style: txt(
                              38 * sc,
                              color: Colors.white,
                            ).copyWith(shadows: const [Shadow(color: Color(0xFFFFC107), blurRadius: 16)]),
                          ),
                        ),
                      ),
                      Expanded(child: picked == null ? _boxes(box) : _reveal(box, c)),
                      SizedBox(
                        height: 70 * sc,
                        child: done
                            ? Wrap(
                                spacing: 18 * sc,
                                runSpacing: 10 * sc,
                                alignment: WrapAlignment.center,
                                children: [
                                  _Pill(
                                    text: _t(lang, 'Lihat koleksi', 'See collection', '看收藏'),
                                    icon: '🏆',
                                    color: Palette.yellow,
                                    onTap: () => Navigator.of(context).pushReplacement(
                                      MaterialPageRoute(builder: (_) => CollectionScreen(focus: picked?.id)),
                                    ),
                                  ),
                                  if (st.giftsPending > 0)
                                    _Pill(
                                      text: _t(
                                        lang,
                                        'Buka lagi (${st.giftsPending})',
                                        'Open another (${st.giftsPending})',
                                        '再开一个(${st.giftsPending})',
                                      ),
                                      icon: '🎁',
                                      color: Palette.pink,
                                      onTap: _again,
                                    )
                                  else
                                    _Pill(
                                      text: _t(lang, 'Teruskan', 'Continue', '继续'),
                                      icon: '▶️',
                                      color: Palette.green,
                                      onTap: () => Navigator.of(context).pop(),
                                    ),
                                ],
                              )
                            : null,
                      ),
                    ],
                  ),
                  Positioned(
                    left: 12 * sc,
                    top: 10 * sc,
                    child: RoundButton(icon: Icons.close_rounded, onTap: () => Navigator.of(context).pop()),
                  ),
                  if (done) const Positioned.fill(child: IgnorePointer(child: Confetti())),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _boxes(double size) {
    return Center(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < offer.length; i++)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: size * 0.12),
              child: AnimatedBuilder(
                animation: Listenable.merge([_in, _idle]),
                builder: (context, child) {
                  final t = Curves.elasticOut.transform(((_in.value - i * 0.15) / 0.7).clamp(0.0, 1.0));
                  // each box hops in turn, so they look alive and tappable
                  final hop = sin(((_idle.value * 3 - i) % 3).clamp(0.0, 1.0) * pi);
                  return Transform.translate(
                    offset: Offset(0, -hop * size * 0.06),
                    child: Transform.scale(scale: t, child: child),
                  );
                },
                child: Bouncy(
                  onTap: () => _pick(i),
                  child: GiftBox(size: size, colors: _boxColors[i % _boxColors.length]),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _reveal(double size, BoxConstraints c) {
    final g = picked!;
    final i = opened!;
    return AnimatedBuilder(
      animation: _open,
      builder: (context, _) {
        final v = _open.value;
        final shake = v < 0.28 ? sin(v / 0.28 * pi * 8) * 0.09 * (1 - v / 0.28) : 0.0;
        final lid = ((v - 0.28) / 0.2).clamp(0.0, 1.0);
        final grow = Curves.elasticOut.transform(((v - 0.42) / 0.58).clamp(0.0, 1.0));
        final boxFade = 1 - ((v - 0.48) / 0.2).clamp(0.0, 1.0);
        final others = 1 - (v / 0.25).clamp(0.0, 1.0);
        final cardW = min(size * 1.1, c.maxHeight * 0.55);
        return Stack(
          alignment: Alignment.center,
          children: [
            // the other two boxes sink away (back into the pool)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var j = 0; j < offer.length; j++)
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: size * 0.12),
                    child: Opacity(
                      opacity: j == i ? boxFade : others,
                      child: Transform.translate(
                        offset: Offset(0, j == i ? 0 : (1 - others) * size * 0.4),
                        child: Transform.rotate(
                          angle: j == i ? shake : 0,
                          child: GiftBox(size: size, colors: _boxColors[j % _boxColors.length], lid: j == i ? lid : 0),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            if (grow > 0)
              Transform.scale(
                scale: grow,
                child: SizedBox(
                  width: cardW * 2.2,
                  height: cardW * 2.2,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned.fill(child: GloryRays(color: GiftRank.light(g.rankIndex), rays: 16)),
                      GiftCard(gift: g, width: cardW),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text, required this.icon, required this.color, required this.onTap});
  final String text;
  final String icon;
  final Color color;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final sc = uiScale(context);
    return Bouncy(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 22 * sc, vertical: 10 * sc),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(40),
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 8, offset: Offset(0, 4))],
        ),
        child: Text('$icon  $text', style: txt(22 * sc, color: Palette.ink)),
      ),
    );
  }
}

/// Info card for one gift: big picture, name, rank stars and one short line.
/// Says the name and the line out loud.
void showGiftInfo(BuildContext context, Gift g, bool owned) {
  final lang = AppScope.read(context).lang;
  final name = resolveText(g.name, lang);
  final line = owned ? resolveText(g.info ?? '', lang) : tr('giftLocked', lang);
  Sound.I.say([if (owned) Speech(name, lang), if (line.isNotEmpty) Speech(line, lang)]);
  showDialog<void>(
    context: context,
    barrierColor: const Color(0xCC120B30),
    builder: (ctx) {
      final size = MediaQuery.sizeOf(ctx);
      final sc = uiScale(ctx);
      final h = min(size.height * 0.78, 380.0 * sc.clamp(1.0, 1.4));
      final w = min(size.width * 0.86, h * 1.75);
      final r = g.rankIndex;
      return Center(
        child: GestureDetector(
          onTap: () => Navigator.of(ctx).pop(),
          child: Material(
            color: Colors.transparent,
            child: Container(
              width: w,
              height: h,
              padding: EdgeInsets.all(h * 0.06),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(h * 0.1),
                gradient: owned
                    ? LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [GiftRank.light(r), GiftRank.dark(r)],
                      )
                    : const LinearGradient(colors: [Color(0xFF37305E), Color(0xFF2A2350)]),
                border: Border.all(color: Colors.white, width: 4),
                boxShadow: [BoxShadow(color: GiftRank.light(r).withValues(alpha: 0.6), blurRadius: 30)],
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: h * 0.82,
                    height: h * 0.82,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        if (owned) Positioned.fill(child: GloryRays(color: Colors.white, rays: 12)),
                        GiftIcon(g, size: h * 0.7, silhouette: !owned),
                      ],
                    ),
                  ),
                  SizedBox(width: h * 0.05),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '${'★' * (r + 1)}  ${GiftRank.name(r, lang)}',
                          style: txt(h * 0.06, color: Colors.white.withValues(alpha: 0.9)),
                        ),
                        SizedBox(height: h * 0.02),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            owned ? name : '? ? ?',
                            style: txt(h * 0.12, color: Colors.white).copyWith(
                              shadows: const [Shadow(color: Color(0x88000000), blurRadius: 4, offset: Offset(0, 2))],
                            ),
                          ),
                        ),
                        SizedBox(height: h * 0.04),
                        Text(line, style: txt(h * 0.07, weight: 500, color: Colors.white)),
                        SizedBox(height: h * 0.06),
                        Bouncy(
                          onTap: () => Sound.I.say([if (owned) Speech(name, lang), Speech(line, lang)]),
                          child: Container(
                            padding: EdgeInsets.all(h * 0.03),
                            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                            child: Icon(Icons.volume_up_rounded, size: h * 0.09, color: Palette.ink),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

/// Raef's collection: the night-park scene with Raef wearing and using every
/// gift, filling the screen. Pinch or the +/- buttons zoom; tapping a gift
/// (on Raef or in the park) opens its info card. All cards are one tap away.
class CollectionScreen extends StatefulWidget {
  const CollectionScreen({super.key, this.focus});

  /// Open at the place of this gift (the one just picked).
  final String? focus;
  @override
  State<CollectionScreen> createState() => _CollectionScreenState();
}

class _CollectionScreenState extends State<CollectionScreen> with TickerProviderStateMixin {
  late final AnimationController _bob = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))
    ..repeat();
  final _zoom = TransformationController();
  late final AnimationController _zoomAnim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 350),
  );
  Animation<Matrix4>? _zoomTween;
  Size _view = Size.zero;
  Size _stage = Size.zero;
  int? _place;

  // swipe left/right to change place (only when not zoomed in)
  final _pointers = <int>{};
  Offset? _swipeStart;
  DateTime _swipeAt = DateTime.now();

  static const maxZoom = 4.0;

  @override
  void initState() {
    super.initState();
    _zoomAnim.addListener(() {
      if (_zoomTween != null) _zoom.value = _zoomTween!.value;
    });
  }

  @override
  void dispose() {
    _bob.dispose();
    _zoom.dispose();
    _zoomAnim.dispose();
    super.dispose();
  }

  /// Matrix that shows the stage at [scale] with stage point [focus] in the middle of the screen.
  Matrix4 _matrixFor(double scale, Offset focus) {
    var dx = _view.width / 2 - focus.dx * scale;
    var dy = _view.height / 2 - focus.dy * scale;
    dx = dx.clamp(_view.width - _stage.width * scale, 0.0);
    dy = dy.clamp(_view.height - _stage.height * scale, 0.0);
    return Matrix4.identity()
      ..translate(dx, dy)
      ..scale(scale);
  }

  void _animateTo(Matrix4 m) {
    _zoomTween = Matrix4Tween(
      begin: _zoom.value,
      end: m,
    ).animate(CurvedAnimation(parent: _zoomAnim, curve: Curves.easeOut));
    _zoomAnim.forward(from: 0);
  }

  void _zoomBy(double f) {
    final m = _zoom.value;
    final scale = m.getMaxScaleOnAxis();
    final next = (scale * f).clamp(1.0, maxZoom);
    // keep the middle of the screen where it is
    final centre = _zoom.toScene(Offset(_view.width / 2, _view.height / 2));
    _animateTo(_matrixFor(next, centre));
  }

  /// Start with the bottom of the place in view (toys stand there); only sky is cut.
  Matrix4 get _home => _matrixFor(1, Offset(_stage.width / 2, _stage.height));

  void _reset(Size view, Size stage) {
    _view = view;
    _stage = stage;
    _zoom.value = _home;
  }

  void _goTo(int i, List<GiftPlace> places) {
    if (places.isEmpty) return;
    i = (i + places.length) % places.length;
    final lang = AppScope.read(context).lang;
    Sound.I.play(Sfx.tap);
    Sound.I.say([Speech(resolveText(places[i].name, lang), lang)]);
    _zoomAnim.stop();
    setState(() {
      _place = i;
      _zoom.value = _home;
    });
  }

  void _onUp(PointerUpEvent e, List<GiftPlace> places) {
    final start = _swipeStart;
    final multi = _pointers.length > 1;
    _pointers.remove(e.pointer);
    if (_pointers.isEmpty) _swipeStart = null;
    if (start == null || multi) return;
    if (_zoom.value.getMaxScaleOnAxis() > 1.05) return; // zoomed in: the finger pans instead
    final d = e.position - start;
    final quick = DateTime.now().difference(_swipeAt).inMilliseconds < 700;
    if (quick && d.dx.abs() > max(60.0, _view.width * 0.1) && d.dx.abs() > d.dy.abs() * 2) {
      _goTo((_place ?? 0) + (d.dx < 0 ? 1 : -1), places);
    }
  }

  void _openAll(BuildContext context) {
    final st = AppScope.read(context);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF241B52),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SizedBox(
        height: MediaQuery.sizeOf(ctx).height * 0.86,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 8, 0),
              child: Row(
                children: [
                  Text('🃏 ${tr('allGifts', st.lang)}', style: txt(22, color: Colors.white)),
                  const Spacer(),
                  Text('${st.gifts.length} / ${st.adventure.gifts.length}', style: txt(20, color: Palette.yellow)),
                  const SizedBox(width: 8),
                  RoundButton(icon: Icons.close_rounded, size: 40, onTap: () => Navigator.of(ctx).pop()),
                ],
              ),
            ),
            Expanded(
              child: _Grid(
                all: st.adventure.gifts,
                owned: st.gifts.toSet(),
                onTap: (g, owned) => showGiftInfo(ctx, g, owned),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final lang = st.lang;
    final sc = uiScale(context);
    final all = st.adventure.gifts;
    final places = st.adventure.places;
    final owned = all.where((g) => st.gifts.contains(g.id)).toList();
    if (_place == null) {
      final at = all.where((g) => g.id == widget.focus).firstOrNull?.placeId;
      _place = max(0, places.indexWhere((p) => p.id == at));
    }
    final place = places.isEmpty ? null : places[_place!.clamp(0, places.length - 1)];
    final here = owned.where((g) => g.placeId == place?.id).toList();
    final btn = 48 * sc.clamp(1.0, 1.3);
    return Scaffold(
      backgroundColor: const Color(0xFF0E1B4D),
      body: LayoutBuilder(
        builder: (context, c) {
          // The 2:1 stage covers the whole screen; zooming in goes up to 4x.
          final view = Size(c.maxWidth, c.maxHeight);
          final stage = view.width / view.height > _Scene.aspect
              ? Size(view.width, view.width / _Scene.aspect)
              : Size(view.height * _Scene.aspect, view.height);
          if (view != _view || stage != _stage) _reset(view, stage);
          return Stack(
            fit: StackFit.expand,
            children: [
              Positioned.fill(
                child: Listener(
                  onPointerDown: (e) {
                    _pointers.add(e.pointer);
                    if (_pointers.length == 1) {
                      _swipeStart = e.position;
                      _swipeAt = DateTime.now();
                    }
                  },
                  onPointerUp: (e) => _onUp(e, places),
                  onPointerCancel: (e) {
                    _pointers.remove(e.pointer);
                    if (_pointers.isEmpty) _swipeStart = null;
                  },
                  child: InteractiveViewer(
                    transformationController: _zoom,
                    constrained: false,
                    minScale: 1,
                    maxScale: maxZoom,
                    boundaryMargin: EdgeInsets.zero,
                    child: SizedBox.fromSize(
                      size: stage,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        child: place == null
                            ? const SizedBox.expand()
                            : _Scene(
                                key: ValueKey(place.id),
                                place: place,
                                here: here,
                                worn: owned.where((g) => g.wear != null).toList(),
                                bob: _bob,
                                onTap: (g) => showGiftInfo(context, g, true),
                                onRaef: () => Sound.I.say([
                                  Speech(_t(lang, 'Hai! Ini Ra-iif!', "Hi! I'm Raef!", '你好!我是Raef!'), lang),
                                ]),
                              ),
                      ),
                    ),
                  ),
                ),
              ),
              // top bar: back, the place tabs, gift button, all cards
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(12 * sc, 8 * sc, 12 * sc, 0),
                    child: Row(
                      children: [
                        RoundButton(
                          icon: Icons.arrow_back_rounded,
                          size: btn,
                          onTap: () => Navigator.of(context).pop(),
                        ),
                        SizedBox(width: 10 * sc),
                        Expanded(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              for (var i = 0; i < places.length; i++)
                                Flexible(
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(horizontal: 4 * sc),
                                    child: _PlaceTab(
                                      place: places[i],
                                      icon: all.where((g) => g.id == places[i].icon).firstOrNull,
                                      have: owned.where((g) => g.placeId == places[i].id).length,
                                      total: all.where((g) => g.placeId == places[i].id).length,
                                      selected: places[i] == place,
                                      height: btn,
                                      lang: lang,
                                      onTap: () => _goTo(i, places),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        SizedBox(width: 10 * sc),
                        GiftButton(
                          pending: st.giftsPending,
                          size: btn,
                          onTap: () => st.giftsPending > 0
                              ? Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GiftPickScreen()))
                              : Sound.I.say([Speech(giftHint(st), lang)]),
                        ),
                        SizedBox(width: 8 * sc),
                        RoundButton(
                          icon: Icons.grid_view_rounded,
                          size: btn,
                          color: Palette.yellow,
                          onTap: () => _openAll(context),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              // zoom buttons for fingers that can't pinch yet
              Positioned(
                right: 12 * sc,
                bottom: 12 * sc,
                child: SafeArea(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      RoundButton(icon: Icons.add_rounded, size: btn * 0.9, onTap: () => _zoomBy(1.6)),
                      SizedBox(height: 8 * sc),
                      RoundButton(icon: Icons.remove_rounded, size: btn * 0.9, onTap: () => _zoomBy(1 / 1.6)),
                    ],
                  ),
                ),
              ),
              if (here.isEmpty)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 16 * sc,
                  child: Center(
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: 16 * sc, vertical: 8 * sc),
                      decoration: BoxDecoration(color: Colors.black38, borderRadius: BorderRadius.circular(20)),
                      child: Text(
                        owned.isEmpty
                            ? _t(
                                lang,
                                '⭐⭐ = 🎁  Main dan baca untuk kumpul bintang!',
                                '⭐⭐ = 🎁  Play and read to collect stars!',
                                '⭐⭐ = 🎁  玩游戏、读书,收集星星!',
                              )
                            : _t(
                                lang,
                                '🎁  Hadiah untuk tempat ini akan datang!',
                                '🎁  Gifts for this place are coming!',
                                '🎁  这里的礼物快来了!',
                              ),
                        style: txt(18 * sc, color: Colors.white),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// A place tab in the collection's top bar: its picture, short name and how
/// many of its gifts Raef has.
class _PlaceTab extends StatelessWidget {
  const _PlaceTab({
    required this.place,
    required this.icon,
    required this.have,
    required this.total,
    required this.selected,
    required this.height,
    required this.lang,
    required this.onTap,
  });
  final GiftPlace place;
  final Gift? icon;
  final int have;
  final int total;
  final bool selected;
  final double height;
  final String lang;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF4A2E1C);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: height,
        constraints: BoxConstraints(maxWidth: height * 3.4),
        padding: EdgeInsets.symmetric(horizontal: height * 0.12),
        decoration: BoxDecoration(
          color: selected ? Palette.yellow : Colors.white.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(height / 2),
          border: Border.all(color: selected ? ink : Colors.transparent, width: 3),
          boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 6, offset: Offset(0, 2))],
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) GiftIcon(icon!, size: height * 0.72),
              SizedBox(width: height * 0.1),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(resolveText(place.short, lang), style: txt(height * 0.34, color: ink)),
                  SizedBox(height: height * 0.06),
                  DoneDots(done: have, total: total, size: height * 0.16),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One place of the collection: a 2:1 stage with its own background. Raef
/// stands in the middle; gifts stand where gifts.json `place` puts them
/// (x = centre, y = bottom, both fractions of the stage; s = size, fraction of its height).
class _Scene extends StatelessWidget {
  const _Scene({
    super.key,
    required this.place,
    required this.here,
    required this.worn,
    required this.bob,
    required this.onTap,
    required this.onRaef,
  });
  final GiftPlace place;
  final List<Gift> here;
  final List<Gift> worn;
  final Animation<double> bob;
  final void Function(Gift) onTap;
  final VoidCallback onRaef;

  static const aspect = 2.0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth;
        final h = c.maxHeight;
        Widget placed(Gift g) {
          final p = g.place!;
          final s = (p['s'] as num).toDouble() * h;
          return Positioned(
            left: (p['x'] as num).toDouble() * w - s / 2,
            top: (p['y'] as num).toDouble() * h - s,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onTap(g),
              child: GiftIcon(g, size: s),
            ),
          );
        }

        const raefFoot = 0.92;
        final ground = [...here]..sort((a, b) => (a.place!['y'] as num).compareTo(b.place!['y'] as num));
        final back = ground.where((g) => (g.place!['y'] as num) <= raefFoot).toList();
        final front = ground.where((g) => (g.place!['y'] as num) > raefFoot).toList();
        final raefH = h * 0.6;
        return Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned.fill(child: Image.asset('assets/${place.bg}', fit: BoxFit.fill)),
            if (place.dark) Positioned(left: 0, right: 0, top: 0, height: h * 0.42, child: const Sparkles(count: 40)),
            for (final g in back) placed(g),
            AnimatedBuilder(
              animation: bob,
              builder: (context, child) => Positioned(
                left: w * place.raefX - raefH * RaefDressed.aspect / 2,
                top: h * raefFoot - raefH - sin(bob.value * 2 * pi).abs() * h * 0.012,
                child: child!,
              ),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (d) {
                  final g = RaefDressed.wornAt(d.localPosition, raefH, worn);
                  g != null ? onTap(g) : onRaef();
                },
                child: RaefDressed(height: raefH, worn: worn),
              ),
            ),
            for (final g in front) placed(g),
          ],
        );
      },
    );
  }
}

class _Grid extends StatelessWidget {
  const _Grid({required this.all, required this.owned, required this.onTap});
  final List<Gift> all;
  final Set<String> owned;
  final void Function(Gift, bool) onTap;
  @override
  Widget build(BuildContext context) {
    final sorted = [...all]..sort((a, b) => b.rankIndex.compareTo(a.rankIndex));
    return LayoutBuilder(
      builder: (context, c) {
        final cols = max(5, (c.maxWidth / 120).floor());
        final cw = (c.maxWidth - 24 - (cols - 1) * 10) / cols;
        return SingleChildScrollView(
          padding: const EdgeInsets.all(12),
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final g in sorted)
                GestureDetector(
                  onTap: () => onTap(g, owned.contains(g.id)),
                  child: GiftCard(gift: g, width: cw, owned: owned.contains(g.id), glow: false),
                ),
            ],
          ),
        );
      },
    );
  }
}
