import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_state.dart';
import '../core/audio.dart';
import '../core/models.dart';
import '../core/strings.dart';
import '../core/theme.dart';
import '../games/registry.dart';
import '../games/round.dart';
import '../widgets/common.dart';
import '../widgets/raef.dart';
import '../apps/quick_game/result_screen.dart';

class _Round {
  _Round(this.pack, this.item);
  final Pack pack;
  final Map<String, dynamic> item;
}

/// Plays one content pack: a short series of rounds, then the result.
class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.pack, this.onFinish});
  final Pack pack;

  /// Called instead of opening the usual result screen (Baca Buku uses its own).
  final void Function(BuildContext context, int stars, int firstTry, int total)? onFinish;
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
  int celebrateTick = 0;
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
    // Draw [p.rounds] items; small packs repeat (reshuffled) without
    // asking the same question twice in a row.
    final out = <_Round>[];
    var bag = <Map<String, dynamic>>[];
    while (out.length < p.rounds && p.items.isNotEmpty) {
      if (bag.isEmpty) bag = [...p.items]..shuffle(_rnd);
      var it = bag.removeLast();
      if (out.isNotEmpty && identical(out.last.item, it) && bag.isNotEmpty) {
        final other = bag.removeLast();
        bag.add(it);
        it = other;
      }
      out.add(_Round(p, it));
    }
    return out;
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
    final st = AppScope.read(context);
    final lang = st.lang;
    if (st.sfx) HapticFeedback.selectionClick();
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
    final st = AppScope.read(context);
    final lang = st.lang;
    if (st.sfx) HapticFeedback.mediumImpact();
    totalMistakes += mistakes;
    if (mistakes == 0) firstTry++;
    roundDone = true;
    celebrateTick++;
    Sound.I.playCorrect();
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
    Sound.I.play(Sfx.whoosh);
    setState(() {
      index++;
      roundDone = false;
    });
    _introRound();
  }

  /// Home in a game asks first, so an accidental tap doesn't lose the round.
  Future<void> _askQuit() async {
    final lang = AppScope.read(context).lang;
    Sound.I.say([Speech(tr('quitAsk', lang), lang)]);
    final quit = await showDialog<bool>(
      context: context,
      barrierColor: const Color(0x99203040),
      builder: (_) => const QuitDialog(),
    );
    if (quit == true && mounted) Navigator.of(context).pop();
  }

  void _finish() {
    final n = rounds.length;
    int stars;
    if (widget.pack.template == 'test') {
      // Right on the first try: 8-12 of 12 = 3 stars, 4-7 = 2, 0-3 = 1.
      final f = firstTry / n;
      stars = f >= 8 / 12 ? 3 : (f >= 4 / 12 ? 2 : 1);
    } else {
      // Wrong taps in the whole game: 0-3 = 3 stars, 4-6 = 2, more = 1.
      stars = totalMistakes <= 3 ? 3 : (totalMistakes <= 6 ? 2 : 1);
    }
    if (widget.onFinish != null) {
      widget.onFinish!(context, stars, firstTry, n);
      return;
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
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _askQuit();
      },
      child: Scaffold(
        body: SkyBackground(
          child: Stack(
            children: [
              SafeArea(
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
                            onTap: _askQuit,
                          ),
                          SizedBox(width: 10 * sc),
                          // Raef's instruction shares the top bar, so the game gets the height.
                          Expanded(
                            flex: 3,
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: RaefGuide(
                                message: bubble ?? instruction,
                                mood: mood,
                                moodTick: moodTick,
                                maxLines: 2,
                                compact: true,
                                avatarSize: 52 * sc.clamp(1.0, 1.3),
                                onTap: () => Sound.I.say([Speech(instruction, st.lang), ctx.speech(r.item['say'])]),
                              ),
                            ),
                          ),
                          SizedBox(width: 10 * sc),
                          Expanded(
                            flex: 2,
                            child: _Progress(total: rounds.length, index: index, done: roundDone),
                          ),
                        ],
                      ),
                      SizedBox(height: 10 * sc),
                      Expanded(
                        // Next question: slides in from the right with a small bounce
                        // while the old one slides off to the left (~0.5 s).
                        child: ClipRect(
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 520),
                            reverseDuration: const Duration(milliseconds: 380),
                            transitionBuilder: (child, a) {
                              final incoming = child.key == ValueKey('round$index');
                              final curved = CurvedAnimation(
                                parent: a,
                                curve: incoming ? Curves.easeOutBack : Curves.easeIn,
                              );
                              return SlideTransition(
                                position: Tween(
                                  begin: incoming ? const Offset(1.05, 0) : const Offset(-1.05, 0),
                                  end: Offset.zero,
                                ).animate(curved),
                                child: FadeTransition(
                                  opacity: Tween(begin: incoming ? 0.4 : 0.0, end: 1.0).animate(a),
                                  child: child,
                                ),
                              );
                            },
                            child: builder == null
                                ? Center(child: Text('Unknown game: ${r.pack.template}', style: txt(20)))
                                : builder(ctx, ValueKey('round$index')),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned.fill(
                child: RaefCelebratePop(tick: celebrateTick, height: 200 * sc),
              ),
            ],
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
    final finished = index + (done ? 1 : 0);
    return Container(
      height: 34 * sc,
      padding: EdgeInsets.symmetric(horizontal: 8 * sc, vertical: 6 * sc),
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.75), borderRadius: BorderRadius.circular(20)),
      child: Row(
        children: [
          Icon(Icons.star_rounded, color: Palette.yellow, size: 24 * sc),
          SizedBox(width: 6 * sc),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: total == 0 ? 0 : finished / total),
                duration: const Duration(milliseconds: 400),
                builder: (_, v, __) => LinearProgressIndicator(
                  value: v,
                  minHeight: 16 * sc,
                  color: Palette.orange,
                  backgroundColor: Colors.black.withValues(alpha: 0.08),
                ),
              ),
            ),
          ),
          SizedBox(width: 8 * sc),
          Text('${min(index + 1, total)}/$total', style: txt(18 * sc)),
        ],
      ),
    );
  }
}

/// "Nak berhenti?": a big green button to keep playing, a small home button to leave.
class QuitDialog extends StatelessWidget {
  const QuitDialog({super.key});
  @override
  Widget build(BuildContext context) {
    final lang = AppScope.of(context).lang;
    final sc = uiScale(context);
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28 * sc)),
      child: Padding(
        padding: EdgeInsets.all(18 * sc),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            RaefAvatar(size: 110 * sc, mood: RaefMood.oops),
            SizedBox(width: 16 * sc),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(tr('quitAsk', lang), style: txt(26 * sc)),
                SizedBox(height: 12 * sc),
                Bouncy(
                  onTap: () => Navigator.of(context).pop(false),
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 28 * sc, vertical: 14 * sc),
                    decoration: BoxDecoration(
                      color: Palette.green,
                      borderRadius: BorderRadius.circular(40),
                      boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 6, offset: Offset(0, 3))],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.play_arrow_rounded, color: Colors.white, size: 38 * sc),
                        SizedBox(width: 4 * sc),
                        Text(tr('playOn', lang), style: txt(26 * sc, weight: 700, color: Colors.white)),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 12 * sc),
                RoundButton(
                  icon: Icons.home_rounded,
                  color: Palette.yellow,
                  size: 46 * sc,
                  onTap: () => Navigator.of(context).pop(true),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
