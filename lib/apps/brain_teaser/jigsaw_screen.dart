import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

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

/// Loads a picture as a ui.Image (for cutting into pieces).
class PictureLoader {
  static final Map<String, ui.Image> _cache = {};
  static ui.Image? cached(String asset) => _cache[asset];
  static Future<ui.Image> load(String asset) {
    final hit = _cache[asset];
    if (hit != null) return Future.value(hit);
    final done = Completer<ui.Image>();
    final stream = AssetImage(asset).resolve(ImageConfiguration.empty);
    late final ImageStreamListener l;
    l = ImageStreamListener(
      (info, _) {
        _cache[asset] = info.image;
        if (!done.isCompleted) done.complete(info.image);
        stream.removeListener(l);
      },
      onError: (e, s) {
        if (!done.isCompleted) done.completeError(e, s);
        stream.removeListener(l);
      },
    );
    stream.addListener(l);
    return done.future;
  }
}

/// Wooden tray on the left (60%), piece dock on the right (40%). Drag a piece
/// near its slot and it snaps in; or tap a piece, then tap its slot.
class JigsawScreen extends StatefulWidget {
  const JigsawScreen({super.key, required this.def});
  final JigsawDef def;
  @override
  State<JigsawScreen> createState() => _JigsawScreenState();
}

class _JigsawScreenState extends State<JigsawScreen> with TickerProviderStateMixin {
  static const _lift = 26.0; // piece rides this far above the finger
  static const _liftScale = 1.12;

  ui.Image? _img;
  late JigsawLevel _level;
  late JigsawCut _cut;
  late List<int> _dock; // piece ids (r * cols + c), in dock order
  final Set<int> _placed = {};
  int? _selected;
  int? _hint;
  int _hints = 0;
  int? _drag;
  Offset _dragPos = Offset.zero;
  bool _lifted = false;
  int? _justPlaced;
  bool _peek = false;
  bool _finished = false;
  int _cheer = 0;
  final Map<int, int> _shake = {};
  final Map<int, GlobalKey> _dockKeys = {};
  final _rootKey = GlobalKey();
  final _dockScroll = ScrollController();
  Timer? _peekTimer;

  // A piece flying (snap in, glide back, or tap-tap).
  late final AnimationController _fly;
  late final AnimationController _pulse;
  int? _flyId;
  Offset _flyFrom = Offset.zero, _flyTo = Offset.zero;
  double _flyS0 = 1, _flyS1 = 1;
  Curve _flyCurve = Curves.easeOut;
  VoidCallback? _flyDone;

  // Geometry, set each build.
  Rect _board = Rect.zero;
  Size _cell = Size.zero;
  double _dockScale = 0.8;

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
        st.puzzles.jigsawLevel(widget.def.level) ??
        JigsawLevel.fromJson({'level': widget.def.level, 'cols': 3, 'rows': 2});
    _cut = JigsawCut(_level.cols, _level.rows, widget.def.seed);
    _dock = List.generate(_cut.count(), (i) => i)..shuffle(Random(widget.def.seed));
    for (final i in _dock) {
      _dockKeys[i] = GlobalKey();
    }
    final asset = 'assets/${widget.def.image}';
    _img = PictureLoader.cached(asset);
    if (_img == null) {
      PictureLoader.load(asset).then((im) {
        if (mounted) setState(() => _img = im);
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _sayIt());
  }

  @override
  void dispose() {
    _fly.dispose();
    _pulse.dispose();
    _dockScroll.dispose();
    _peekTimer?.cancel();
    super.dispose();
  }

  void _sayIt() {
    if (!mounted) return;
    final lang = AppScope.read(context).lang;
    Sound.I.say([Speech(resolveText(widget.def.title, lang), lang), Speech(tr('jigsawPlay', lang), lang)]);
  }

  int _c(int id) => id % _level.cols;
  int _r(int id) => id ~/ _level.cols;
  Offset _slotCentre(int id) => _board.topLeft + Offset((_c(id) + 0.5) * _cell.width, (_r(id) + 0.5) * _cell.height);

  Offset _toLocal(Offset global) {
    final box = _rootKey.currentContext?.findRenderObject() as RenderBox?;
    return box == null ? global : box.globalToLocal(global);
  }

  Offset? _dockCentre(int id) {
    final ctx = _dockKeys[id]?.currentContext;
    final box = ctx?.findRenderObject() as RenderBox?;
    if (box == null || !box.attached) return null;
    return _toLocal(box.localToGlobal(box.size.center(Offset.zero)));
  }

  void _flyPiece(int id, Offset from, Offset to, double s0, double s1, int ms, Curve curve, VoidCallback done) {
    setState(() {
      _flyId = id;
      _flyFrom = from;
      _flyTo = to;
      _flyS0 = s0;
      _flyS1 = s1;
      _flyCurve = curve;
      _flyDone = done;
    });
    _fly.duration = Duration(milliseconds: ms);
    _fly.forward(from: 0);
  }

  void _place(int id) {
    setState(() {
      _placed.add(id);
      _justPlaced = id;
      if (_selected == id) _selected = null;
      if (_hint == id) _hint = null;
    });
    Sound.I.play(Sfx.clack);
    if (_placed.length == _cut.count()) {
      _finish();
    } else if (_placed.length % 4 == 0) {
      setState(() => _cheer++);
    }
  }

  void _returnToDock(int id, Offset from, double s0) {
    final to = _dockCentre(id) ?? from;
    _flyPiece(id, from, to, s0, _dockScale, 300, Curves.easeOut, () => setState(() {}));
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
    final target = _slotCentre(id);
    if ((centre - target).distance <= _cell.width * 0.42) {
      _flyPiece(id, centre, target, _liftScale, 1, 150, Curves.easeOutBack, () => _place(id));
    } else {
      _returnToDock(id, centre, _liftScale);
    }
  }

  // ---- tap-tap
  void _tapPiece(int id) {
    if (_finished) return;
    setState(() => _selected = _selected == id ? null : id);
    Sound.I.play(Sfx.tap);
  }

  void _tapBoard(Offset local) {
    final id = _selected;
    if (id == null || _finished || _flyId != null) return;
    final p = local - _board.topLeft;
    final c = (p.dx / _cell.width).floor(), r = (p.dy / _cell.height).floor();
    if (c == _c(id) && r == _r(id)) {
      final from = _dockCentre(id) ?? _slotCentre(id);
      setState(() => _selected = null);
      _flyPiece(id, from, _slotCentre(id), _dockScale, 1, 350, Curves.easeInOut, () => _place(id));
    } else {
      Sound.I.play(Sfx.tap);
      setState(() => _shake[id] = (_shake[id] ?? 0) + 1);
    }
  }

  // ---- hint and peek
  void _useHint() {
    if (_finished) return;
    final left = _dock.where((i) => !_placed.contains(i)).toList();
    if (left.isEmpty) return;
    final id = _hint ?? left.first;
    setState(() {
      if (_hint == null) _hints++;
      _hint = id;
      _shake[id] = (_shake[id] ?? 0) + 1;
    });
    Sound.I.play(Sfx.pop);
    final ctx = _dockKeys[id]?.currentContext;
    if (ctx != null) Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 300), alignment: 0.3);
  }

  void _usePeek() {
    _peekTimer?.cancel();
    setState(() => _peek = true);
    _peekTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _peek = false);
    });
  }

  Future<void> _finish() async {
    _finished = true;
    Sound.I.play(correctSounds[Random().nextInt(correctSounds.length)]);
    await Future.delayed(const Duration(milliseconds: 1800));
    if (!mounted) return;
    final st = AppScope.read(context);
    final lang = st.lang;
    final stars = _hints == 0 ? 3 : (_hints <= 2 ? 2 : 1);
    final all = st.puzzles.jigsaws;
    final i = all.indexWhere((m) => m.id == widget.def.id);
    final next = i >= 0 && i + 1 < all.length ? all[i + 1] : null;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => PuzzleDoneScreen(
          title: resolveText(widget.def.title, lang),
          stars: stars,
          record: (s) => s.recordJigsaw(widget.def.id, stars).isNotEmpty ? tr('levelOpened', s.lang) : null,
          again: () => JigsawScreen(def: widget.def),
          next: next == null ? null : () => JigsawScreen(def: next),
          extra: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.asset('assets/${widget.def.image}', height: 120),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final sc = uiScale(context).clamp(1.0, 1.3);
    final lang = st.lang;
    final inLevel = st.puzzles.jigsaws.where((j) => j.level == widget.def.level).toList();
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
          PillButton(
            icon: '💡',
            label: tr('hint', lang),
            onTap: _useHint,
            active: _hint != null,
            compact: MediaQuery.sizeOf(context).width < 1000,
          ),
          SizedBox(width: 8 * sc),
          PillButton(
            icon: '🖼️',
            label: tr('peek', lang),
            onTap: _usePeek,
            active: _peek,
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
            Expanded(child: LayoutBuilder(builder: (context, box) => _play(box.biggest, sc))),
          ],
        ),
      ),
    );
  }

  Widget _play(Size size, double sc) {
    final img = _img;
    final aspect = img == null ? 4 / 3 : img.width / img.height;
    final pad = 10.0 * sc;
    final trayW = size.width * 0.6;
    final dockW = size.width - trayW;
    final frame = 12.0 * sc;
    // Leave room round the board for tabs of the edge pieces' neighbours.
    final availW = trayW - pad * 2 - frame * 2;
    final availH = size.height - pad * 2 - frame * 2;
    final bw = min(availW, availH * aspect);
    final bh = bw / aspect;
    _cell = Size(bw / _level.cols, bh / _level.rows);
    final trayRect = Rect.fromLTWH(pad, pad, trayW - pad * 2, size.height - pad * 2);
    _board = Rect.fromCenter(center: trayRect.center, width: bw, height: bh);
    final tab = JigsawCut.tabFor(_cell);
    final boxW = _cell.width + tab * 2, boxH = _cell.height + tab * 2;
    final dockInner = dockW - pad * 2 - 16 * sc;
    final dockInnerH = size.height - pad * 2 - 16 * sc - 6;
    // Pick the column count that shows EVERY piece without scrolling, as big as possible.
    final total = _level.cols * _level.rows;
    var item = dockInner;
    _dockScale = 0;
    for (var k = 1; k <= 4; k++) {
      final w = (dockInner - 8 * sc * (k - 1)) / k;
      final rows = (total / k).ceil();
      final hEach = (dockInnerH - 8 * sc * (rows - 1)) / rows;
      final scale = min(0.8, min(w / boxW, hEach / boxH));
      if (scale > _dockScale) {
        _dockScale = scale;
        item = w;
      }
    }

    Widget piece(int id, double scale, {bool lifted = false, bool glow = false}) => CustomPaint(
      size: Size(boxW * scale, boxH * scale),
      painter: PiecePainter(
        img: img,
        cut: _cut,
        c: _c(id),
        r: _r(id),
        cell: _cell,
        board: Size(bw, bh),
        scale: scale,
        lifted: lifted,
        glow: glow ? Palette.blue : null,
      ),
    );

    final dockItems = [
      for (final id in _dock)
        if (!_placed.contains(id)) id,
    ];
    final hiding = <int>{if (_drag != null) _drag!, if (_flyId != null) _flyId!};

    return Stack(
      key: _rootKey,
      children: [
        // Wooden tray.
        Positioned.fromRect(
          rect: trayRect,
          child: Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFFE9C48F), Color(0xFFD7A868)]),
              borderRadius: BorderRadius.circular(18 * sc),
              border: Border.all(color: const Color(0xFFB98545), width: 3),
              boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 6, offset: Offset(0, 3))],
            ),
          ),
        ),
        Positioned.fromRect(
          rect: _board.inflate(tab),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) => _tapBoard(_toLocal(d.globalPosition)),
            child: AnimatedBuilder(
              animation: _pulse,
              builder: (_, _) => CustomPaint(
                painter: BoardPainter(
                  img: img,
                  cut: _cut,
                  cell: _cell,
                  tab: tab,
                  ghost: _level.ghost,
                  placed: {
                    for (final p in _placed)
                      if (p != _justPlaced) p,
                  },
                  hint: _hint,
                  pulse: _pulse.value,
                ),
              ),
            ),
          ),
        ),
        // The piece that just snapped in: a little spring.
        if (_justPlaced != null)
          Positioned(
            left: _slotCentre(_justPlaced!).dx - boxW / 2,
            top: _slotCentre(_justPlaced!).dy - boxH / 2,
            child: IgnorePointer(
              child: TweenAnimationBuilder<double>(
                key: ValueKey(_justPlaced),
                tween: Tween(begin: 1.08, end: 1),
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutBack,
                onEnd: () => setState(() => _justPlaced = null),
                builder: (_, s, child) => Transform.scale(scale: s, child: child),
                child: piece(_justPlaced!, 1),
              ),
            ),
          ),
        // Peek: the whole picture fades in over the tray.
        Positioned.fromRect(
          rect: _board,
          child: IgnorePointer(
            child: AnimatedOpacity(
              opacity: _peek ? 1 : 0,
              duration: const Duration(milliseconds: 300),
              child: img == null
                  ? const SizedBox()
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: RawImage(image: img, fit: BoxFit.fill),
                    ),
            ),
          ),
        ),
        // Piece dock.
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
            child: img == null
                ? const Center(child: CircularProgressIndicator(color: Colors.white))
                : SingleChildScrollView(
                    controller: _dockScroll,
                    child: Wrap(
                      spacing: 8 * sc,
                      runSpacing: 8 * sc,
                      alignment: WrapAlignment.center,
                      children: [
                        for (final id in dockItems)
                          SizedBox(
                            key: _dockKeys[id],
                            width: item,
                            height: boxH * _dockScale,
                            child: Center(
                              child: Opacity(
                                opacity: hiding.contains(id) ? 0 : 1,
                                child: Shake(
                                  trigger: _shake[id] ?? 0,
                                  child: GestureDetector(
                                    onTap: () => _tapPiece(id),
                                    onPanStart: (d) => _dragStart(id, d),
                                    onPanUpdate: _dragUpdate,
                                    onPanEnd: (_) => _dragEnd(),
                                    onPanCancel: _dragEnd,
                                    child: AnimatedBuilder(
                                      animation: _pulse,
                                      builder: (_, child) => Transform.scale(
                                        scale: id == _hint ? 1 + 0.06 * _pulse.value : 1,
                                        child: child,
                                      ),
                                      child: piece(id, _dockScale, glow: id == _selected || id == _hint),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
          ),
        ),
        // The piece under the finger: lifted, bigger, above the fingertip.
        if (_drag != null)
          Positioned(
            left: _dragPos.dx - boxW * _liftScale / 2,
            top: _dragPos.dy - (_lifted ? _lift : 0) - boxH * _liftScale / 2,
            child: IgnorePointer(child: piece(_drag!, _liftScale, lifted: true)),
          ),
        if (_flyId != null)
          AnimatedBuilder(
            animation: _fly,
            builder: (_, _) {
              final t = _flyCurve.transform(_fly.value);
              final p = Offset.lerp(_flyFrom, _flyTo, t)!;
              final s = ui.lerpDouble(_flyS0, _flyS1, t.clamp(0.0, 1.0))!;
              return Positioned(
                left: p.dx - boxW * s / 2,
                top: p.dy - boxH * s / 2,
                child: IgnorePointer(child: piece(_flyId!, s, lifted: true)),
              );
            },
          ),
        Positioned.fill(
          child: RaefCelebratePop(tick: _cheer, height: 160 * sc),
        ),
        if (_finished) const Positioned.fill(child: IgnorePointer(child: Confetti())),
      ],
    );
  }
}

/// One piece, cut from the picture.
class PiecePainter extends CustomPainter {
  PiecePainter({
    required this.img,
    required this.cut,
    required this.c,
    required this.r,
    required this.cell,
    required this.board,
    this.scale = 1,
    this.lifted = false,
    this.glow,
  });
  final ui.Image? img;
  final JigsawCut cut;
  final int c, r;
  final Size cell, board;
  final double scale;
  final bool lifted;
  final Color? glow;

  @override
  void paint(Canvas canvas, Size size) {
    final tab = JigsawCut.tabFor(cell);
    canvas.save();
    canvas.scale(scale);
    final path = cut.piecePath(c, r, cell, Offset(tab, tab));
    canvas.drawShadow(path, Colors.black, lifted ? 8 : 3, false);
    if (glow != null) {
      canvas.drawPath(
        path,
        Paint()
          ..color = glow!
          ..style = PaintingStyle.stroke
          ..strokeWidth = 10 / scale
          ..strokeJoin = StrokeJoin.round,
      );
    }
    canvas.save();
    canvas.clipPath(path);
    final im = img;
    if (im == null) {
      canvas.drawPaint(Paint()..color = const Color(0xFFEEE3CF));
    } else {
      final dst = Rect.fromLTWH(tab - c * cell.width, tab - r * cell.height, board.width, board.height);
      canvas.drawImageRect(
        im,
        Rect.fromLTWH(0, 0, im.width.toDouble(), im.height.toDouble()),
        dst,
        Paint()..filterQuality = FilterQuality.medium,
      );
    }
    canvas.restore();
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2 / scale,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant PiecePainter o) =>
      o.img != img || o.scale != scale || o.lifted != lifted || o.glow != glow || o.cell != cell;
}

/// The recessed board: ghost picture, grooves where pieces go, placed pieces
/// and the hint glow.
class BoardPainter extends CustomPainter {
  BoardPainter({
    required this.img,
    required this.cut,
    required this.cell,
    required this.tab,
    required this.ghost,
    required this.placed,
    required this.hint,
    required this.pulse,
  });
  final ui.Image? img;
  final JigsawCut cut;
  final Size cell;
  final double tab;
  final double ghost;
  final Set<int> placed;
  final int? hint;
  final double pulse;

  @override
  void paint(Canvas canvas, Size size) {
    final board = Rect.fromLTWH(tab, tab, cell.width * cut.cols, cell.height * cut.rows);
    canvas.drawRRect(
      RRect.fromRectAndRadius(board.inflate(3), const Radius.circular(8)),
      Paint()..color = const Color(0xFFF6E7CC),
    );
    final im = img;
    final src = im == null ? Rect.zero : Rect.fromLTWH(0, 0, im.width.toDouble(), im.height.toDouble());
    if (im != null && ghost > 0) {
      canvas.drawImageRect(im, src, board, Paint()..color = Color.fromRGBO(0, 0, 0, ghost));
    }
    final groove = Paint()
      ..color = const Color(0xFFB98545).withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (var r = 0; r < cut.rows; r++) {
      for (var c = 0; c < cut.cols; c++) {
        final o = Offset(tab + c * cell.width, tab + r * cell.height);
        final path = cut.piecePath(c, r, cell, o);
        final id = r * cut.cols + c;
        if (placed.contains(id) && im != null) {
          canvas.save();
          canvas.clipPath(path);
          canvas.drawImageRect(im, src, board, Paint()..filterQuality = FilterQuality.medium);
          canvas.restore();
          canvas.drawPath(
            path,
            Paint()
              ..color = Colors.white.withValues(alpha: 0.35)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1,
          );
        } else {
          canvas.drawPath(path, groove);
        }
        if (id == hint) {
          canvas.drawPath(
            path,
            Paint()
              ..color = Palette.yellow.withValues(alpha: 0.5 + 0.5 * pulse)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 5 + 3 * pulse,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant BoardPainter o) => true;
}
