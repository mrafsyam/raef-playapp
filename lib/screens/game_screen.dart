import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/audio.dart';
import '../core/models.dart';
import '../core/strings.dart';
import '../core/theme.dart';
import '../games/registry.dart';
import '../games/round.dart';
import '../widgets/common.dart';
import '../widgets/raef.dart';
import 'result_screen.dart';

class _Round {
  _Round(this.pack, this.item);
  final Pack pack;
  final Map<String, dynamic> item;
}

/// Plays one content pack: a short series of rounds, then the result.
class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.pack});
  final Pack pack;
  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  final _rnd = Random();
  late final List<_Round> rounds;
  int index = 0;
  int totalMistakes = 0;
  int firstTry = 0;
  bool roundDone = false;
  RaefMood mood = RaefMood.idle;
  int moodTick = 0;
  String? bubble;
  Timer? _next;
  Timer? _bubbleReset;

  @override
  void initState() {
    super.initState();
    rounds = _buildRounds();
    WidgetsBinding.instance.addPostFrameCallback((_) => _introRound());
  }

  List<_Round> _buildRounds() {
    final p = widget.pack;
    final adv = AppScope.read(context).adventure;
    if (p.template == 'test') {
      final out = <_Round>[];
      for (final s in (p.raw['sources'] as List)) {
        final m = (s as Map).cast<String, dynamic>();
        final src = adv.packs[m['pack']];
        if (src == null) continue;
        final items = [...src.items]..shuffle(_rnd);
        for (final it in items.take((m['n'] as num?)?.toInt() ?? 1)) {
          out.add(_Round(src, it));
        }
      }
      return out;
    }
    final items = [...p.items]..shuffle(_rnd);
    return items.take(min(p.rounds, items.length)).map((e) => _Round(p, e)).toList();
  }

  RoundCtx _ctx(String lang) {
    final r = rounds[index];
    return RoundCtx(
      pack: r.pack,
      item: r.item,
      lang: lang,
      speak: (parts) => Sound.I.say(parts),
      onWrong: ({Speech? said}) => _wrong(said),
      onGood: ({Speech? said}) => _good(said),
      onDone: (m, {Speech? said}) => _done(m, said),
    );
  }

  void _introRound() {
    if (!mounted) return;
    final lang = AppScope.read(context).lang;
    final ctx = _ctx(lang);
    setState(() {
      bubble = null;
      mood = RaefMood.idle;
    });
    Sound.I.say([Speech(ctx.instruction(), lang), ctx.speech(rounds[index].item['say'])]);
  }

  void _setBubble(String text, RaefMood m) {
    _bubbleReset?.cancel();
    setState(() {
      bubble = text;
      mood = m;
      moodTick++;
    });
    _bubbleReset = Timer(const Duration(milliseconds: 1800), () {
      if (mounted && !roundDone) setState(() => bubble = null);
    });
  }

  void _wrong(Speech? said) {
    final lang = AppScope.read(context).lang;
    Sound.I.play(Sfx.wrong);
    final t = tr('tryAgain', lang);
    _setBubble(t, RaefMood.oops);
    Sound.I.say([said, Speech(t, lang)]);
  }

  void _good(Speech? said) {
    Sound.I.play(Sfx.pop);
    if (said != null) Sound.I.say([said]);
  }

  void _done(int mistakes, Speech? said) {
    final lang = AppScope.read(context).lang;
    totalMistakes += mistakes;
    if (mistakes == 0) firstTry++;
    roundDone = true;
    Sound.I.play(Sfx.correct);
    final p = Sound.I.pickRandom(praise[lang] ?? praise['en']!);
    _setBubble(p, RaefMood.happy);
    Sound.I.say([said, Speech(p, lang)]);
    _next = Timer(const Duration(milliseconds: 2000), _advance);
  }

  void _advance() {
    if (!mounted) return;
    if (index + 1 >= rounds.length) {
      _finish();
      return;
    }
    setState(() {
      index++;
      roundDone = false;
    });
    _introRound();
  }

  void _finish() {
    final n = rounds.length;
    int stars;
    if (widget.pack.template == 'test') {
      final f = firstTry / n;
      stars = f >= 0.9 ? 3 : (f >= 0.6 ? 2 : 1);
    } else {
      final ratio = totalMistakes / n;
      stars = ratio == 0 ? 3 : (ratio <= 0.5 ? 2 : 1);
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => ResultScreen(pack: widget.pack, stars: stars, score: firstTry, total: n),
      ),
    );
  }

  @override
  void dispose() {
    _next?.cancel();
    _bubbleReset?.cancel();
    Sound.I.stopSpeaking();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final sc = uiScale(context);
    final ctx = _ctx(st.lang);
    final r = rounds[index];
    final builder = templates[r.pack.template];
    final instruction = ctx.instruction();
    return Scaffold(
      body: SkyBackground(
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
                    Expanded(
                      child: _Progress(total: rounds.length, index: index, done: roundDone),
                    ),
                  ],
                ),
                SizedBox(height: 10 * sc),
                RaefGuide(
                  message: bubble ?? instruction,
                  mood: mood,
                  moodTick: moodTick,
                  maxLines: 3,
                  onTap: () => Sound.I.say([Speech(instruction, st.lang), ctx.speech(r.item['say'])]),
                ),
                SizedBox(height: 12 * sc),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 350),
                    transitionBuilder: (child, a) => FadeTransition(
                      opacity: a,
                      child: ScaleTransition(scale: Tween(begin: 0.92, end: 1.0).animate(a), child: child),
                    ),
                    child: builder == null
                        ? Center(child: Text('Unknown game: ${r.pack.template}', style: txt(20)))
                        : builder(ctx, ValueKey('round$index')),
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

class _Progress extends StatelessWidget {
  const _Progress({required this.total, required this.index, required this.done});
  final int total;
  final int index;
  final bool done;
  @override
  Widget build(BuildContext context) {
    final sc = uiScale(context);
    return Container(
      height: 30 * sc,
      padding: EdgeInsets.symmetric(horizontal: 8 * sc),
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.7), borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          for (var i = 0; i < total; i++)
            AnimatedScale(
              duration: const Duration(milliseconds: 300),
              scale: i == index ? 1.3 : 1,
              child: Icon(
                Icons.star_rounded,
                size: 20 * sc,
                color: (i < index || (i == index && done))
                    ? Palette.yellow
                    : (i == index ? Palette.orange.withValues(alpha: 0.5) : Colors.black12),
              ),
            ),
        ],
      ),
    );
  }
}
