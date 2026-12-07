import 'dart:math';

import 'package:flutter/material.dart';

import '../core/models.dart';
import '../core/theme.dart';

/// Everything a game template needs to run one round.
class RoundCtx {
  RoundCtx({
    required this.pack,
    required this.item,
    required this.lang,
    required this.onWrong,
    required this.onGood,
    required this.onDone,
    required this.speak,
  });
  final Pack pack;
  final Map<String, dynamic> item;
  final String lang;

  /// A wrong try. [said] is an optional phrase to say (e.g. "That is Pahang").
  final void Function({Speech? said}) onWrong;

  /// A small success inside the round (e.g. one pair matched).
  final void Function({Speech? said}) onGood;

  /// Round finished. [mistakes] wrong tries in this round.
  final void Function(int mistakes, {Speech? said}) onDone;
  final void Function(List<Speech?> parts) speak;

  String? get contentLang => (item['lang'] as String?) ?? pack.lang;
  Speech? speech(dynamic v) => resolveSpeech(v, lang, contentLang);

  /// Instruction for this round (item can override the pack's), with {label}
  /// replaced by the item's label.
  String instruction() {
    final ins = resolveText(item['instruction'] ?? pack.instruction, lang);
    final label = resolveText(item['label'], lang);
    return ins.replaceAll('{label}', label);
  }
}

/// Prompt on one side, answers on the other. Side by side on wide screens
/// (tablets, landscape), stacked on tall screens (phones in portrait).
class GameLayout extends StatelessWidget {
  const GameLayout({super.key, required this.prompt, required this.answers, this.promptFlex = 4, this.answersFlex = 5});
  final Widget prompt;
  final Widget answers;
  final int promptFlex;
  final int answersFlex;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final wide = c.maxWidth > c.maxHeight * 1.15;
        final gap = 12 * uiScale(context);
        if (wide) {
          return Row(
            children: [
              Expanded(flex: promptFlex, child: prompt),
              SizedBox(width: gap),
              Expanded(flex: answersFlex, child: answers),
            ],
          );
        }
        return Column(
          children: [
            Expanded(flex: promptFlex, child: prompt),
            SizedBox(height: gap),
            Expanded(flex: answersFlex, child: answers),
          ],
        );
      },
    );
  }
}

/// White rounded card.
class CardBox extends StatelessWidget {
  const CardBox({
    super.key,
    required this.child,
    this.color = Colors.white,
    this.padding,
    this.borderColor,
    this.borderWidth = 0,
  });
  final Widget child;
  final Color color;
  final EdgeInsets? padding;
  final Color? borderColor;
  final double borderWidth;
  @override
  Widget build(BuildContext context) {
    final s = uiScale(context);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: padding ?? EdgeInsets.all(10 * s),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(24 * s),
        border: borderColor == null ? null : Border.all(color: borderColor!, width: borderWidth),
        boxShadow: const [BoxShadow(color: Color(0x26000000), blurRadius: 8, offset: Offset(0, 4))],
      ),
      child: child,
    );
  }
}

/// Lays out [n] square-ish tiles to fill the box as big as possible.
class TileGrid extends StatelessWidget {
  const TileGrid({super.key, required this.count, required this.builder, this.aspect = 1.0, this.maxTile = 260});
  final int count;
  final Widget Function(BuildContext, int, double) builder;
  final double aspect; // width / height of a tile
  final double maxTile;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final gap = 12 * uiScale(context);
        var bestCols = 1;
        var bestW = 0.0;
        for (var cols = 1; cols <= count; cols++) {
          final rows = (count / cols).ceil();
          final w = min((c.maxWidth - gap * (cols - 1)) / cols, ((c.maxHeight - gap * (rows - 1)) / rows) * aspect);
          if (w > bestW) {
            bestW = w;
            bestCols = cols;
          }
        }
        final w = min(bestW, maxTile * uiScale(context));
        final h = w / aspect;
        final rows = (count / bestCols).ceil();
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var r = 0; r < rows; r++)
                Padding(
                  padding: EdgeInsets.only(top: r == 0 ? 0 : gap),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = r * bestCols; i < min(count, (r + 1) * bestCols); i++)
                        Padding(
                          padding: EdgeInsets.only(left: i == r * bestCols ? 0 : gap),
                          child: SizedBox(width: w, height: h, child: builder(context, i, w)),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
