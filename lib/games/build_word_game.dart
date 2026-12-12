import 'package:flutter/material.dart';

import '../core/models.dart';
import '../core/theme.dart';
import '../widgets/common.dart';
import 'round.dart';

/// Template "build_word": fill the empty boxes with syllables or letters.
/// item: {visual: Visual, parts: ["Ru","sa"], given: [0], extra: ["ju","gi"], say: "Rusa"}
class BuildWordGame extends StatefulWidget {
  const BuildWordGame({super.key, required this.ctx});
  final RoundCtx ctx;
  @override
  State<BuildWordGame> createState() => _BuildWordGameState();
}

class _Tile {
  _Tile(this.text);
  final String text;
  bool used = false;
  int shake = 0;
}

class _BuildWordGameState extends State<BuildWordGame> {
  late final List<String> parts;
  late final List<String?> filled;
  late final List<_Tile> tiles;
  int mistakes = 0;
  int slotMistakes = 0; // wrong tries on the current empty box
  bool done = false;

  RoundCtx get ctx => widget.ctx;

  @override
  void initState() {
    super.initState();
    parts = (ctx.item['parts'] as List).map((e) => e.toString()).toList();
    final given = ((ctx.item['given'] as List?) ?? const []).map((e) => (e as num).toInt()).toSet();
    filled = [for (var i = 0; i < parts.length; i++) given.contains(i) ? parts[i] : null];
    tiles = [
      for (var i = 0; i < parts.length; i++)
        if (!given.contains(i)) _Tile(parts[i]),
      for (final e in (ctx.item['extra'] as List? ?? const [])) _Tile(e.toString()),
    ]..shuffle();
    // Avoid showing tiles already in the right order for spelling games.
    if (tiles.length > 2 &&
        tiles.map((t) => t.text).join() == parts.where((p) => !given.contains(parts.indexOf(p))).join()) {
      tiles.add(tiles.removeAt(0));
    }
  }

  int get nextSlot => filled.indexWhere((e) => e == null);

  void _tap(_Tile t) {
    if (done || t.used) return;
    final slot = nextSlot;
    if (slot < 0) return;
    if (t.text.toLowerCase() == parts[slot].toLowerCase()) {
      setState(() {
        t.used = true;
        filled[slot] = parts[slot];
        slotMistakes = 0;
      });
      if (nextSlot < 0) {
        done = true;
        ctx.onDone(mistakes, said: ctx.speech(ctx.item['say']));
      } else {
        ctx.onGood(said: Speech(t.text.toLowerCase(), ctx.contentLang ?? ctx.lang));
      }
    } else {
      mistakes++;
      setState(() {
        t.shake++;
        slotMistakes++;
      });
      ctx.onWrong();
    }
  }

  @override
  Widget build(BuildContext context) {
    final sc = uiScale(context);
    final visual = Visual.fromJson(ctx.item['visual']);
    // After 2 wrong tries on the same box, the right tile glows gently.
    final slot = nextSlot;
    final hint = done || slot < 0 || slotMistakes < 2
        ? -1
        : tiles.indexWhere((t) => !t.used && t.text.toLowerCase() == parts[slot].toLowerCase());
    return GameLayout(
      promptFlex: 5,
      answersFlex: 4,
      prompt: CardBox(
        color: Palette.cream,
        child: Column(
          children: [
            Expanded(
              flex: 3,
              child: Bouncy(
                sound: false,
                onTap: () => ctx.speak([ctx.speech(ctx.item['say'])]),
                child: Center(child: VisualView(visual)),
              ),
            ),
            SizedBox(height: 8 * sc),
            Expanded(
              flex: 2,
              child: FittedBox(
                child: Row(
                  textDirection: ctx.item['rtl'] == true ? TextDirection.rtl : TextDirection.ltr,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < parts.length; i++)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          constraints: const BoxConstraints(minWidth: 84, minHeight: 92),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          decoration: BoxDecoration(
                            color: filled[i] == null
                                ? Colors.white
                                : (done ? const Color(0xFFDFF7D8) : const Color(0xFFFFF0B3)),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: i == nextSlot ? Palette.orange : Colors.black26,
                              width: i == nextSlot ? 5 : 3,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(filled[i] ?? ' ', style: txt(60)),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      answers: TileGrid(
        count: tiles.length,
        aspect: 1.25,
        maxTile: 170,
        builder: (context, i, w) {
          final t = tiles[i];
          return Shake(
            trigger: t.shake,
            child: Bouncy(
              sound: false,
              onTap: () => _tap(t),
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 200),
                opacity: t.used ? 0.0 : 1,
                child: CardBox(
                  color: Palette.tiles[i % Palette.tiles.length],
                  borderColor: i == hint ? Palette.yellow : null,
                  borderWidth: 6 * sc,
                  padding: EdgeInsets.all(6 * sc),
                  child: Center(
                    child: FittedBox(
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: Text(t.text, style: txt(56)),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
