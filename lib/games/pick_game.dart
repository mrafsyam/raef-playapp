import 'package:flutter/material.dart';

import '../core/models.dart';
import '../core/theme.dart';
import '../widgets/common.dart';
import 'round.dart';

/// Template "pick": show (or say) a prompt, tap the right answer.
/// item: {prompt: Visual, say: text, options: [Visual...], answer: index,
///        instruction?: text, label?: text, optionSay?: [text...]}
class PickGame extends StatefulWidget {
  const PickGame({super.key, required this.ctx});
  final RoundCtx ctx;
  @override
  State<PickGame> createState() => _PickGameState();
}

class _PickGameState extends State<PickGame> {
  late final List<int> order;
  final Set<int> wrong = {};
  final Map<int, int> shakes = {};
  bool solved = false;

  RoundCtx get ctx => widget.ctx;
  List get options => ctx.item['options'] as List;
  int get answer => (ctx.item['answer'] as num).toInt();

  @override
  void initState() {
    super.initState();
    order = List.generate(options.length, (i) => i);
    if (ctx.item['shuffle'] != false) order.shuffle();
  }

  Speech? _optionSpeech(int i) {
    final says = ctx.item['optionSay'] as List?;
    if (says != null && i < says.length) return ctx.speech(says[i]);
    final v = Visual.fromJson(options[i]);
    final t = resolveText(v.text, ctx.lang);
    if (t.isEmpty || v.emoji != null && v.text == null) return null;
    return ctx.speech(v.text);
  }

  void _tap(int i) {
    if (solved || wrong.contains(i)) return;
    if (i == answer) {
      setState(() => solved = true);
      ctx.onDone(wrong.length, said: _optionSpeech(i) ?? ctx.speech(ctx.item['sayAfter']));
    } else {
      setState(() {
        wrong.add(i);
        shakes[i] = (shakes[i] ?? 0) + 1;
      });
      final s = _optionSpeech(i);
      ctx.onWrong(said: s == null ? null : Speech(s.text, s.lang));
    }
  }

  @override
  Widget build(BuildContext context) {
    final sc = uiScale(context);
    final prompt = Visual.fromJson(ctx.item['prompt']);
    final aspect = (ctx.item['optionAspect'] as num?)?.toDouble() ?? 1.0;
    return GameLayout(
      prompt: Bouncy(
        sound: false,
        onTap: () => ctx.speak([ctx.speech(ctx.item['readAloud'] ?? ctx.item['say'])]),
        child: CardBox(
          color: Palette.cream,
          child: Center(child: VisualView(prompt)),
        ),
      ),
      answers: TileGrid(
        count: options.length,
        aspect: aspect,
        maxTile: aspect > 1.5 ? 560 : 260,
        builder: (context, idx, w) {
          final i = order[idx];
          final v = Visual.fromJson(options[i]);
          final isWrong = wrong.contains(i);
          final isRight = solved && i == answer;
          return Shake(
            trigger: shakes[i] ?? 0,
            child: Bouncy(
              sound: false,
              onTap: () => _tap(i),
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 250),
                opacity: isWrong ? 0.35 : (solved && !isRight ? 0.5 : 1),
                child: CardBox(
                  color: isRight ? const Color(0xFFDFF7D8) : Palette.tiles[idx % Palette.tiles.length],
                  borderColor: isRight ? Palette.green : null,
                  borderWidth: 5 * sc,
                  padding: EdgeInsets.all(8 * sc),
                  child: Stack(
                    children: [
                      Positioned.fill(child: Center(child: VisualView(v))),
                      if (isRight)
                        Positioned(
                          right: 0,
                          top: 0,
                          child: Icon(Icons.check_circle_rounded, color: Palette.green, size: w * 0.22),
                        ),
                    ],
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
