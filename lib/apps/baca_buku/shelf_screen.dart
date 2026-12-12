import 'package:flutter/material.dart';
import 'package:raef_playapp/core/app_state.dart';
import 'package:raef_playapp/core/audio.dart';
import 'package:raef_playapp/core/books.dart';
import 'package:raef_playapp/core/models.dart';
import 'package:raef_playapp/core/strings.dart';
import 'package:raef_playapp/core/theme.dart';
import 'package:raef_playapp/widgets/common.dart';
import 'package:raef_playapp/widgets/gift_button.dart';

import 'reader_screen.dart';

/// Baca Buku shelf: books grouped by level. Finishing every book of a level
/// opens the next one.
class ShelfScreen extends StatefulWidget {
  const ShelfScreen({super.key});
  @override
  State<ShelfScreen> createState() => _ShelfScreenState();
}

class _ShelfScreenState extends State<ShelfScreen> {
  final Map<String, int> shakes = {};

  void _open(Book b, bool open, int lowerLevel, int left) {
    final st = AppScope.read(context);
    final lang = st.lang;
    if (!open) {
      setState(() => shakes[b.id] = (shakes[b.id] ?? 0) + 1);
      Sound.I.play(Sfx.wrong);
      Sound.I.say([
        Speech(tr('levelLocked', lang, args: {'n': '$lowerLevel', 'm': '$left'}), lang),
      ]);
      return;
    }
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => ReaderScreen(book: b)));
  }

  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final sc = uiScale(context);
    final lang = st.lang;
    final books = st.library.forLang(lang);
    final levels = {for (final b in books) b.level}.toList()..sort();
    // The next book to read: first unread book in an open level.
    String? next;
    for (final l in levels) {
      if (!st.levelOpen(l, lang)) break;
      for (final b in books.where((b) => b.level == l)) {
        if (!st.bookDone(b.id)) {
          next = b.id;
          break;
        }
      }
      if (next != null) break;
    }
    final btn = 48 * sc.clamp(1.0, 1.3);
    return Scaffold(
      body: SkyBackground(
        top: const Color(0xFFFFD9A0),
        bottom: const Color(0xFFFFF1D6),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(12 * sc, 8 * sc, 12 * sc, 4 * sc),
                child: SizedBox(
                  height: btn,
                  child: Row(
                    children: [
                      RoundButton(
                        icon: Icons.home_rounded,
                        color: Palette.yellow,
                        size: btn,
                        onTap: () => Navigator.of(context).pop(),
                      ),
                      const Spacer(),
                      if (books.isNotEmpty) const GiftProgress(),
                      const Spacer(),
                      GiftButton(pending: st.giftsPending, size: btn, onTap: () => openGifts(context)),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: books.isEmpty
                    ? Center(
                        child: Padding(
                          padding: EdgeInsets.all(24 * sc),
                          child: Text(tr('noBooks', lang), style: txt(26 * sc), textAlign: TextAlign.center),
                        ),
                      )
                    : LayoutBuilder(
                        builder: (context, c) {
                          final gap = 12 * sc;
                          final pad = 14 * sc;
                          // One row per level; covers scroll sideways. Cover size
                          // follows the screen height so a whole row is visible.
                          final w = ((c.maxHeight - 50 * sc) / 1.15).clamp(110.0, 260.0);
                          return ListView(
                            padding: EdgeInsets.fromLTRB(pad, 4 * sc, pad, 16 * sc),
                            children: [
                              for (final l in levels) ...[
                                _LevelHeader(level: l, open: st.levelOpen(l, lang), books: books),
                                SizedBox(height: 8 * sc),
                                SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  clipBehavior: Clip.none,
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      for (final b in books.where((b) => b.level == l))
                                        Padding(
                                          padding: EdgeInsets.only(right: gap),
                                          child: Shake(
                                            trigger: shakes[b.id] ?? 0,
                                            child: _Cover(
                                              book: b,
                                              width: w,
                                              open: st.levelOpen(l, lang),
                                              done: st.bookDone(b.id),
                                              stars: st.bookStars[b.id] ?? 0,
                                              glow: b.id == next,
                                              onTap: () {
                                                final lower = levels.lastWhere((x) => x < l, orElse: () => l);
                                                final left = books
                                                    .where((x) => x.level < l && !st.bookDone(x.id))
                                                    .length;
                                                _open(b, st.levelOpen(l, lang), lower, left);
                                              },
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                SizedBox(height: 16 * sc),
                              ],
                            ],
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LevelHeader extends StatelessWidget {
  const _LevelHeader({required this.level, required this.open, required this.books});
  final int level;
  final bool open;
  final List<Book> books;
  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final sc = uiScale(context).clamp(1.0, 1.3);
    final inLevel = books.where((b) => b.level == level).toList();
    final done = inLevel.where((b) => st.bookDone(b.id)).length;
    final name = resolveText(st.library.levelName(level), st.lang);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 14 * sc, vertical: 5 * sc),
      decoration: BoxDecoration(
        color: open ? const Color(0xFFD7F5D0) : const Color(0xFFE6E6E6),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: open ? Palette.green : Colors.black26, width: 2),
      ),
      child: Row(
        children: [
          if (!open) ...[Icon(Icons.lock_rounded, size: 24 * sc, color: Colors.black54), SizedBox(width: 6 * sc)],
          Text(tr('level', st.lang, args: {'n': '$level'}), style: txt(22 * sc, weight: 700)),
          SizedBox(width: 8 * sc),
          Text('⭐' * level.clamp(1, 3), style: TextStyle(fontSize: 18 * sc)),
          SizedBox(width: 6 * sc),
          Expanded(
            child: Text(name, style: txt(20 * sc, weight: 500), overflow: TextOverflow.ellipsis),
          ),
          if (open) Text('$done/${inLevel.length} ✔', style: txt(18 * sc, color: Palette.green)),
        ],
      ),
    );
  }
}

class _Cover extends StatefulWidget {
  const _Cover({
    required this.book,
    required this.width,
    required this.open,
    required this.done,
    required this.stars,
    required this.glow,
    required this.onTap,
  });
  final Book book;
  final double width;
  final bool open;
  final bool done;
  final int stars;
  final bool glow;
  final VoidCallback onTap;
  @override
  State<_Cover> createState() => _CoverState();
}

class _CoverState extends State<_Cover> with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat(reverse: true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = AppScope.of(context).lang;
    final w = widget.width;
    Widget pic = widget.book.cover == null
        ? Container(
            color: Palette.tiles[1],
            child: const Center(child: Text('📖', style: TextStyle(fontSize: 48))),
          )
        : Image.asset('assets/${widget.book.cover}', fit: BoxFit.cover, width: w, height: w * 0.75);
    if (!widget.open) {
      pic = ColorFiltered(
        colorFilter: const ColorFilter.matrix([
          0.33, 0.33, 0.33, 0, 20, //
          0.33, 0.33, 0.33, 0, 20,
          0.33, 0.33, 0.33, 0, 20,
          0, 0, 0, 1, 0,
        ]),
        child: pic,
      );
    }
    final card = Container(
      width: w,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: widget.glow ? Palette.green : Colors.white, width: widget.glow ? 5 : 3),
        boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 4))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            children: [
              SizedBox(width: w, height: w * 0.75, child: pic),
              if (!widget.open)
                Positioned.fill(
                  child: Center(
                    child: Icon(Icons.lock_rounded, size: w * 0.3, color: Colors.white),
                  ),
                ),
              if (widget.done)
                Positioned(
                  right: 6,
                  top: 6,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(color: Palette.green, shape: BoxShape.circle),
                    child: Icon(Icons.check_rounded, color: Colors.white, size: w * 0.13),
                  ),
                ),
              if (widget.glow)
                Positioned(
                  left: 6,
                  top: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(color: Palette.orange, borderRadius: BorderRadius.circular(12)),
                    child: Text('✨', style: TextStyle(fontSize: w * 0.1)),
                  ),
                ),
            ],
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(6, 6, 6, 4),
            child: Text(
              resolveText(widget.book.title, lang),
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: txt((w * 0.095).clamp(13.0, 22.0), height: 1.15),
            ),
          ),
          if (widget.done)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: StarRow(stars: widget.stars, size: (w * 0.1).clamp(14.0, 24.0)),
            ),
        ],
      ),
    );
    return Bouncy(
      onTap: widget.onTap,
      child: widget.glow
          ? AnimatedBuilder(
              animation: _c,
              builder: (_, child) => Transform.scale(scale: 1 + 0.03 * _c.value, child: child),
              child: RepaintBoundary(child: card),
            )
          : card,
    );
  }
}

/// Books toward the next gift: books that fill up, then the gift. No
/// sentence to read; tapping it says how many books are left.
class GiftProgress extends StatelessWidget {
  const GiftProgress({super.key});
  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    final sc = uiScale(context).clamp(1.0, 1.3);
    const per = AppState.booksPerGift;
    final have = st.booksDone % per;
    final say = tr('giftBooks', st.lang, args: {'n': '${per - have}'});
    return Bouncy(
      onTap: () => Sound.I.say([Speech(say, st.lang)]),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14 * sc, vertical: 5 * sc),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.9), borderRadius: BorderRadius.circular(30)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < per; i++)
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 3 * sc),
                child: Opacity(
                  opacity: i < have ? 1 : 0.25,
                  child: Text('📕', style: TextStyle(fontSize: 24 * sc)),
                ),
              ),
            Icon(Icons.arrow_forward_rounded, size: 22 * sc, color: Palette.ink.withValues(alpha: 0.5)),
            SizedBox(width: 4 * sc),
            Text('🎁', style: TextStyle(fontSize: 26 * sc)),
          ],
        ),
      ),
    );
  }
}
