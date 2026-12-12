import 'package:flutter/material.dart';
import 'package:raef_playapp/apps/puzzle_common.dart';
import 'package:raef_playapp/core/app_state.dart';
import 'package:raef_playapp/core/models.dart';
import 'package:raef_playapp/core/puzzles.dart';
import 'package:raef_playapp/core/strings.dart';

import 'jigsaw_screen.dart';

/// Jigsaw pictures by level (6, 12, 16 pieces).
class JigsawShelfScreen extends StatelessWidget {
  const JigsawShelfScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final lang = st.lang;
    final all = st.puzzles.jigsaws;
    return PuzzleShelf<JigsawDef>(
      title: tr('jigsaw', lang),
      hello: tr('jigsawHello', lang),
      giftIcon: '🧩',
      giftDone: st.jigsawsDone,
      items: all,
      top: const Color(0xFFE2B77A),
      bottom: const Color(0xFFF8E9CF),
      levelOf: (j) => j.level,
      idOf: (j) => j.id,
      starsOf: (j) => st.jigsawStars(j.id),
      levelName: (l) => resolveText(st.puzzles.jigsawLevel(l)?.name, lang),
      levelOpen: st.jigsawLevelOpen,
      lockedText: (l) => tr(
        'jigsawLocked',
        lang,
        args: {'n': '${l - 1}', 'm': '${all.where((j) => j.level < l && st.jigsawStars(j.id) == 0).length}'},
      ),
      titleOf: (j) => resolveText(j.title, lang),
      picture: (j) => Image.asset('assets/${j.image}', fit: BoxFit.cover),
      open: (j) => JigsawScreen(def: j),
    );
  }
}
