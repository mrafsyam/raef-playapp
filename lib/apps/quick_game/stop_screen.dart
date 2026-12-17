import 'dart:math';

import 'package:flutter/material.dart';

import 'package:raef_playapp/core/app_state.dart';
import 'package:raef_playapp/core/audio.dart';
import 'package:raef_playapp/core/models.dart';
import 'package:raef_playapp/core/strings.dart';
import 'package:raef_playapp/core/theme.dart';
import 'package:raef_playapp/widgets/common.dart';
import 'package:raef_playapp/widgets/raef.dart';
import 'package:raef_playapp/screens/game_screen.dart';
import 'package:raef_playapp/widgets/splash.dart';

/// A place on the adventure map: Raef tells the story, child picks a game.
class StopScreen extends StatefulWidget {
  const StopScreen({super.key, required this.stop});
  final Stop stop;
  @override
  State<StopScreen> createState() => _StopScreenState();
}

class _StopScreenState extends State<StopScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _tell());
  }

  void _tell() {
    final st = AppScope.read(context);
    final lang = st.lang;
    final next = st.nextGame;
    Sound.I.say([
      Speech(resolveText(widget.stop.story, lang), lang),
      if (next != null && next.stop == widget.stop)
        Speech(tr('continueSay', lang, args: {'game': resolveText(next.pack.title, lang)}), lang),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final sc = uiScale(context);
    final color = hex(widget.stop.color);
    final packs = widget.stop.games.map((g) => st.adventure.packs[g]).whereType<Pack>().toList();
    return Scaffold(
      body: SkyBackground(
        top: Color.lerp(color, Colors.white, 0.15)!,
        bottom: Color.lerp(color, Colors.white, 0.6)!,
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.all(12 * sc),
            child: Column(
              children: [
                SizedBox(
                  height: 48 * sc.clamp(1.0, 1.3),
                  child: Row(
                    children: [
                      RoundButton(
                        icon: Icons.home_rounded,
                        color: Palette.yellow,
                        size: 48 * sc.clamp(1.0, 1.3),
                        onTap: () => Navigator.of(context).pop(),
                      ),
                      SizedBox(width: 10 * sc),
                      Flexible(
                        child: Container(
                          padding: EdgeInsets.symmetric(horizontal: 14 * sc, vertical: 4 * sc),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.92),
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(widget.stop.icon, style: TextStyle(fontSize: 26 * sc)),
                              SizedBox(width: 8 * sc),
                              Flexible(
                                child: Text(
                                  resolveText(widget.stop.title, st.lang),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: txt(24 * sc),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 10 * sc),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Raef on the left with the whole story (it scrolls if long, never "...").
                      SizedBox(
                        width: 190 * sc,
                        child: _StoryColumn(text: resolveText(widget.stop.story, st.lang), onTap: _tell),
                      ),
                      SizedBox(width: 14 * sc),
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, c) {
                            final gap = 12 * sc;
                            // Pick the column count that gives the biggest cards
                            // when every game fits on screen without scrolling.
                            var cols = 3;
                            var best = 0.0;
                            for (var k = 1; k <= packs.length; k++) {
                              final rows = (packs.length / k).ceil();
                              final cw = (c.maxWidth - 8 * sc - gap * (k - 1)) / k;
                              final ch = (c.maxHeight - 8 * sc - gap * (rows - 1)) / rows;
                              final area = min(cw, ch * 1.3) * min(ch, cw / 0.8);
                              if (area > best) {
                                best = area;
                                cols = k;
                              }
                            }
                            final rows = (packs.length / cols).ceil();
                            final cw = (c.maxWidth - 8 * sc - gap * (cols - 1)) / cols;
                            final ch = (c.maxHeight - 8 * sc - gap * (rows - 1)) / rows;
                            final aspect = (cw / ch).clamp(0.8, 1.6);
                            final next = st.nextGame;
                            return GridView.builder(
                              padding: EdgeInsets.all(4 * sc),
                              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: cols,
                                mainAxisSpacing: gap,
                                crossAxisSpacing: gap,
                                childAspectRatio: aspect,
                              ),
                              itemCount: packs.length,
                              itemBuilder: (context, i) =>
                                  _GameCard(pack: packs[i], index: i, next: next != null && next.pack == packs[i]),
                            );
                          },
                        ),
                      ),
                    ],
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

/// Raef's face above a speech bubble that holds the full story.
class _StoryColumn extends StatelessWidget {
  const _StoryColumn({required this.text, required this.onTap});
  final String text;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final sc = uiScale(context);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        children: [
          RaefAvatar(size: 70 * sc, mood: RaefMood.happy),
          SizedBox(height: 6 * sc),
          Expanded(
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(12 * sc, 8 * sc, 12 * sc, 8 * sc),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20 * sc),
                boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 6, offset: Offset(0, 3))],
              ),
              child: Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(child: Text(text, style: txt(19 * sc, height: 1.25))),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Icon(Icons.volume_up_rounded, color: Palette.orange, size: 24 * sc),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GameCard extends StatelessWidget {
  const _GameCard({required this.pack, required this.index, this.next = false});
  final Pack pack;
  final int index;

  /// The game to play next: it glows and says "Main ini!".
  final bool next;
  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final sc = uiScale(context);
    return Bouncy(
      onTap: () => openPackWithSplash(context, pack, (_) => GameScreen(pack: pack)),
      child: Container(
        decoration: BoxDecoration(
          color: Palette.tiles[index % Palette.tiles.length],
          borderRadius: BorderRadius.circular(28 * sc),
          border: Border.all(color: next ? Palette.yellow : Colors.white, width: 5 * sc),
          boxShadow: [
            if (next) const BoxShadow(color: Color(0xCCFFD400), blurRadius: 16, spreadRadius: 3),
            const BoxShadow(color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 5)),
          ],
        ),
        padding: EdgeInsets.all(8 * sc),
        child: Column(
          children: [
            Expanded(
              flex: 5,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  FittedBox(child: Text(pack.icon, style: const TextStyle(fontSize: 80))),
                  if (pack.lang != null && pack.lang != st.lang)
                    Positioned(left: 0, top: 0, child: LangBadge(lang: pack.lang!)),
                  if (next)
                    Positioned(
                      right: 0,
                      top: 0,
                      child: Container(
                        padding: EdgeInsets.symmetric(horizontal: 8 * sc, vertical: 3 * sc),
                        decoration: BoxDecoration(color: Palette.green, borderRadius: BorderRadius.circular(20)),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.play_arrow_rounded, color: Colors.white, size: 16 * sc),
                            Text(tr('playThis', st.lang), style: txt(13 * sc, color: Colors.white)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              flex: 2,
              child: Center(
                // Whole name, shrunk to fit: never "Eja Perkataan …".
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: 200 * sc),
                    child: Text(
                      cardTitle(resolveText(pack.title, st.lang)),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      style: txt(19 * sc, height: 1.1),
                    ),
                  ),
                ),
              ),
            ),
            StarRow(stars: st.starsFor(pack.id), size: 24 * sc),
          ],
        ),
      ),
    );
  }
}

/// A game name without its "(English)" / "(Cina)" tail: the card shows a
/// language badge instead, so the name itself fits.
String cardTitle(String t) => t.replaceFirst(RegExp(r'\s*[(（][^)）]*[)）]\s*$'), '');

/// Small "EN" / "BM" / "中文" pill on a game card in another language.
class LangBadge extends StatelessWidget {
  const LangBadge({super.key, required this.lang});
  final String lang;
  @override
  Widget build(BuildContext context) {
    final sc = uiScale(context);
    final label = switch (lang) {
      'en' => 'EN',
      'zh' => '中文',
      'ms' => 'BM',
      _ => lang.toUpperCase(),
    };
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8 * sc, vertical: 2 * sc),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12 * sc),
        border: Border.all(color: Palette.ink.withValues(alpha: 0.25), width: 1.5),
      ),
      child: Text(label, style: txt(13 * sc, color: Palette.ink)),
    );
  }
}
