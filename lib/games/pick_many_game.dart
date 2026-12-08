import 'package:flutter/material.dart';

import '../core/models.dart';
import '../core/theme.dart';
import '../widgets/common.dart';
import 'round.dart';

/// Template "pick_many": tap ALL the right answers (e.g. every picture that
/// begins with C). The round ends when every right answer is found.
/// item: {prompt: Visual, say: text, options: [Visual...], answers: [index...],
///        optionSay?: [text...], instruction?: text, label?: text}
class PickManyGame extends StatefulWidget {
  const PickManyGame({super.key, required this.ctx});
  final RoundCtx ctx;
  @override
  State<PickManyGame> createState() => _PickManyGameState();
}

class _PickManyGameState extends State<PickManyGame> {
  late final List<int> order;
  late final Set<int> answers;
  final Set<int> found = {};
  final Set<int> wrong = {};
  final Map<int, int> shakes = {};
  int mistakes = 0;

  RoundCtx get ctx => widget.ctx;
  List get options => ctx.item['options'] as List;
  bool get solved => found.length == answers.length;

  @override
  void initState() {
    super.initState();
    answers = (ctx.item['answers'] as List).map((e) => (e as num).toInt()).toSet();
    order = List.generate(options.length, (i) => i);
    if (ctx.item['shuffle'] != false) order.shuffle();
  }

  Speech? _optionSpeech(int i) {
    final says = ctx.item['optionSay'] as List?;
    if (says != null && i < says.length) return ctx.speech(says[i]);
    final v = Visual.fromJson(options[i]);
    return v.text == null ? null : ctx.speech(v.text);
  }

  void _tap(int i) {
    if (solved || found.contains(i) || wrong.contains(i)) return;
    if (answers.contains(i)) {
      setState(() => found.add(i));
      if (solved) {
        ctx.onDone(mistakes, said: _optionSpeech(i));
      } else {
        ctx.onGood(said: _optionSpeech(i));
      }
    } else {
      mistakes++;
      setState(() {
        wrong.add(i);
        shakes[i] = (shakes[i] ?? 0) + 1;
      });
      ctx.onWrong(said: _optionSpeech(i));
    }
  }

  @override
  Widget build(BuildContext context) {
    final sc = uiScale(context);
    final prompt = Visual.fromJson(ctx.item['prompt']);
    return GameLayout(
      promptFlex: 2,
      answersFlex: 5,
      prompt: Bouncy(
        sound: false,
        onTap: () => ctx.speak([ctx.speech(ctx.item['say'])]),
        child: CardBox(
          color: Palette.cream,
          child: Row(
            children: [
              Expanded(flex: 3, child: Center(child: VisualView(prompt))),
              Expanded(
                flex: 2,
                child: FittedBox(
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var k = 0; k < answers.length; k++)
                          Icon(
                            k < found.length ? Icons.star_rounded : Icons.star_outline_rounded,
                            color: k < found.length ? Palette.yellow : Colors.black26,
                            size: 60,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      answers: TileGrid(
        count: options.length,
        builder: (context, idx, w) {
          final i = order[idx];
          final v = Visual.fromJson(options[i]);
          final isWrong = wrong.contains(i);
          final isFound = found.contains(i);
          return Shake(
            trigger: shakes[i] ?? 0,
            child: Bouncy(
              sound: false,
              onTap: () => _tap(i),
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 250),
                opacity: isWrong ? 0.35 : (solved && !isFound ? 0.5 : 1),
                child: CardBox(
                  color: isFound ? const Color(0xFFDFF7D8) : Palette.tiles[idx % Palette.tiles.length],
                  borderColor: isFound ? Palette.green : null,
                  borderWidth: 5 * sc,
                  padding: EdgeInsets.all(8 * sc),
                  child: Stack(
                    children: [
                      Positioned.fill(child: Center(child: VisualView(v))),
                      if (isFound)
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
