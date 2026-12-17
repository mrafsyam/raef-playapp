import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:raef_playapp/apps/puzzle_common.dart';
import 'package:raef_playapp/core/app_state.dart';
import 'package:raef_playapp/core/audio.dart';
import 'package:raef_playapp/core/models.dart';
import 'package:raef_playapp/core/puzzles.dart';
import 'package:raef_playapp/core/strings.dart';
import 'package:raef_playapp/core/theme.dart';
import 'package:raef_playapp/widgets/common.dart';
import 'package:raef_playapp/widgets/raef.dart';

/// An emoji picture, optionally turned (degrees).
class EmojiPic extends StatelessWidget {
  const EmojiPic({super.key, required this.emoji, required this.size, this.angle = 0});
  final String emoji;
  final double size;
  final double angle;
  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: angle * pi / 180,
    child: SizedBox(
      width: size,
      height: size,
      child: FittedBox(child: Text(emoji, style: const TextStyle(fontSize: 100, height: 1.15))),
    ),
  );
}

/// The same picture painted as a solid shadow (optionally with a soft coloured glow).
class Silhouette extends StatelessWidget {
  const Silhouette({super.key, required this.emoji, required this.size, this.glow, this.color});
  final String emoji;
  final double size;
  final Color? glow;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final pic = EmojiPic(emoji: emoji, size: size);
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        if (glow != null)
          ImageFiltered(
            imageFilter: ui.ImageFilter.blur(sigmaX: size * 0.05, sigmaY: size * 0.05),
            child: ColorFiltered(
              colorFilter: ColorFilter.mode(glow!, BlendMode.srcIn),
              child: Transform.scale(scale: 1.1, child: pic),
            ),
          ),
        ColorFiltered(colorFilter: ColorFilter.mode(color ?? const Color(0xE63A3540), BlendMode.srcIn), child: pic),
      ],
    );
  }
}

/// Shadow Match (Padanan Bayang): the scene with dark shadows on the left,
/// the colour pictures on the right. Drag (or tap, then tap) a picture onto
/// its shadow. In the age-5 challenge the pictures arrive tilted and are
/// turned 45° per tap with the ↻ button; one that is nearly upright
/// straightens itself when it is dropped on the right shadow.
class ShadowScreen extends StatefulWidget {
  const ShadowScreen({super.key, required this.def});
  final ShadowDef def;
  @override
  State<ShadowScreen> createState() => _ShadowScreenState();
}

class _ShadowScreenState extends State<ShadowScreen> with TickerProviderStateMixin {
  static const _lift = 26.0;

  late ShadowLevel _level;
  late List<int> _dock; // item indexes in dock order
  late List<int> _turn; // current turn of each piece in degrees (not normalised, so it animates forwards)
  final Set<int> _placed = {};
  int? _parked; // on its own shadow, waiting to be turned upright
  int? _selected;
  int? _hint;
  int _hints = 0;
  int _wrong = 0;
  int? _drag;
  Offset _dragPos = Offset.zero;
  bool _lifted = false;
  int? _justPlaced;
  bool _finished = false;
  int _cheer = 0;
  final Map<int, int> _shake = {}; // dock pieces
  final Map<int, int> _shadowShake = {};
  final Map<int, GlobalKey> _dockKeys = {};
  final _rootKey = GlobalKey();

  late final AnimationController _fly;
  late final AnimationController _pulse;
  int? _flyId;
  Offset _flyFrom = Offset.zero, _flyTo = Offset.zero;
  double _flyS0 = 1, _flyS1 = 1, _flyA0 = 0, _flyA1 = 0;
  Curve _flyCurve = Curves.easeOut;
  VoidCallback? _flyDone;

  // Geometry, set each build.
  Rect _board = Rect.zero;
  double _size = 60; // shadow size on the board
  double _dockSize = 60; // picture size in the dock

  List<ShadowItem> get _items => widget.def.items;

  @override
  void initState() {
    super.initState();
    _fly = AnimationController(vsync: this)
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed) {
          final done = _flyDone;
          setState(() {
            _flyId = null;
            _flyDone = null;
          });
          done?.call();
        }
      });
    _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 800))..repeat(reverse: true);
    final st = AppScope.read(context);
    _level =
        st.puzzles.shadowLevel(widget.def.level) ?? ShadowLevel.fromJson({'level': widget.def.level, 'size': 0.25});
    _turn = [for (final it in _items) it.tilt];
    _dock = List.generate(_items.length, (i) => i)..shuffle(Random(widget.def.id.hashCode));
    for (final i in _dock) {
      _dockKeys[i] = GlobalKey();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _sayIt());
  }

  @override
  void dispose() {
    _fly.dispose();
    _pulse.dispose();
    super.dispose();
  }

  void _sayIt() {
    if (!mounted) return;
    final lang = AppScope.read(context).lang;
    Sound.I.say([Speech(resolveText(widget.def.title, lang), lang), Speech(tr('shadowPlay', lang), lang)]);
  }

  int _off(int id) => angleDiff(_turn[id], 0); // how far from upright, in (-180, 180]
  bool _nearlyUpright(int id) => _off(id).abs() <= 45;

  Offset _spot(int id) => _board.topLeft + Offset(_items[id].x * _board.width, _items[id].y * _board.height);

  Offset _toLocal(Offset global) {
    final box = _rootKey.currentContext?.findRenderObject() as RenderBox?;
    return box == null ? global : box.globalToLocal(global);
  }

  Offset? _dockCentre(int id) {
    final box = _dockKeys[id]?.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.attached) return null;
    return _toLocal(box.localToGlobal(box.size.center(Offset.zero)));
  }

  void _flyPiece(
    int id, {
    required Offset from,
    required Offset to,
    required double s0,
    required double s1,
    required double a0,
    required double a1,
    int ms = 300,
    Curve curve = Curves.easeOut,
    required VoidCallback done,
  }) {
    setState(() {
      _flyId = id;
      _flyFrom = from;
      _flyTo = to;
      _flyS0 = s0;
      _flyS1 = s1;
      _flyA0 = a0;
      _flyA1 = a1;
      _flyCurve = curve;
      _flyDone = done;
    });
    _fly.duration = Duration(milliseconds: ms);
    _fly.forward(from: 0);
  }

  void _say(ShadowItem it) {
    final lang = AppScope.read(context).lang;
    final first = lang == 'en' ? 'en' : 'ms';
    final second = first == 'en' ? 'ms' : 'en';
    Sound.I.say([Speech(it.word(first), first), Speech(it.word(second), second)]);
  }

  void _place(int id) {
    setState(() {
      _placed.add(id);
      _justPlaced = id;
      if (_parked == id) _parked = null;
      if (_selected == id) _selected = null;
      if (_hint == id) _hint = null;
    });
    Sound.I.play(Sfx.pop);
    _say(_items[id]);
    if (_placed.length == _items.length) {
      _finish();
    } else if (_placed.length == 3) {
      setState(() => _cheer++);
    }
  }

  /// Snap: the nearest multiple of 360 to the current turn, so it straightens the short way.
  int _upright(int id) => _turn[id] - _off(id);

  /// The piece reached its own shadow at [from] with scale [s0].
  void _arrive(int id, Offset from, double s0) {
    final a = _turn[id].toDouble();
    if (_nearlyUpright(id)) {
      final up = _upright(id);
      _flyPiece(
        id,
        from: from,
        to: _spot(id),
        s0: s0,
        s1: 1,
        a0: a,
        a1: up.toDouble(),
        ms: 200,
        curve: Curves.easeOutBack,
        done: () {
          _turn[id] = up;
          _place(id);
        },
      );
    } else {
      // Right shadow, wrong way round: it waits there to be turned.
      _flyPiece(
        id,
        from: from,
        to: _spot(id),
        s0: s0,
        s1: 1,
        a0: a,
        a1: a,
        ms: 200,
        done: () {
          setState(() => _parked = id);
          Sound.I.play(Sfx.tap);
          final lang = AppScope.read(context).lang;
          Sound.I.say([Speech(tr('shadowTurn', lang), lang)]);
        },
      );
    }
  }

  void _goHome(int id, Offset from, double s0) {
    final to = _dockCentre(id) ?? from;
    final a = _turn[id].toDouble();
    _flyPiece(id, from: from, to: to, s0: s0, s1: _dockSize / _size, a0: a, a1: a, done: () => setState(() {}));
  }

  /// Which shadow is under [p] (nearest within reach), or null.
  int? _shadowAt(Offset p) {
    int? best;
    var bestD = double.infinity;
    for (var i = 0; i < _items.length; i++) {
      if (_placed.contains(i) || i == _parked) continue;
      final d = (_spot(i) - p).distance;
      if (d < _size * 0.62 && d < bestD) {
        best = i;
        bestD = d;
      }
    }
    return best;
  }

  void _wrongShadow(int id, int shadow, Offset from, double s0) {
    _wrong++;
    Sound.I.play(Sfx.tap);
    setState(() => _shadowShake[shadow] = (_shadowShake[shadow] ?? 0) + 1);
    _goHome(id, from, s0);
  }

  // ---- drag
  void _dragStart(int id, DragStartDetails d) {
    if (_finished || _flyId != null) return;
    setState(() {
      _drag = id;
      _dragPos = _toLocal(d.globalPosition);
      _lifted = false;
      _selected = null;
    });
    Sound.I.play(Sfx.tap);
  }

  void _dragUpdate(DragUpdateDetails d) {
    if (_drag == null) return;
    setState(() {
      _dragPos = _toLocal(d.globalPosition);
      _lifted = true;
    });
  }

  void _dragEnd() {
    final id = _drag;
    if (id == null) return;
    final centre = _dragPos - Offset(0, _lifted ? _lift : 0);
    setState(() => _drag = null);
    final s0 = 1.1;
    final target = _shadowAt(centre);
    if (target == id) {
      _arrive(id, centre, s0);
    } else if (target != null) {
      _wrongShadow(id, target, centre, s0);
    } else {
      _goHome(id, centre, s0);
    }
  }

  // ---- tap-tap
  void _tapPiece(int id) {
    if (_finished) return;
    setState(() => _selected = _selected == id ? null : id);
    Sound.I.play(Sfx.tap);
  }

  void _tapShadow(int shadow) {
    final id = _selected;
    if (id == null || _finished || _flyId != null) return;
    final from = _dockCentre(id) ?? _spot(shadow);
    setState(() => _selected = null);
    if (shadow == id) {
      _arrive(id, from, _dockSize / _size);
    } else {
      _wrongShadow(id, shadow, from, _dockSize / _size);
    }
  }

  // ---- turning
  void _turnPiece(int id) {
    if (_finished || _flyId != null) return;
    Sound.I.play(Sfx.tap);
    setState(() => _turn[id] += 45);
    if (_parked == id && _off(id) == 0) {
      Future.delayed(const Duration(milliseconds: 260), () {
        if (mounted && _parked == id) _place(id);
      });
    }
  }

  void _useHint() {
    if (_finished) return;
    final left = _dock.where((i) => !_placed.contains(i)).toList();
    if (left.isEmpty) return;
    final id = _parked ?? _hint ?? _selected ?? left.first;
    setState(() {
      if (_hint == null) _hints++;
      _hint = id;
      _shake[id] = (_shake[id] ?? 0) + 1;
      // In the challenge the hint also turns the piece the right way up.
      if (_off(id) != 0) _turn[id] = _upright(id);
    });
    Sound.I.play(Sfx.pop);
    if (_parked == id) {
      Future.delayed(const Duration(milliseconds: 300), () {
        if (mounted && _parked == id) _place(id);
      });
    }
  }

  Future<void> _finish() async {
    _finished = true;
    Sound.I.play(correctSounds[Random().nextInt(correctSounds.length)]);
    await Future.delayed(const Duration(milliseconds: 2200));
    if (!mounted) return;
    final st = AppScope.read(context);
    final lang = st.lang;
    final stars = (_hints == 0 && _wrong <= 1) ? 3 : ((_hints <= 1 && _wrong <= 3) ? 2 : 1);
    final all = st.puzzles.shadows;
    final i = all.indexWhere((m) => m.id == widget.def.id);
    final next = i >= 0 && i + 1 < all.length ? all[i + 1] : null;
    final d = widget.def;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => PuzzleDoneScreen(
          title: resolveText(d.title, lang),
          stars: stars,
          record: (s) => s.recordShadow(d.id, stars).isNotEmpty ? tr('levelOpened', s.lang) : null,
          again: () => ShadowScreen(def: d),
          next: next == null ? null : () => ShadowScreen(def: next),
          extra: Text(d.items.map((x) => x.emoji).join(' '), style: const TextStyle(fontSize: 40)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final sc = uiScale(context).clamp(1.0, 1.3);
    final lang = st.lang;
    final inLevel = st.puzzles.shadows.where((j) => j.level == widget.def.level).toList();
    final idx = inLevel.indexWhere((j) => j.id == widget.def.id) + 1;
    final btn = 44 * sc;
    final top = Container(
      padding: EdgeInsets.symmetric(horizontal: 8 * sc, vertical: 4 * sc),
      decoration: const BoxDecoration(
        color: Color(0xFFF3E2C4),
        border: Border(bottom: BorderSide(color: Color(0xFFD7B98A), width: 2)),
      ),
      child: Row(
        children: [
          RoundButton(icon: Icons.close_rounded, size: btn, onTap: () => confirmQuit(context)),
          SizedBox(width: 10 * sc),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                children: [
                  Text(resolveText(widget.def.title, lang), style: txt(19 * sc, weight: 700)),
                  SizedBox(width: 10 * sc),
                  DoneDots(done: idx, total: inLevel.length, size: 12 * sc),
                ],
              ),
            ),
          ),
          SizedBox(width: 8 * sc),
          PillButton(
            icon: '💡',
            label: tr('hint', lang),
            onTap: _useHint,
            active: _hint != null,
            compact: MediaQuery.sizeOf(context).width < 1000,
          ),
          SizedBox(width: 8 * sc),
          RoundButton(icon: Icons.volume_up_rounded, color: Palette.yellow, size: btn, onTap: _sayIt),
        ],
      ),
    );
    return Scaffold(
      backgroundColor: const Color(0xFFFBF3E4),
      body: SafeArea(
        child: Column(
          children: [
            top,
            Expanded(child: LayoutBuilder(builder: (context, box) => _play(box.biggest, sc, lang))),
          ],
        ),
      ),
    );
  }

  Widget _piece(int id, double size, {double? angle, bool lifted = false, bool glow = false}) {
    final pic = EmojiPic(emoji: _items[id].emoji, size: size, angle: angle ?? _turn[id].toDouble());
    if (!lifted && !glow) return pic;
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          if (glow) BoxShadow(color: Palette.blue.withValues(alpha: 0.55), blurRadius: 18, spreadRadius: 2),
          if (lifted) const BoxShadow(color: Color(0x33000000), blurRadius: 16, offset: Offset(0, 10)),
        ],
      ),
      child: pic,
    );
  }

  Widget _label(ShadowItem it, String lang, double sc) {
    final first = lang == 'en' ? it.en : it.ms;
    final second = lang == 'en' ? it.ms : it.en;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 7 * sc, vertical: 1 * sc),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10 * sc),
        border: Border.all(color: Palette.green, width: 2),
      ),
      child: Text(
        first == second ? first : '$first · $second',
        maxLines: 1,
        softWrap: false,
        style: txt(11.5 * sc, weight: 700, color: const Color(0xFF3B2A1A)),
      ),
    );
  }

  Widget _play(Size size, double sc, String lang) {
    final pad = 10.0 * sc;
    final trayW = size.width * 0.62;
    final dockW = size.width - trayW;
    final frame = 8.0 * sc;
    final availW = trayW - pad * 2 - frame * 2;
    final availH = size.height - pad * 2 - frame * 2;
    const aspect = 16 / 9;
    final bw = min(availW, availH * aspect);
    final bh = bw / aspect;
    final trayRect = Rect.fromLTWH(pad, pad, trayW - pad * 2, size.height - pad * 2);
    _board = Rect.fromCenter(center: trayRect.center, width: bw, height: bh);
    _size = _level.size * bh;

    // Dock: 2 columns of cards.
    final n = _items.length;
    final rows = (n / 2).ceil();
    // Inside the dock: 8 px padding and a 3 px border on each side (+1 for rounding).
    final dockInnerW = dockW - pad - 2 * (8 * sc + 3) - 1;
    final dockInnerH = size.height - pad * 2 - 2 * (8 * sc + 3) - 1;
    final gap = 8 * sc;
    final cardW = (dockInnerW - gap) / 2;
    final cardH = min(cardW * 0.9, (dockInnerH - gap * (rows - 1)) / rows - 1);
    _dockSize = min(cardW, cardH) * 0.7;

    final hiding = <int>{if (_drag != null) _drag!, if (_flyId != null) _flyId!};
    final glow = _level.glow ? const Color(0xFFFFC94A) : null;

    return Stack(
      key: _rootKey,
      children: [
        // Wooden frame + the illustrated scene.
        Positioned.fromRect(
          rect: _board.inflate(frame),
          child: Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFFE9C48F), Color(0xFFD7A868)]),
              borderRadius: BorderRadius.circular(16 * sc),
              border: Border.all(color: const Color(0xFFB98545), width: 3),
              boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 6, offset: Offset(0, 3))],
            ),
          ),
        ),
        Positioned.fromRect(
          rect: _board,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8 * sc),
            child: Image.asset(widget.def.image, fit: BoxFit.fill),
          ),
        ),
        // Shadows (and the pictures already matched).
        for (var i = 0; i < n; i++) ..._spotWidgets(i, sc, lang, glow),
        // Dock.
        Positioned(
          left: trayW,
          top: pad,
          width: dockW - pad,
          bottom: pad,
          child: Container(
            padding: EdgeInsets.all(8 * sc),
            decoration: BoxDecoration(
              color: const Color(0xFFC99A5F),
              borderRadius: BorderRadius.circular(18 * sc),
              border: Border.all(color: const Color(0xFFA07038), width: 3),
            ),
            child: Center(
              child: Wrap(
                spacing: gap,
                runSpacing: gap,
                alignment: WrapAlignment.center,
                children: [for (final id in _dock) _dockCard(id, cardW, cardH, sc, hidden: hiding.contains(id))],
              ),
            ),
          ),
        ),
        // The picture under the finger: board size, above the fingertip.
        if (_drag != null)
          Positioned(
            left: _dragPos.dx - _size * 1.1 / 2,
            top: _dragPos.dy - (_lifted ? _lift : 0) - _size * 1.1 / 2,
            child: IgnorePointer(child: _piece(_drag!, _size * 1.1, lifted: true)),
          ),
        if (_flyId != null)
          AnimatedBuilder(
            animation: _fly,
            builder: (_, _) {
              final t = _flyCurve.transform(_fly.value);
              final p = Offset.lerp(_flyFrom, _flyTo, t)!;
              final s = ui.lerpDouble(_flyS0, _flyS1, t.clamp(0.0, 1.0))! * _size;
              final a = ui.lerpDouble(_flyA0, _flyA1, t.clamp(0.0, 1.0))!;
              return Positioned(
                left: p.dx - s / 2,
                top: p.dy - s / 2,
                child: IgnorePointer(child: _piece(_flyId!, s, angle: a, lifted: true)),
              );
            },
          ),
        Positioned.fill(
          child: RaefCelebratePop(tick: _cheer, height: 150 * sc),
        ),
        if (_finished) const Positioned.fill(child: IgnorePointer(child: Confetti())),
      ],
    );
  }

  List<Widget> _spotWidgets(int i, double sc, String lang, Color? glow) {
    final c = _spot(i);
    final s = _size;
    final box = Rect.fromCenter(center: c, width: s * 1.3, height: s * 1.3);
    final placed = _placed.contains(i);
    final out = <Widget>[];
    // A soft light patch so the shadow reads on any background.
    out.add(
      Positioned.fromRect(
        rect: box,
        child: IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: widget.def.dark
                    ? [
                        const Color(0xFFFFF6DC).withValues(alpha: placed ? 0.45 : 0.9),
                        const Color(0xFFFFF6DC).withValues(alpha: placed ? 0.3 : 0.75),
                        const Color(0xFFFFF6DC).withValues(alpha: 0),
                      ]
                    : [Colors.white.withValues(alpha: placed ? 0.35 : 0.55), Colors.white.withValues(alpha: 0)],
                stops: widget.def.dark ? const [0, 0.6, 1] : null,
              ),
            ),
          ),
        ),
      ),
    );
    if (placed) {
      out.add(
        Positioned.fromRect(
          rect: Rect.fromCenter(center: c, width: s, height: s),
          child: IgnorePointer(
            child: TweenAnimationBuilder<double>(
              key: ValueKey('placed$i'),
              tween: Tween(begin: i == _justPlaced ? 1.25 : 1, end: 1),
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutBack,
              builder: (_, k, child) => Transform.scale(scale: k, child: child),
              child: _piece(i, s, angle: 0),
            ),
          ),
        ),
      );
      // Word label under the picture, kept inside the board.
      final lw = min(s * 2.6, _board.width * 0.4);
      final lx = (c.dx - lw / 2).clamp(_board.left + 2, _board.right - lw - 2).toDouble();
      final ly = min(c.dy + s * 0.44, _board.bottom - 24 * sc);
      out.add(
        Positioned(
          left: lx,
          width: lw,
          top: ly,
          child: IgnorePointer(
            child: Center(
              child: FittedBox(fit: BoxFit.scaleDown, child: _label(_items[i], lang, sc)),
            ),
          ),
        ),
      );
      return out;
    }
    final hint = _hint == i;
    out.add(
      Positioned.fromRect(
        rect: box,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _tapShadow(i),
          child: Shake(
            trigger: _shadowShake[i] ?? 0,
            child: Center(
              child: AnimatedBuilder(
                animation: _pulse,
                builder: (_, _) => Silhouette(
                  emoji: _items[i].emoji,
                  size: s,
                  glow: hint ? Palette.yellow.withValues(alpha: 0.6 + 0.4 * _pulse.value) : glow,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    if (_parked == i) {
      // Waiting on its shadow to be turned: dashed ring + pulsing ↻.
      out.add(
        Positioned.fromRect(
          rect: box,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _turnPiece(i),
            child: AnimatedBuilder(
              animation: _pulse,
              builder: (_, child) =>
                  CustomPaint(painter: _RingPainter(Palette.blue, 0.6 + 0.4 * _pulse.value), child: child),
              child: Center(
                child: AnimatedRotation(
                  turns: _turn[i] / 360,
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutBack,
                  child: _piece(i, s, angle: 0),
                ),
              ),
            ),
          ),
        ),
      );
      out.add(
        Positioned(
          left: box.right - 30 * sc,
          top: box.top - 6 * sc,
          child: AnimatedBuilder(
            animation: _pulse,
            builder: (_, child) => Transform.scale(scale: 1 + 0.15 * _pulse.value, child: child),
            child: _TurnButton(size: 40 * sc, onTap: () => _turnPiece(i)),
          ),
        ),
      );
    }
    return out;
  }

  Widget _dockCard(int id, double w, double h, double sc, {required bool hidden}) {
    final done = _placed.contains(id) || _parked == id;
    final tilted = _off(id) != 0;
    final selected = _selected == id || _hint == id;
    return SizedBox(
      key: _dockKeys[id],
      width: w,
      height: h,
      child: Opacity(
        opacity: done ? 0 : (hidden ? 0.25 : 1),
        child: IgnorePointer(
          ignoring: done,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: Shake(
                  trigger: _shake[id] ?? 0,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    dragStartBehavior: DragStartBehavior.down,
                    onTap: () => _tapPiece(id),
                    onPanStart: (d) => _dragStart(id, d),
                    onPanUpdate: _dragUpdate,
                    onPanEnd: (_) => _dragEnd(),
                    onPanCancel: _dragEnd,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF8EC),
                        borderRadius: BorderRadius.circular(14 * sc),
                        border: Border.all(
                          color: selected ? Palette.blue : const Color(0xFFE6CFA8),
                          width: selected ? 4 : 2,
                        ),
                        boxShadow: const [BoxShadow(color: Color(0xFF8E6234), offset: Offset(0, 3))],
                      ),
                      alignment: Alignment.center,
                      child: AnimatedRotation(
                        turns: _turn[id] / 360,
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutBack,
                        child: EmojiPic(emoji: _items[id].emoji, size: _dockSize),
                      ),
                    ),
                  ),
                ),
              ),
              if (tilted)
                Positioned(
                  right: -6 * sc,
                  top: -6 * sc,
                  child: _TurnButton(size: 36 * sc, onTap: () => _turnPiece(id)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TurnButton extends StatelessWidget {
  const _TurnButton({required this.size, required this.onTap});
  final double size;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.all(4), // a bigger hit area than it looks
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: Palette.blue,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 4, offset: Offset(0, 2))],
        ),
        child: Icon(Icons.refresh_rounded, color: Colors.white, size: size * 0.62),
      ),
    ),
  );
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.color, this.alpha);
  final Color color;
  final double alpha;
  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide / 2 - 3;
    final c = size.center(Offset.zero);
    final p = Paint()
      ..color = color.withValues(alpha: alpha)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;
    const n = 18;
    for (var i = 0; i < n; i++) {
      final a0 = i * 2 * pi / n;
      canvas.drawArc(Rect.fromCircle(center: c, radius: r), a0, pi / n, false, p);
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter o) => o.alpha != alpha;
}
