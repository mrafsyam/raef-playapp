import 'package:flutter/material.dart';
import 'package:raef_playapp/apps/puzzle_common.dart';
import 'package:raef_playapp/core/app_state.dart';
import 'package:raef_playapp/core/models.dart';
import 'package:raef_playapp/core/puzzles.dart';
import 'package:raef_playapp/core/strings.dart';

import 'word_search_screen.dart';

/// Word searches by level (4×4, 5×5, 6×6) in the app's language.
class WordSearchShelfScreen extends StatelessWidget {
  const WordSearchShelfScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final lang = st.lang;
    final all = st.puzzles.wordSearchesFor(lang);
    return PuzzleShelf<WordSearchDef>(
      key: ValueKey(lang),
      title: tr('wordSearch', lang),
      hello: tr('wordHello', lang),
      giftIcon: '🔤',
      giftDone: st.wordSearchesDone,
      items: all,
      top: const Color(0xFF8EC5F5),
      bottom: const Color(0xFFDDEFFF),
      levelOf: (w) => w.level,
      idOf: (w) => w.id,
      starsOf: (w) => st.wordStars(w.id),
      levelName: (l) => resolveText(Puzzles.levelNameOf(st.puzzles.wordLevels, l), lang),
      levelOpen: st.wordLevelOpen,
      lockedText: (l) => tr(
        'wordLocked',
        lang,
        args: {'n': '${l - 1}', 'm': '${all.where((w) => w.level < l && st.wordStars(w.id) == 0).length}'},
      ),
      titleOf: (w) => w.words.map((x) => x.word).join(' '),
      picture: (w) => Container(
        color: const Color(0xFFEAF4FF),
        alignment: Alignment.center,
        child: FittedBox(
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Text(w.words.map((x) => x.pic).join(' '), style: const TextStyle(fontSize: 40)),
          ),
        ),
      ),
      open: (w) => WordSearchScreen(def: w),
    );
  }
}
