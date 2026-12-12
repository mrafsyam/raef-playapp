import 'package:flutter/material.dart';
import 'package:raef_playapp/apps/puzzle_common.dart';
import 'package:raef_playapp/core/app_state.dart';
import 'package:raef_playapp/core/audio.dart';
import 'package:raef_playapp/core/models.dart';
import 'package:raef_playapp/core/puzzles.dart';
import 'package:raef_playapp/core/strings.dart';
import 'package:raef_playapp/core/theme.dart';
import 'package:raef_playapp/widgets/common.dart';

import 'maze_screen.dart';

/// Brain Teaser: mazes grouped by level. Finishing every maze of a level opens
/// the next one. (More puzzle types can be added here later.)
class MazeShelfScreen extends StatefulWidget {
  const MazeShelfScreen({super.key});
  @override
  State<MazeShelfScreen> createState() => _MazeShelfScreenState();
}

class _MazeShelfScreenState extends State<MazeShelfScreen> {
  final Map<String, int> shakes = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final lang = AppScope.read(context).lang;
      Sound.I.say([Speech(tr('mazeHello', lang), lang)]);
    });
  }

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final sc = uiScale(context);
    final lang = st.lang;
    final mazes = st.puzzles.mazes;
    final levels = {for (final m in mazes) m.level}.toList()..sort();
    final wide = MediaQuery.sizeOf(context).width > MediaQuery.sizeOf(context).height;
    MazeDef? next;
    for (final m in mazes) {
      if (st.mazeLevelOpen(m.level) && st.mazeStars(m.id) == 0) {
        next = m;
        break;
      }
    }
    return Scaffold(
      body: SkyBackground(
        top: const Color(0xFF7CCB86),
        bottom: const Color(0xFFD9F2C8),
        child: SafeArea(
          child: Column(
            children: [
              ShelfTopBar(
                title: tr('brainTeaser', lang),
                middle: wide ? PuzzleGiftBar(done: st.mazesDone, icon: '🧩') : null,
              ),
              if (!wide) ...[PuzzleGiftBar(done: st.mazesDone, icon: '🧩'), SizedBox(height: 6 * sc)],
              Expanded(
                child: LayoutBuilder(
                  builder: (context, c) {
                    final (_, w) = shelfGrid(context, c.maxWidth, target: wide ? 122 : 170);
                    return ListView(
                      padding: EdgeInsets.fromLTRB(14 * sc, 4 * sc, 14 * sc, 20 * sc),
                      children: [
                        for (final l in levels) ...[
                          Builder(
                            builder: (_) {
                              final inLevel = mazes.where((m) => m.level == l).toList();
                              final lower = levels.lastWhere((x) => x < l, orElse: () => l);
                              final left = mazes.where((m) => m.level < l && st.mazeStars(m.id) == 0).length;
                              return PuzzleLevelHeader(
                                level: l,
                                name: resolveText(Puzzles.levelNameOf(st.puzzles.mazeLevels, l), lang),
                                open: st.mazeLevelOpen(l),
                                done: inLevel.where((m) => st.mazeStars(m.id) > 0).length,
                                total: inLevel.length,
                                lockedText: tr('mazeLocked', lang, args: {'n': '$lower', 'm': '$left'}),
                              );
                            },
                          ),
                          SizedBox(height: 8 * sc),
                          Wrap(
                            spacing: 12 * sc,
                            runSpacing: 12 * sc,
                            children: [
                              for (final m in mazes.where((m) => m.level == l))
                                Shake(
                                  trigger: shakes[m.id] ?? 0,
                                  child: PuzzleCard(
                                    width: w,
                                    open: st.mazeLevelOpen(l),
                                    stars: st.mazeStars(m.id),
                                    glow: m == next,
                                    title: resolveText(m.name, lang),
                                    picture: _MazeThumb(def: m),
                                    onTap: () => _open(m, l, levels, mazes),
                                  ),
                                ),
                            ],
                          ),
                          SizedBox(height: 18 * sc),
                        ],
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

  void _open(MazeDef m, int l, List<int> levels, List<MazeDef> mazes) {
    final st = AppScope.read(context);
    final lang = st.lang;
    if (!st.mazeLevelOpen(l)) {
      setState(() => shakes[m.id] = (shakes[m.id] ?? 0) + 1);
      Sound.I.play(Sfx.wrong);
      final lower = levels.lastWhere((x) => x < l, orElse: () => l);
      final left = mazes.where((x) => x.level < l && st.mazeStars(x.id) == 0).length;
      Sound.I.say([
        Speech(tr('mazeLocked', lang, args: {'n': '$lower', 'm': '$left'}), lang),
      ]);
      return;
    }
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => MazeScreen(def: m)));
  }
}

class _MazeThumb extends StatelessWidget {
  const _MazeThumb({required this.def});
  final MazeDef def;
  @override
  Widget build(BuildContext context) {
    final maze = mazeFor(def, wide: true);
    return Container(
      color: const Color(0xFFEAF7E1),
      padding: const EdgeInsets.all(8),
      child: Stack(
        children: [
          Positioned.fill(
            child: Center(
              child: AspectRatio(
                aspectRatio: maze.cols / maze.rows,
                child: CustomPaint(painter: MazePainter(maze, const [], thin: true)),
              ),
            ),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: Palette.green, width: 2),
              ),
              child: Text(def.goal, style: const TextStyle(fontSize: 26)),
            ),
          ),
          Positioned(
            left: 0,
            top: 0,
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Palette.orange, width: 2),
                color: const Color(0xFFFFF3C4),
              ),
              clipBehavior: Clip.antiAlias,
              child: Image.asset('assets/images/raef.png', fit: BoxFit.cover, alignment: Alignment.topCenter),
            ),
          ),
        ],
      ),
    );
  }
}
