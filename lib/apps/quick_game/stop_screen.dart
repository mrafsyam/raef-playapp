import 'dart:math';

import 'package:flutter/material.dart';

import 'package:raef_playapp/core/app_state.dart';
import 'package:raef_playapp/core/audio.dart';
import 'package:raef_playapp/core/models.dart';
import 'package:raef_playapp/core/theme.dart';
import 'package:raef_playapp/widgets/common.dart';
import 'package:raef_playapp/widgets/raef.dart';
import 'package:raef_playapp/screens/game_screen.dart';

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
    final lang = AppScope.read(context).lang;
    Sound.I.say([Speech(resolveText(widget.stop.story, lang), lang)]);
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
                Row(
                  children: [
                    RoundButton(
                      icon: Icons.home_rounded,
                      color: Palette.yellow,
                      onTap: () => Navigator.of(context).pop(),
                    ),
                    SizedBox(width: 12 * sc),
                    Text(widget.stop.icon, style: TextStyle(fontSize: 38 * sc)),
                    SizedBox(width: 8 * sc),
                    Expanded(
                      child: Text(
                        resolveText(widget.stop.title, st.lang),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: txt(28 * sc, color: Colors.white).copyWith(
                          shadows: const [Shadow(color: Color(0x55000000), blurRadius: 4, offset: Offset(0, 2))],
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 10 * sc),
                RaefGuide(message: resolveText(widget.stop.story, st.lang), onTap: _tell, maxLines: 4),
                SizedBox(height: 14 * sc),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, c) {
                      final gap = 14 * sc;
                      var cols = (c.maxWidth / (210 * sc)).floor().clamp(2, 4);
                      var best = 0.0;
                      for (var k = 2; k <= 5; k++) {
                        final rows = (packs.length / k).ceil();
                        final tw = min(
                          (c.maxWidth - gap * (k - 1)) / k,
                          (c.maxHeight - gap * (rows - 1) - 4) / rows * 0.92,
                        );
                        if (tw > best) {
                          best = tw;
                          cols = k;
                        }
                      }
                      if (best < 140 * sc.clamp(1.0, 1.2)) cols = (c.maxWidth / (210 * sc)).floor().clamp(2, 4);
                      return GridView.builder(
                        padding: EdgeInsets.only(bottom: 20 * sc),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: cols,
                          mainAxisSpacing: gap,
                          crossAxisSpacing: gap,
                          childAspectRatio: 0.92,
                        ),
                        itemCount: packs.length,
                        itemBuilder: (context, i) => _GameCard(pack: packs[i], index: i),
                      );
                    },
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

class _GameCard extends StatelessWidget {
  const _GameCard({required this.pack, required this.index});
  final Pack pack;
  final int index;
  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final sc = uiScale(context);
    return Bouncy(
      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => GameScreen(pack: pack))),
      child: Container(
        decoration: BoxDecoration(
          color: Palette.tiles[index % Palette.tiles.length],
          borderRadius: BorderRadius.circular(28 * sc),
          border: Border.all(color: Colors.white, width: 5 * sc),
          boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 5))],
        ),
        padding: EdgeInsets.all(10 * sc),
        child: Column(
          children: [
            Expanded(
              flex: 5,
              child: FittedBox(child: Text(pack.icon, style: const TextStyle(fontSize: 80))),
            ),
            Expanded(
              flex: 2,
              child: LayoutBuilder(
                builder: (context, c) => Center(
                  child: Text(
                    resolveText(pack.title, st.lang),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: txt(min(19 * sc, c.maxWidth * 0.12), height: 1.1),
                  ),
                ),
              ),
            ),
            StarRow(stars: st.starsFor(pack.id), size: 28 * sc),
          ],
        ),
      ),
    );
  }
}
