import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:raef_playapp/core/app_state.dart';
import 'package:raef_playapp/core/audio.dart';
import 'package:raef_playapp/core/books.dart';
import 'package:raef_playapp/core/models.dart';
import 'package:raef_playapp/core/phone_volume.dart';
import 'package:raef_playapp/core/syllables.dart';
import 'package:raef_playapp/core/theme.dart';
import 'package:raef_playapp/screens/game_screen.dart';
import 'package:raef_playapp/widgets/common.dart';

import 'book_done_screen.dart';

/// Reads a book page by page. Each page reads itself aloud and lights up
/// each word as it is spoken; tapping a word says just that word.
class ReaderScreen extends StatefulWidget {
  const ReaderScreen({super.key, required this.book});
  final Book book;
  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  int page = 0;
  int? hlStart; // character range of the word being read
  int? hlEnd;
  bool readDone = false;
  int _readToken = 0;

  /// The language this book is read in. Starts as the app language; the BM/EN
  /// switch in the top bar changes it for the rest of the book only.
  String? _lang;

  Book get book => widget.book;

  /// Languages this book has text in, in switch order (BM first).
  List<String> get _langs {
    final t = book.title;
    if (t is! Map) return const [];
    return ['ms', 'en', 'zh'].where((l) => t.containsKey(l)).toList();
  }

  String get lang => _lang ?? AppScope.read(context).lang;

  @override
  void initState() {
    super.initState();
    // Raf: no background music while a book is read, so the words are clear.
    Sound.I.holdMusic();
    PhoneVolume.I.refresh().then((_) {
      if (mounted) setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _read());
  }

  Future<void> _volume(int dir) async {
    final v = PhoneVolume.I;
    await v.step(dir);
    // Without the phone's own volume the app can only make the voice softer.
    if (!v.native) Sound.I.voiceVolume = v.fraction;
    if (!mounted) return;
    setState(() {});
    // A little tap so the child hears how loud it is now.
    Sound.I.play(Sfx.tap);
  }

  void _setLang(String l) {
    if (l == lang) return;
    Sound.I.play(Sfx.tap);
    setState(() => _lang = l);
    _read();
  }

  String _text(String lang) => resolveText(book.pages[page].text, lang);

  Future<void> _read() async {
    if (!mounted) return;
    final token = ++_readToken;
    setState(() {
      readDone = false;
      hlStart = hlEnd = null;
    });
    final audio = book.pages[page].audio;
    final lang = this.lang;
    await Sound.I.readAloud(
      _text(lang),
      lang,
      audioAsset: audio == null ? null : resolveText(audio, lang),
      chunks: book.pages[page].chunksFor(lang),
      onWord: (s, e) {
        if (!mounted || token != _readToken) return;
        setState(() {
          hlStart = s;
          hlEnd = e;
        });
      },
    );
    if (mounted && token == _readToken) {
      setState(() {
        readDone = true;
        hlStart = hlEnd = null;
      });
    }
  }

  void _go(int delta) {
    final n = page + delta;
    if (n < 0) return;
    if (n >= book.pages.length) {
      _questions();
      return;
    }
    Sound.I.play(Sfx.tap);
    setState(() => page = n);
    _read();
  }

  void _questions() {
    final lang = this.lang;
    _readToken++;
    Sound.I.stopSpeaking();
    if (book.questions.isEmpty) {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => BookDoneScreen(book: book, stars: 3)));
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => GameScreen(
          pack: book.questionPack(lang),
          onFinish: (ctx, stars, firstTry, total) => Navigator.of(ctx).pushReplacement(
            MaterialPageRoute(
              builder: (_) => BookDoneScreen(book: book, stars: stars),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _readToken++;
    Sound.I.stopSpeaking();
    Sound.I.releaseMusic();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    AppScope.of(context);
    final lang = this.lang;
    final sc = uiScale(context);
    final p = book.pages[page];
    final last = page == book.pages.length - 1;
    // The picture keeps its own shape (4:3 or wider), with rounded corners.
    final picture = p.image == null
        ? const SizedBox()
        : ClipRRect(
            borderRadius: BorderRadius.circular(22 * sc),
            child: Image.asset('assets/${p.image}', fit: BoxFit.contain),
          );
    final words = _WordsCard(
      text: _text(lang),
      marked: p.syllables is Map ? (p.syllables as Map)[lang] as String? : null,
      lang: lang,
      hlStart: hlStart,
      hlEnd: hlEnd,
    );
    return Scaffold(
      body: SkyBackground(
        top: const Color(0xFFFFE3B3),
        bottom: const Color(0xFFFFF6E3),
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(12 * sc, 8 * sc, 12 * sc, 10 * sc),
            child: Column(
              children: [
                Row(
                  children: [
                    RoundButton(
                      icon: Icons.close_rounded,
                      color: Palette.yellow,
                      size: 46 * sc.clamp(1.0, 1.3),
                      onTap: () => Navigator.of(context).pop(),
                    ),
                    SizedBox(width: 12 * sc),
                    Expanded(
                      child: _PageDots(total: book.pages.length, index: page),
                    ),
                    SizedBox(width: 12 * sc),
                    _VolumePill(
                      fraction: PhoneVolume.I.fraction,
                      height: 46 * sc.clamp(1.0, 1.3),
                      onDown: () => _volume(-1),
                      onUp: () => _volume(1),
                    ),
                    SizedBox(width: 12 * sc),
                    if (_langs.length > 1)
                      _LangSwitch(langs: _langs, current: lang, height: 46 * sc.clamp(1.0, 1.3), onPick: _setLang)
                    else
                      SizedBox(width: 46 * sc.clamp(1.0, 1.3)),
                  ],
                ),
                SizedBox(height: 8 * sc),
                // Like an open book: the picture on the left, the words and
                // the page buttons on the right.
                Expanded(
                  child: Row(
                    children: [
                      Expanded(flex: 6, child: Center(child: picture)),
                      SizedBox(width: 12 * sc),
                      Expanded(
                        flex: 4,
                        child: Column(
                          children: [
                            Expanded(child: words),
                            SizedBox(height: 10 * sc),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                Opacity(
                                  opacity: page == 0 ? 0.35 : 1,
                                  child: RoundButton(
                                    icon: Icons.arrow_back_rounded,
                                    color: Palette.yellow,
                                    size: 56 * sc.clamp(1.0, 1.3),
                                    onTap: page == 0 ? null : () => _go(-1),
                                  ),
                                ),
                                RoundButton(
                                  icon: Icons.volume_up_rounded,
                                  color: const Color(0xFFC8F0C0),
                                  size: 56 * sc.clamp(1.0, 1.3),
                                  onTap: _read,
                                ),
                                _NextButton(
                                  glow: readDone,
                                  last: last,
                                  size: 56 * sc.clamp(1.0, 1.3),
                                  onTap: () => _go(1),
                                ),
                              ],
                            ),
                          ],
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

/// Volume in the reader's top bar: a big - and + with five bars between, so
/// a child can make the reading voice louder without the phone's buttons.
class _VolumePill extends StatelessWidget {
  const _VolumePill({required this.fraction, required this.height, required this.onDown, required this.onUp});
  final double fraction;
  final double height;
  final VoidCallback onDown;
  final VoidCallback onUp;

  static const _brown = Color(0xFF5A4030);

  Widget _button(IconData icon, String label, VoidCallback onTap) => Semantics(
    button: true,
    label: label,
    child: Bouncy(
      onTap: onTap,
      child: Container(
        width: height - 8,
        height: height - 8,
        decoration: const BoxDecoration(color: Palette.yellow, shape: BoxShape.circle),
        child: Icon(icon, color: _brown, size: height * 0.5),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final lit = (fraction * 5).round().clamp(0, 5);
    return Container(
      height: height,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(height / 2),
        border: Border.all(color: _brown, width: 2.5),
        boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 6, offset: Offset(0, 3))],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _button(Icons.remove_rounded, 'Volume down', onDown),
          SizedBox(width: height * 0.15),
          Icon(lit == 0 ? Icons.volume_off_rounded : Icons.volume_up_rounded, color: _brown, size: height * 0.5),
          SizedBox(width: height * 0.1),
          for (var i = 0; i < 5; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              margin: EdgeInsets.symmetric(horizontal: height * 0.04),
              width: height * 0.13,
              height: height * (0.22 + 0.1 * i),
              decoration: BoxDecoration(
                color: i < lit ? const Color(0xFF4CAF50) : const Color(0xFFE6DCD0),
                borderRadius: BorderRadius.circular(height * 0.05),
              ),
            ),
          SizedBox(width: height * 0.15),
          _button(Icons.add_rounded, 'Volume up', onUp),
        ],
      ),
    );
  }
}

/// Big BM | EN switch in the reader's top bar. The chosen side is filled in;
/// tapping the other side reads the page again in that language.
class _LangSwitch extends StatelessWidget {
  const _LangSwitch({required this.langs, required this.current, required this.height, required this.onPick});
  final List<String> langs;
  final String current;
  final double height;
  final ValueChanged<String> onPick;

  static const _labels = {'ms': 'BM', 'en': 'EN', 'zh': '中文'};

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(height / 2),
        border: Border.all(color: const Color(0xFF5A4030), width: 2.5),
        boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 6, offset: Offset(0, 3))],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final l in langs)
            Semantics(
              button: true,
              selected: l == current,
              label: l == 'ms' ? 'Bahasa Melayu' : (l == 'en' ? 'English' : l),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onPick(l),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  constraints: BoxConstraints(minWidth: height * 1.25),
                  alignment: Alignment.center,
                  padding: EdgeInsets.symmetric(horizontal: height * 0.22),
                  decoration: BoxDecoration(
                    color: l == current ? Palette.yellow : Colors.transparent,
                    borderRadius: BorderRadius.circular(height / 2),
                  ),
                  child: Text(
                    _labels[l] ?? l.toUpperCase(),
                    style: TextStyle(
                      fontSize: height * 0.42,
                      fontWeight: FontWeight.w900,
                      color: l == current ? const Color(0xFF5A4030) : const Color(0xFFA89080),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The page's words, coloured syllable by syllable (orange, blue, orange...)
/// so a child sees how each word is spelt. The word being read is
/// highlighted; tap a word to hear it.
class _WordsCard extends StatelessWidget {
  const _WordsCard({required this.text, required this.lang, this.marked, this.hlStart, this.hlEnd});
  final String text;
  final String lang;
  final String? marked; // optional hand-made split, e.g. "mor·ning"
  final int? hlStart;
  final int? hlEnd;

  static const syllableColors = [Color(0xFFF2791C), Color(0xFF3E6CC9)];

  @override
  Widget build(BuildContext context) {
    final sc = uiScale(context);
    final spans = <InlineSpan>[];
    final pieces = splitMarked(text, marked, lang);
    // Group the syllables back into words, keeping each word's place in [text].
    var pos = 0;
    var colour = 0;
    var i = 0;
    while (i < pieces.length) {
      if (pieces[i].trim().isEmpty) {
        spans.add(TextSpan(text: pieces[i]));
        pos += pieces[i].length;
        i++;
        continue;
      }
      final start = pos;
      final syl = <String>[];
      while (i < pieces.length && pieces[i].trim().isNotEmpty) {
        syl.add(pieces[i]);
        pos += pieces[i].length;
        i++;
      }
      final w = syl.join();
      final on = hlStart != null && hlEnd != null && start < hlEnd! && pos > hlStart!;
      final clean = w.replaceAll(RegExp(r'''[^\p{L}\p{N}'-]''', unicode: true), '');
      final tap = clean.isEmpty ? null : (TapGestureRecognizer()..onTap = () => Sound.I.say([Speech(clean, lang)]));
      spans.add(
        TextSpan(
          style: on ? const TextStyle(backgroundColor: Color(0xFFFFE066)) : null,
          children: [
            for (final s in syl)
              TextSpan(
                text: s,
                // Punctuation alone keeps the ink colour and does not use up a turn.
                style: TextStyle(color: _hasLetter(s) ? syllableColors[colour++ % 2] : Palette.ink),
                recognizer: tap,
              ),
          ],
        ),
      );
    }
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16 * sc),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22 * sc),
        boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 8, offset: Offset(0, 4))],
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          // Big, easy-to-read words: size follows the card, shrinks only if it would not fit.
          final size = (c.maxWidth / 8).clamp(26.0, 60.0);
          return Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: SizedBox(
                width: c.maxWidth,
                child: Text.rich(
                  TextSpan(children: spans),
                  textAlign: TextAlign.center,
                  style: txt(size, weight: 700, height: 1.45),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PageDots extends StatelessWidget {
  const _PageDots({required this.total, required this.index});
  final int total;
  final int index;
  @override
  Widget build(BuildContext context) {
    final sc = uiScale(context).clamp(1.0, 1.3);
    // Books now have one short sentence a page (up to ~40 pages): past 15 pages
    // the dots would get too small, so show a progress bar instead.
    if (total > 15) {
      return Center(
        child: Container(
          constraints: BoxConstraints(maxWidth: 420 * sc),
          height: 28 * sc,
          padding: EdgeInsets.all(8 * sc),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(20),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Stack(
              children: [
                Container(color: Colors.black12),
                AnimatedFractionallySizedBox(
                  duration: const Duration(milliseconds: 250),
                  widthFactor: (index + 1) / total,
                  heightFactor: 1,
                  child: Container(color: Palette.orange),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 12 * sc, vertical: 8 * sc),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.85), borderRadius: BorderRadius.circular(20)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < total; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: EdgeInsets.symmetric(horizontal: 3 * sc),
                width: (i == index ? 22 : 12) * sc,
                height: 12 * sc,
                decoration: BoxDecoration(
                  color: i <= index ? Palette.orange : Colors.black12,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Next page. Gently pulses once the page has been read.
class _NextButton extends StatefulWidget {
  const _NextButton({required this.glow, required this.last, required this.size, required this.onTap});
  final bool glow;
  final bool last;
  final double size;
  final VoidCallback onTap;
  @override
  State<_NextButton> createState() => _NextButtonState();
}

class _NextButtonState extends State<_NextButton> with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 700))..repeat(reverse: true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final b = RoundButton(
      icon: widget.last ? Icons.star_rounded : Icons.arrow_forward_rounded,
      color: widget.glow ? Palette.green : Palette.yellow,
      iconColor: widget.glow ? Colors.white : Palette.ink,
      size: widget.size,
      onTap: widget.onTap,
    );
    if (!widget.glow) return b;
    return AnimatedBuilder(
      animation: _c,
      builder: (_, child) => Transform.scale(scale: 1 + 0.08 * _c.value, child: child),
      child: RepaintBoundary(child: b),
    );
  }
}

bool _hasLetter(String s) => RegExp(r'\p{L}', unicode: true).hasMatch(s);
