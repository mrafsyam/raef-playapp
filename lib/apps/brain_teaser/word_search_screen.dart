import 'package:flutter/gestures.dart';
import 'dart:math';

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

const _bands = [Color(0xFF81C784), Color(0xFF64B5F6), Color(0xFFFFB74D), Color(0xFFBA68C8)];

/// Find the words: drag across a word (→ or ↓), or tap its first then last letter.
class WordSearchScreen extends StatefulWidget {
  const WordSearchScreen({super.key, required this.def});
  final WordSearchDef def;
  @override
  State<WordSearchScreen> createState() => _WordSearchScreenState();
}

class _WordSearchScreenState extends State<WordSearchScreen> with SingleTickerProviderStateMixin {
  final List<WordSpot> _found = [];
  (int, int)? _start;
  List<(int, int)> _line = [];
  (int, int)? _anchor; // tap-tap first letter
  WordSpot? _hint;
  int _hints = 0;
  int _shake = 0;
  int _cheer = 0;
  bool _finished = false;
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 700))..repeat(reverse: true);
    WidgetsBinding.instance.addPostFrameCallback((_) => _sayIt());
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  void _sayIt() {
    if (!mounted) return;
    final lang = AppScope.read(context).lang;
    Sound.I.say([Speech(tr('wordHello', lang), lang)]);
  }

  int get _n => widget.def.size;

  (int, int)? _cellAt(Offset p, double cell) {
    final r = (p.dy / cell).floor(), c = (p.dx / cell).floor();
    if (r < 0 || c < 0 || r >= _n || c >= _n) return null;
    return (r, c);
  }

  List<(int, int)> _clip(List<(int, int)> l) => [
    for (final x in l)
      if (x.$1 >= 0 && x.$2 >= 0 && x.$1 < _n && x.$2 < _n) x,
  ];

  void _try(List<(int, int)> line) {
    if (line.length < 2) return;
    final w = widget.def.match(line.first, line.last);
    if (w != null && !_found.contains(w)) {
      setState(() {
        _found.add(w);
        if (_hint == w) _hint = null;
        _cheer++;
      });
      Sound.I.play(correctSounds[Random().nextInt(correctSounds.length)]);
      Sound.I.say([Speech(w.say, widget.def.lang)]);
      if (_found.length == widget.def.words.length) _finish();
    } else if (w == null) {
      Sound.I.play(Sfx.tap);
      setState(() => _shake++);
    }
  }

  void _panStart(Offset p, double cell) {
    if (_finished) return;
    final c = _cellAt(p, cell);
    setState(() {
      _anchor = null;
      _start = c;
      _line = c == null ? [] : [c];
    });
  }

  void _panUpdate(Offset p, double cell) {
    final s = _start;
    if (s == null) return;
    // Forgiving: use the raw position, clamped into the grid, so going a bit outside still counts.
    final r = (p.dy / cell).floor().clamp(0, _n - 1), c = (p.dx / cell).floor().clamp(0, _n - 1);
    final line = _clip(snapLine(s, (r, c)));
    if (line.length != _line.length || (line.isNotEmpty && line.last != _line.last)) setState(() => _line = line);
  }

  void _panEnd() {
    final line = _line;
    setState(() {
      _start = null;
      _line = [];
    });
    if (line.length >= 2) _try(line);
  }

  void _tap(Offset p, double cell) {
    if (_finished) return;
    final c = _cellAt(p, cell);
    if (c == null) return;
    final a = _anchor;
    Sound.I.play(Sfx.tap);
    if (a == null || a == c) {
      setState(() => _anchor = a == c ? null : c);
      return;
    }
    if (a.$1 == c.$1 || a.$2 == c.$2) {
      final line = snapLine(a, c);
      final hit = widget.def.match(line.first, line.last);
      setState(() => _anchor = hit == null ? c : null);
      _try(line);
    } else {
      setState(() => _anchor = c);
    }
  }

  void _useHint() {
    if (_finished) return;
    final left = widget.def.words.where((w) => !_found.contains(w)).toList();
    if (left.isEmpty) return;
    setState(() {
      if (_hint == null) _hints++;
      _hint ??= left.first;
    });
    Sound.I.play(Sfx.pop);
    Sound.I.say([Speech(_hint!.say, widget.def.lang)]);
  }

  Future<void> _finish() async {
    _finished = true;
    await Future.delayed(const Duration(milliseconds: 1400));
    if (!mounted) return;
    final st = AppScope.read(context);
    final stars = _hints == 0 ? 3 : (_hints == 1 ? 2 : 1);
    final all = st.puzzles.wordSearchesFor(st.lang);
    final i = all.indexWhere((m) => m.id == widget.def.id);
    final next = i >= 0 && i + 1 < all.length ? all[i + 1] : null;
    final d = widget.def;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => PuzzleDoneScreen(
          title: d.words.map((w) => w.word).join(' · '),
          stars: stars,
          giftIcon: '🔤',
          doneCount: (s) => s.wordSearchesDone,
          record: (s) => s.recordWordSearch(d.id, stars).isNotEmpty ? tr('levelOpened', s.lang) : null,
          again: () => WordSearchScreen(def: d),
          next: next == null ? null : () => WordSearchScreen(def: next),
          extra: Text(d.words.map((w) => w.pic).join(' '), style: const TextStyle(fontSize: 40)),
          speech: [for (final w in d.words) Speech(w.say, d.lang)],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sc = uiScale(context).clamp(1.0, 1.3);
    final btn = 48 * sc;
    final d = widget.def;
    final bank = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final w in d.words)
          Padding(
            padding: EdgeInsets.symmetric(vertical: 4 * sc),
            child: _BankWord(
              word: w,
              found: _found.contains(w),
              color: _found.contains(w) ? _bands[_found.indexOf(w) % _bands.length] : null,
              onTap: () => Sound.I.say([Speech(w.say, d.lang)]),
            ),
          ),
        SizedBox(height: 6 * sc),
        Center(
          child: Text('${_found.length} / ${d.words.length} ✔', style: txt(18 * sc, color: Palette.green)),
        ),
      ],
    );
    return Scaffold(
      body: SkyBackground(
        top: const Color(0xFF8EC5F5),
        bottom: const Color(0xFFDDEFFF),
        child: SafeArea(
          child: Stack(
            children: [
              Row(
                children: [
                  Padding(
                    padding: EdgeInsets.all(8 * sc),
                    child: Column(
                      children: [
                        RoundButton(icon: Icons.close_rounded, size: btn, onTap: () => confirmQuit(context)),
                        const Spacer(),
                        RoundButton(icon: Icons.volume_up_rounded, color: Palette.yellow, size: btn, onTap: _sayIt),
                        SizedBox(height: 10 * sc),
                        RoundButton(
                          icon: Icons.lightbulb_rounded,
                          color: _hint != null ? Palette.yellow : Colors.white,
                          size: btn,
                          onTap: _useHint,
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.all(10 * sc),
                      child: LayoutBuilder(
                        builder: (context, c) {
                          final side = min(c.maxWidth, c.maxHeight);
                          final cell = side / _n;
                          return Center(
                            child: Shake(
                              trigger: _shake,
                              child: Container(
                                width: side,
                                height: side,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(18 * sc),
                                  boxShadow: const [
                                    BoxShadow(color: Color(0x22000000), blurRadius: 8, offset: Offset(0, 4)),
                                  ],
                                ),
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  // Start the line where the finger touched, not where the drag was noticed.
                                  dragStartBehavior: DragStartBehavior.down,
                                  onPanStart: (e) => _panStart(e.localPosition, cell),
                                  onPanUpdate: (e) => _panUpdate(e.localPosition, cell),
                                  onPanEnd: (_) => _panEnd(),
                                  onPanCancel: _panEnd,
                                  onTapUp: (e) => _tap(e.localPosition, cell),
                                  child: AnimatedBuilder(
                                    animation: _pulse,
                                    builder: (_, _) => CustomPaint(
                                      painter: _GridPainter(
                                        def: d,
                                        found: _found,
                                        line: _line,
                                        anchor: _anchor,
                                        hint: _hint,
                                        pulse: _pulse.value,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 190 * sc,
                    child: Padding(padding: EdgeInsets.fromLTRB(0, 8 * sc, 12 * sc, 8 * sc), child: bank),
                  ),
                ],
              ),
              Positioned.fill(
                child: RaefCelebratePop(tick: _cheer, height: 150 * sc),
              ),
              if (_finished) const Positioned.fill(child: IgnorePointer(child: Confetti())),
            ],
          ),
        ),
      ),
    );
  }
}

class _BankWord extends StatelessWidget {
  const _BankWord({required this.word, required this.found, required this.color, required this.onTap});
  final WordSpot word;
  final bool found;
  final Color? color;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final sc = uiScale(context).clamp(1.0, 1.3);
    return Bouncy(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: EdgeInsets.symmetric(horizontal: 10 * sc, vertical: 6 * sc),
        decoration: BoxDecoration(
          color: found ? color!.withValues(alpha: 0.35) : Colors.white,
          borderRadius: BorderRadius.circular(16 * sc),
          border: Border.all(color: found ? color! : Colors.black12, width: 3),
        ),
        child: Row(
          children: [
            Text(word.pic, style: TextStyle(fontSize: 26 * sc)),
            SizedBox(width: 8 * sc),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  word.word,
                  style: txt(
                    24 * sc,
                    weight: 700,
                    color: Palette.ink,
                  ).copyWith(decoration: found ? TextDecoration.lineThrough : null, decorationThickness: 3),
                ),
              ),
            ),
            if (found) Icon(Icons.check_circle_rounded, color: Palette.green, size: 24 * sc),
          ],
        ),
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  _GridPainter({
    required this.def,
    required this.found,
    required this.line,
    required this.anchor,
    required this.hint,
    required this.pulse,
  });
  final WordSearchDef def;
  final List<WordSpot> found;
  final List<(int, int)> line;
  final (int, int)? anchor;
  final WordSpot? hint;
  final double pulse;

  @override
  void paint(Canvas canvas, Size size) {
    final n = def.size;
    final cell = size.width / n;
    Offset centre((int, int) rc) => Offset((rc.$2 + 0.5) * cell, (rc.$1 + 0.5) * cell);
    void band(List<(int, int)> cells, Color color) {
      if (cells.isEmpty) return;
      final a = centre(cells.first), b = centre(cells.last);
      canvas.drawLine(
        a,
        b,
        Paint()
          ..color = color
          ..strokeWidth = cell * 0.78
          ..strokeCap = StrokeCap.round,
      );
    }

    // Letter tiles.
    final tile = Paint()..color = const Color(0xFFFFFBEF);
    final edge = Paint()
      ..color = const Color(0xFFE2D6B8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (var r = 0; r < n; r++) {
      for (var c = 0; c < n; c++) {
        final rect = RRect.fromRectAndRadius(
          Rect.fromLTWH(c * cell, r * cell, cell, cell).deflate(cell * 0.06),
          Radius.circular(cell * 0.18),
        );
        canvas.drawRRect(rect, tile);
        canvas.drawRRect(rect, edge);
      }
    }
    for (var i = 0; i < found.length; i++) {
      band(found[i].cells, _bands[i % _bands.length].withValues(alpha: 0.55));
    }
    if (line.isNotEmpty) band(line, const Color(0x663D8BFD));
    if (anchor != null) {
      canvas.drawCircle(centre(anchor!), cell * 0.42, Paint()..color = const Color(0x663D8BFD));
    }
    if (hint != null) {
      canvas.drawCircle(
        centre(hint!.cells.first),
        cell * (0.38 + 0.06 * pulse),
        Paint()
          ..color = Palette.yellow.withValues(alpha: 0.6 + 0.4 * pulse)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5,
      );
    }
    for (var r = 0; r < n; r++) {
      for (var c = 0; c < n; c++) {
        final tp = TextPainter(
          text: TextSpan(
            text: def.at(r, c),
            style: txt(cell * 0.58, weight: 700, color: Palette.ink),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, centre((r, c)) - Offset(tp.width / 2, tp.height / 2));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _GridPainter o) => true;
}
