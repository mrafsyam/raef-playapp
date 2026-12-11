import 'package:flutter/material.dart';
import 'package:raef_playapp/apps/puzzle_common.dart';
import 'package:raef_playapp/core/app_state.dart';
import 'package:raef_playapp/core/audio.dart';
import 'package:raef_playapp/core/models.dart';
import 'package:raef_playapp/core/puzzles.dart';
import 'package:raef_playapp/core/strings.dart';
import 'package:raef_playapp/core/theme.dart';
import 'package:raef_playapp/widgets/common.dart';

import 'trace_screen.dart';

/// Jom Tulis: syllables and short words to trace, by level, in the app's
/// language. Nothing is locked; the next one to do glows.
class TraceShelfScreen extends StatefulWidget {
  const TraceShelfScreen({super.key});
  @override
  State<TraceShelfScreen> createState() => _TraceShelfScreenState();
}

class _TraceShelfScreenState extends State<TraceShelfScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final lang = AppScope.read(context).lang;
      Sound.I.say([Speech(tr('traceShelfHello', lang), lang)]);
    });
  }

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final sc = uiScale(context);
    final lang = st.lang;
    final items = st.puzzles.tracesFor(lang);
    final levels = {for (final t in items) t.level}.toList()..sort();
    final wide = MediaQuery.sizeOf(context).width > MediaQuery.sizeOf(context).height;
    TraceItem? next;
    for (final t in items) {
      if (st.traceStars(t.id) == 0) {
        next = t;
        break;
      }
    }
    return Scaffold(
      body: SkyBackground(
        top: const Color(0xFFA98BEA),
        bottom: const Color(0xFFE9DEFF),
        child: SafeArea(
          child: Column(
            children: [
              ShelfTopBar(
                title: tr('jomTulis', lang),
                showLang: true,
                middle: wide ? PuzzleGiftBar(done: st.tracesDone, icon: '✏️') : null,
              ),
              if (!wide) ...[PuzzleGiftBar(done: st.tracesDone, icon: '✏️'), SizedBox(height: 6 * sc)],
              Expanded(
                child: LayoutBuilder(
                  builder: (context, c) {
                    final (_, w) = shelfGrid(context, c.maxWidth, target: wide ? 100 : 110);
                    return ListView(
                      padding: EdgeInsets.fromLTRB(14 * sc, 4 * sc, 14 * sc, 20 * sc),
                      children: [
                        for (final l in levels) ...[
                          PuzzleLevelHeader(
                            level: l,
                            name: resolveText(Puzzles.levelNameOf(st.puzzles.traceLevels, l), lang),
                            open: true,
                            done: items.where((t) => t.level == l && st.traceStars(t.id) > 0).length,
                            total: items.where((t) => t.level == l).length,
                          ),
                          SizedBox(height: 8 * sc),
                          Wrap(
                            spacing: 12 * sc,
                            runSpacing: 12 * sc,
                            children: [
                              for (final t in items.where((t) => t.level == l))
                                PuzzleCard(
                                  width: w,
                                  aspect: 0.72,
                                  open: true,
                                  stars: st.traceStars(t.id),
                                  glow: t == next,
                                  title: '${t.pic} ${t.word}',
                                  picture: Container(
                                    color: const Color(0xFFF3EDFF),
                                    alignment: Alignment.center,
                                    child: FittedBox(
                                      child: Padding(
                                        padding: const EdgeInsets.all(8),
                                        child: Text(
                                          t.text,
                                          style: txt(60, weight: 700, color: const Color(0xFF7E57C2)),
                                        ),
                                      ),
                                    ),
                                  ),
                                  onTap: () => Navigator.of(
                                    context,
                                  ).push(MaterialPageRoute(builder: (_) => TraceScreen(item: t))),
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
}
