import 'dart:math';

import 'package:flutter/material.dart';
import 'package:raef_playapp/apps/puzzle_common.dart';
import 'package:raef_playapp/core/app_state.dart';
import 'package:raef_playapp/core/audio.dart';
import 'package:raef_playapp/core/models.dart';
import 'package:raef_playapp/core/puzzles.dart';
import 'package:raef_playapp/core/splashes.dart';
import 'package:raef_playapp/core/strings.dart';
import 'package:raef_playapp/core/theme.dart';
import 'package:raef_playapp/widgets/common.dart';
import 'package:raef_playapp/widgets/splash.dart';

import 'jigsaw_shelf_screen.dart';
import 'maze_screen.dart';
import 'maze_shelf_screen.dart';
import 'shadow_screen.dart';
import 'shadow_shelf_screen.dart';
import 'word_search_shelf_screen.dart';

/// Brain Teaser: one big card per puzzle type. New types = one more card here.
class BrainTeaserScreen extends StatefulWidget {
  const BrainTeaserScreen({super.key});
  @override
  State<BrainTeaserScreen> createState() => _BrainTeaserScreenState();
}

class _BrainTeaserScreenState extends State<BrainTeaserScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final lang = AppScope.read(context).lang;
      Sound.I.say([Speech(tr('teaserHello', lang), lang)]);
    });
  }

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final sc = uiScale(context).clamp(1.0, 1.3);
    final lang = st.lang;
    final p = st.puzzles;
    final words = p.wordSearchesFor(lang);
    final cards = <(String, (int, int), Color, Widget, Widget Function())>[
      (
        tr('maze', lang),
        (st.mazesDone, p.mazes.length),
        Palette.green,
        p.mazes.isEmpty
            ? const SizedBox()
            : Padding(
                padding: const EdgeInsets.all(10),
                child: CustomPaint(painter: MazePainter(mazeFor(p.mazes.first, wide: true), const [], thin: true)),
              ),
        () => const MazeShelfScreen(),
      ),
      (
        tr('wordSearch', lang),
        (words.where((w) => st.wordStars(w.id) > 0).length, words.length),
        Palette.blue,
        const _LettersPicture(),
        () => const WordSearchShelfScreen(),
      ),
      (
        tr('jigsaw', lang),
        (st.jigsawsDone, p.jigsaws.length),
        Palette.orange,
        p.jigsaws.isEmpty ? const SizedBox() : _JigsawPicture(def: p.jigsaws.first),
        () => const JigsawShelfScreen(),
      ),
      (
        tr('shadow', lang),
        (st.shadowsDone, p.shadows.length),
        const Color(0xFF7E6BC4),
        const _ShadowPicture(),
        () => const ShadowShelfScreen(),
      ),
    ];
    return Scaffold(
      body: SkyBackground(
        top: const Color(0xFF7CCB86),
        bottom: const Color(0xFFD9F2C8),
        child: SafeArea(
          child: Column(
            children: [
              ShelfTopBar(title: tr('brainTeaser', lang)),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(16 * sc, 6 * sc, 16 * sc, 16 * sc),
                  child: LayoutBuilder(
                    builder: (context, c) {
                      final wide = c.maxWidth > c.maxHeight;
                      final gap = 14 * sc;
                      final tiles = [
                        for (final (i, (name, progress, color, pic, open)) in cards.indexed)
                          _TypeCard(
                            name: name,
                            progress: progress,
                            color: color,
                            picture: pic,
                            onTap: () {
                              const ids = ['maze', 'wordsearch', 'jigsaw', 'shadow'];
                              final splash = i < ids.length ? Splashes.I.byId(ids[i]) : null;
                              if (splash == null) Sound.I.say([Speech(name, lang)]);
                              openWithSplash(context, splash, (_) => open());
                            },
                          ),
                      ];
                      if (wide) {
                        final w = min((c.maxWidth - gap * (tiles.length - 1)) / tiles.length, c.maxHeight / 1.05);
                        return Center(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (var i = 0; i < tiles.length; i++) ...[
                                if (i > 0) SizedBox(width: gap),
                                SizedBox(width: w, height: min(c.maxHeight, w * 1.05), child: tiles[i]),
                              ],
                            ],
                          ),
                        );
                      }
                      return ListView(
                        children: [
                          for (final t in tiles)
                            Padding(
                              padding: EdgeInsets.only(bottom: gap),
                              child: SizedBox(height: 220 * sc, child: t),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TypeCard extends StatelessWidget {
  const _TypeCard({
    required this.name,
    required this.progress,
    required this.color,
    required this.picture,
    required this.onTap,
  });
  final String name;
  final (int, int) progress;
  final Color color;
  final Widget picture;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final sc = uiScale(context).clamp(1.0, 1.3);
    return Bouncy(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(24 * sc),
          border: Border.all(color: Colors.white, width: 4),
          boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 4))],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            Expanded(
              child: Container(color: Colors.white, width: double.infinity, child: picture),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 8 * sc, vertical: 6 * sc),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  children: [
                    Text(name, style: txt(22 * sc, weight: 700, color: Colors.white)),
                    SizedBox(height: 4 * sc),
                    DoneDots(done: progress.$1, total: progress.$2, size: 12 * sc, onDark: true),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LettersPicture extends StatelessWidget {
  const _LettersPicture();
  @override
  Widget build(BuildContext context) {
    const rows = ['BAS', 'OEP', 'LKA'];
    return Container(
      color: const Color(0xFFEAF4FF),
      padding: const EdgeInsets.all(10),
      child: FittedBox(
        child: Column(
          children: [
            for (var r = 0; r < 3; r++)
              Row(
                children: [
                  for (var c = 0; c < 3; c++)
                    Container(
                      width: 46,
                      height: 46,
                      margin: const EdgeInsets.all(2),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: r == 0 || c == 0 ? const Color(0xFFB9E4B4) : const Color(0xFFFFFBEF),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFE2D6B8), width: 2),
                      ),
                      child: Text(rows[r][c], style: txt(28, weight: 700)),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _JigsawPicture extends StatelessWidget {
  const _JigsawPicture({required this.def});
  final JigsawDef def;
  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset('assets/${def.image}', fit: BoxFit.cover),
        CustomPaint(painter: _CutLines(JigsawCut(3, 2, def.seed))),
      ],
    );
  }
}

class _CutLines extends CustomPainter {
  _CutLines(this.cut);
  final JigsawCut cut;
  @override
  void paint(Canvas canvas, Size size) {
    final cell = Size(size.width / cut.cols, size.height / cut.rows);
    final p = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    for (var r = 0; r < cut.rows; r++) {
      for (var c = 0; c < cut.cols; c++) {
        canvas.drawPath(cut.piecePath(c, r, cell, Offset(c * cell.width, r * cell.height)), p);
      }
    }
    // one piece lifted out
    canvas.drawPath(cut.piecePath(1, 0, cell, Offset(cell.width, 0)), Paint()..color = const Color(0xCCF6E7CC));
  }

  @override
  bool shouldRepaint(covariant _CutLines o) => false;
}

class _ShadowPicture extends StatelessWidget {
  const _ShadowPicture();
  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFEFF5FA),
      padding: const EdgeInsets.all(10),
      child: FittedBox(
        child: Row(
          children: [
            Silhouette(emoji: '☂️', size: 70, glow: Color(0xFFFFC94A)),
            SizedBox(width: 4),
            Text('→', style: TextStyle(fontSize: 34, color: Color(0xFF8A7A6A))),
            SizedBox(width: 4),
            EmojiPic(emoji: '☂️', size: 70),
          ],
        ),
      ),
    );
  }
}
