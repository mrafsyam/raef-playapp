import 'dart:async';

import 'package:flutter/material.dart';

import 'package:raef_playapp/core/app_state.dart';
import 'package:raef_playapp/core/audio.dart';
import 'package:raef_playapp/core/models.dart';
import 'package:raef_playapp/core/strings.dart';
import 'package:raef_playapp/core/theme.dart';
import 'package:raef_playapp/widgets/common.dart';
import 'package:raef_playapp/widgets/raef.dart';
import 'package:raef_playapp/screens/game_screen.dart';
import 'package:raef_playapp/screens/gift_screens.dart';
import 'package:raef_playapp/widgets/gift_button.dart';
import 'package:raef_playapp/core/splashes.dart';
import 'package:raef_playapp/widgets/splash.dart';

class ResultScreen extends StatefulWidget {
  const ResultScreen({super.key, required this.pack, required this.stars, required this.score, required this.total});
  final Pack pack;
  final int stars;
  final int score;
  final int total;
  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  int shown = 0;
  List<Stop> unlocked = [];
  int gain = 0;
  final List<Timer> _timers = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final st = AppScope.read(context);
      unlocked = st.recordStars(widget.pack.id, widget.stars);
      gain = st.lastGain;
      Sound.I.play(Sfx.win);
      final lang = st.lang;
      final words = [Speech(tr('wellDone', lang), lang)];
      if (widget.pack.template == 'test') words.add(Speech(tr('certText', lang), lang));
      if (unlocked.isNotEmpty) {
        words.add(Speech('${tr('newPlace', lang)} ${resolveText(unlocked.first.title, lang)}', lang));
      }
      Sound.I.say(words);
      for (var i = 1; i <= widget.stars; i++) {
        _timers.add(
          Timer(Duration(milliseconds: 500 + i * 450), () {
            if (!mounted) return;
            setState(() => shown = i);
            Sound.I.play(Sfx.star);
          }),
        );
      }
      if (unlocked.isNotEmpty) {
        _timers.add(Timer(Duration(milliseconds: 900 + widget.stars * 450), () => Sound.I.play(Sfx.unlock)));
      }
      setState(() {});
    });
  }

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final sc = uiScale(context);
    final lang = st.lang;
    final isTest = widget.pack.template == 'test';
    final starSize = 64 * sc;
    return Scaffold(
      body: SkyBackground(
        child: SafeArea(
          child: Stack(
            children: [
              // Landscape: Raef celebrating on the left, the result on the right.
              Row(
                children: [
                  Expanded(
                    flex: 4,
                    child: Center(child: RaefCelebrate(height: MediaQuery.sizeOf(context).height * 0.78)),
                  ),
                  Expanded(
                    flex: 6,
                    child: Center(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.all(12 * sc),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: 520 * sc),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: EdgeInsets.all(14 * sc),
                                decoration: BoxDecoration(
                                  color: isTest ? const Color(0xFFFFFBEA) : Colors.white,
                                  borderRadius: BorderRadius.circular(30 * sc),
                                  border: isTest ? Border.all(color: Palette.yellow, width: 6 * sc) : null,
                                  boxShadow: const [
                                    BoxShadow(color: Color(0x33000000), blurRadius: 10, offset: Offset(0, 5)),
                                  ],
                                ),
                                child: Column(
                                  children: [
                                    if (isTest)
                                      Text(
                                        '🏅 ${tr('certificate', lang)} 🏅',
                                        style: txt(30 * sc, color: Palette.orange),
                                      ),
                                    Text(
                                      isTest
                                          ? tr('certText', lang)
                                          : tr(widget.stars >= 2 ? 'wellDone' : 'goodTry', lang),
                                      textAlign: TextAlign.center,
                                      style: txt(isTest ? 24 * sc : 38 * sc),
                                    ),
                                    SizedBox(height: 10 * sc),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        for (var i = 1; i <= 3; i++)
                                          AnimatedScale(
                                            scale: i <= shown ? 1 : 0.6,
                                            duration: const Duration(milliseconds: 350),
                                            curve: Curves.elasticOut,
                                            child: Icon(
                                              Icons.star_rounded,
                                              size: starSize,
                                              color: i <= shown ? Palette.yellow : Colors.black12,
                                            ),
                                          ),
                                      ],
                                    ),
                                    if (gain > 0 && shown >= widget.stars) ...[
                                      SizedBox(height: 6 * sc),
                                      StarGainChip(gain: gain),
                                    ],
                                    if (isTest)
                                      Text(
                                        '${tr('score', lang)}: ${widget.score} / ${widget.total}',
                                        style: txt(26 * sc),
                                      ),
                                    if (!isTest && widget.stars < 3)
                                      Text(
                                        tr('playFor3', lang),
                                        textAlign: TextAlign.center,
                                        style: txt(17 * sc, weight: 500, color: Palette.ink.withValues(alpha: 0.7)),
                                      ),
                                    if (unlocked.isNotEmpty) ...[
                                      SizedBox(height: 10 * sc),
                                      Container(
                                        padding: EdgeInsets.symmetric(horizontal: 14 * sc, vertical: 8 * sc),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFDFF7D8),
                                          borderRadius: BorderRadius.circular(16),
                                        ),
                                        child: Text(
                                          '${unlocked.first.icon}  ${tr('newPlace', lang)}\n${resolveText(unlocked.first.title, lang)}',
                                          textAlign: TextAlign.center,
                                          style: txt(22 * sc, color: const Color(0xFF2E7D32)),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              if (AppScope.of(context).giftsPending > 0) ...[
                                SizedBox(height: 16 * sc),
                                Bouncy(
                                  onTap: () => Navigator.of(
                                    context,
                                  ).pushReplacement(MaterialPageRoute(builder: (_) => const GiftPickScreen())),
                                  child: Container(
                                    padding: EdgeInsets.symmetric(horizontal: 26 * sc, vertical: 14 * sc),
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(colors: [Color(0xFFFF80AB), Color(0xFFD81B60)]),
                                      borderRadius: BorderRadius.circular(40),
                                      border: Border.all(color: Colors.white, width: 4),
                                      boxShadow: const [BoxShadow(color: Color(0x55D81B60), blurRadius: 16)],
                                    ),
                                    child: Text(
                                      lang == 'ms'
                                          ? '🎁  Pilih hadiah!'
                                          : (lang == 'zh' ? '🎁  选礼物!' : '🎁  Pick a gift!'),
                                      style: txt(28 * sc, color: Colors.white),
                                    ),
                                  ),
                                ),
                              ] else ...[
                                SizedBox(height: 12 * sc),
                                const GiftStarBar(),
                              ],
                              SizedBox(height: 12 * sc),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  RoundButton(
                                    icon: Icons.replay_rounded,
                                    color: Palette.blue,
                                    iconColor: Colors.white,
                                    size: 64 * sc,
                                    onTap: () => Navigator.of(
                                      context,
                                    ).pushReplacement(MaterialPageRoute(builder: (_) => GameScreen(pack: widget.pack))),
                                  ),
                                  SizedBox(width: 30 * sc),
                                  RoundButton(
                                    icon: Icons.arrow_forward_rounded,
                                    color: Palette.green,
                                    iconColor: Colors.white,
                                    size: 76 * sc,
                                    // A new place opened: "Next Stop!" splash, then back to the place.
                                    onTap: () => unlocked.isEmpty
                                        ? Navigator.of(context).pop()
                                        : showSplash(
                                            context,
                                            Splashes.I.byId('place'),
                                            subtitle: resolveText(unlocked.first.title, lang),
                                            replace: true,
                                          ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const Positioned.fill(child: Confetti()),
            ],
          ),
        ),
      ),
    );
  }
}
