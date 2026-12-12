import 'package:flutter/material.dart';
import 'package:raef_playapp/apps/puzzle_common.dart';
import 'package:raef_playapp/core/app_state.dart';
import 'package:raef_playapp/core/models.dart';
import 'package:raef_playapp/core/puzzles.dart';
import 'package:raef_playapp/core/strings.dart';

import 'shadow_screen.dart';

/// Shadow Match puzzles by level (age 4, then the age 5 challenge).
class ShadowShelfScreen extends StatelessWidget {
  const ShadowShelfScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final lang = st.lang;
    final all = st.puzzles.shadows;
    return PuzzleShelf<ShadowDef>(
      title: tr('shadow', lang),
      hello: tr('shadowHello', lang),
      giftIcon: '👤',
      giftDone: st.shadowsDone,
      items: all,
      top: const Color(0xFF9FC9E8),
      bottom: const Color(0xFFEAF3EC),
      levelOf: (j) => j.level,
      idOf: (j) => j.id,
      starsOf: (j) => st.shadowStars(j.id),
      levelName: (l) => resolveText(st.puzzles.shadowLevel(l)?.name, lang),
      levelOpen: st.shadowLevelOpen,
      lockedText: (l) => tr(
        'shadowLocked',
        lang,
        args: {'n': '${l - 1}', 'm': '${all.where((j) => j.level < l && st.shadowStars(j.id) == 0).length}'},
      ),
      titleOf: (j) => resolveText(j.title, lang),
      aspect: 9 / 16,
      picture: (j) => ShadowCardPicture(def: j),
      open: (j) => ShadowScreen(def: j),
    );
  }
}

/// The scene with a few of its shadows on it.
class ShadowCardPicture extends StatelessWidget {
  const ShadowCardPicture({super.key, required this.def});
  final ShadowDef def;
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final s = c.maxHeight * (def.level == 1 ? 0.34 : 0.24);
        return Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(def.image, fit: BoxFit.cover),
            for (final it in def.items)
              Positioned(
                left: it.x * c.maxWidth - s / 2,
                top: it.y * c.maxHeight - s / 2,
                width: s,
                height: s,
                child: def.dark
                    ? DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFFFFF6DC).withValues(alpha: 0.8),
                        ),
                        child: Padding(
                          padding: EdgeInsets.all(s * 0.12),
                          child: Silhouette(emoji: it.emoji, size: s * 0.76),
                        ),
                      )
                    : Silhouette(emoji: it.emoji, size: s),
              ),
          ],
        );
      },
    );
  }
}
