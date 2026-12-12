import 'package:flutter/material.dart';

import 'package:raef_playapp/core/app_state.dart';
import 'package:raef_playapp/core/models.dart';
import 'package:raef_playapp/core/strings.dart';
import 'package:raef_playapp/core/theme.dart';
import 'package:raef_playapp/widgets/common.dart';
import 'package:raef_playapp/widgets/raef.dart';

/// Raef's magic backpack: a sticker album. A game's sticker is earned
/// with at least one star.
class BackpackScreen extends StatelessWidget {
  const BackpackScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final sc = uiScale(context);
    final packs = <Pack>[
      for (final s in st.adventure.stops)
        for (final g in s.games)
          if (st.adventure.packs[g] != null) st.adventure.packs[g]!,
    ];
    final got = packs.where((p) => st.starsFor(p.id) > 0).length;
    return Scaffold(
      body: SkyBackground(
        top: const Color(0xFF4CAF7A),
        bottom: const Color(0xFFB5E8C5),
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(12 * sc, 8 * sc, 12 * sc, 12 * sc),
            child: Column(
              children: [
                Row(
                  children: [
                    RoundButton(
                      icon: Icons.home_rounded,
                      color: Palette.yellow,
                      size: 48 * sc.clamp(1.0, 1.3),
                      onTap: () => Navigator.of(context).pop(),
                    ),
                    SizedBox(width: 12 * sc),
                    Text('🎒 ${tr('backpack', st.lang)}', style: txt(24 * sc, color: Colors.white)),
                    SizedBox(width: 12 * sc),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: RaefGuide(
                          message: tr('backpackHint', st.lang),
                          compact: true,
                          maxLines: 2,
                          avatarSize: 46 * sc.clamp(1.0, 1.3),
                        ),
                      ),
                    ),
                    SizedBox(width: 8 * sc),
                    Text('$got/${packs.length}', style: txt(22 * sc, color: Colors.white)),
                  ],
                ),
                SizedBox(height: 10 * sc),
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF2F8F57),
                      borderRadius: BorderRadius.circular(30 * sc),
                      border: Border.all(color: const Color(0xFFFFC928), width: 6 * sc),
                    ),
                    padding: EdgeInsets.all(14 * sc),
                    child: LayoutBuilder(
                      builder: (context, c) {
                        final cols = (c.maxWidth / (110 * sc)).floor().clamp(3, 8);
                        return GridView.builder(
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: cols,
                            mainAxisSpacing: 12 * sc,
                            crossAxisSpacing: 12 * sc,
                          ),
                          itemCount: packs.length,
                          itemBuilder: (context, i) {
                            final p = packs[i];
                            final has = st.starsFor(p.id) > 0;
                            return Container(
                              decoration: BoxDecoration(
                                color: has ? Colors.white : Colors.white.withValues(alpha: 0.15),
                                shape: BoxShape.circle,
                                border: Border.all(color: has ? Palette.yellow : Colors.white24, width: 4 * sc),
                              ),
                              alignment: Alignment.center,
                              child: has
                                  ? FittedBox(
                                      child: Padding(
                                        padding: const EdgeInsets.all(12),
                                        child: Text(p.sticker, style: const TextStyle(fontSize: 60)),
                                      ),
                                    )
                                  : Text('?', style: txt(36 * sc, color: Colors.white38)),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
