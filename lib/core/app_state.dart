import 'dart:math';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'books.dart';
import 'models.dart';
import 'puzzles.dart';

/// Settings and progress, saved on the device.
class AppState extends ChangeNotifier {
  AppState(this._prefs, this.adventure, [this.library = Library.empty, this.puzzles = Puzzles.empty]) {
    lang = _prefs.getString('lang') ?? 'ms';
    music = _prefs.getBool('music') ?? true;
    sfx = _prefs.getBool('sfx') ?? true;
    voice = _prefs.getBool('voice') ?? true;
    unlockAll = _prefs.getBool('unlockAll') ?? false;
    introSeen = _prefs.getBool('introSeen') ?? false;
    speechRate = (_prefs.getDouble('speechRate') ?? 0.42).clamp(minSpeechRate, maxSpeechRate);
    gifts = _prefs.getStringList('gifts') ?? [];
    raefAt = _prefs.getInt('raefAt') ?? 0;
    final s = _prefs.getString('stars');
    if (s != null) {
      stars = (jsonDecode(s) as Map).map((k, v) => MapEntry(k as String, (v as num).toInt()));
    }
    final b = _prefs.getString('bookStars');
    if (b != null) {
      bookStars = (jsonDecode(b) as Map).map((k, v) => MapEntry(k as String, (v as num).toInt()));
    }
    final p = _prefs.getString('puzzleStars');
    if (p != null) {
      puzzleStars = (jsonDecode(p) as Map).map((k, v) => MapEntry(k as String, (v as num).toInt()));
    }
    // v1.7: gifts come from one star counter. Saves from before keep the gifts
    // they own and any pick they had waiting; only stars earned from now on
    // add new picks (so an old save doesn't get a pile of picks at once).
    // Stars ever earned. Saves from before v1.7 start from their best stars.
    starBank = _prefs.getInt('giftStarBank') ?? _bestStars;
    final base = _prefs.getInt('giftBase');
    if (base != null) {
      giftBase = base;
    } else {
      final hadSave =
          _prefs.containsKey('stars') || _prefs.containsKey('bookStars') || _prefs.containsKey('puzzleStars');
      final keep = hadSave ? max(gifts.length, _oldGiftsEarned()) : gifts.length;
      giftBase = giftStars - starsPerGift * keep;
      _prefs.setInt('giftBase', giftBase);
      _prefs.setInt('giftStarBank', starBank);
    }
  }

  final SharedPreferences _prefs;
  final Adventure adventure;
  final Library library;
  final Puzzles puzzles;

  /// Brain Teaser + Jom Tulis: best stars per finished item, keyed "maze:ID" / "trace:ID".
  Map<String, int> puzzleStars = {};

  /// Baca Buku: best stars per finished book (read + questions answered).
  Map<String, int> bookStars = {};

  late String lang;
  late bool music;
  late bool sfx;
  late bool voice;
  late bool unlockAll;
  late bool introSeen;
  late double speechRate;
  Map<String, int> stars = {};
  List<String> gifts = []; // collected gift ids, in the order picked

  /// Map stop where Raef last stood, so he can walk to a newly opened place.
  int raefAt = 0;
  void setRaefAt(int i) {
    raefAt = i;
    _prefs.setInt('raefAt', i);
  }

  int get totalStars => stars.values.fold(0, (a, b) => a + b);
  int starsFor(String packId) => stars[packId] ?? 0;

  bool isUnlocked(Stop s) => unlockAll || totalStars >= s.unlockStars;

  /// The one star counter behind gifts: every finished Quick Game game or
  /// test, Brain Teaser puzzle and Jom Tulis word adds its 1-3 stars, and each
  /// finished book adds [bookStarValue]. Replays and re-reads count every time.
  int get giftStars => starBank;
  int starBank = 0;

  int get _bestStars =>
      totalStars + puzzleStars.values.fold<int>(0, (a, b) => a + b) + bookStarValue * bookStars.length;

  void _earn(int n) {
    lastGain = n;
    starBank += n;
    _prefs.setInt('giftStarBank', starBank);
  }

  /// Every [starsPerGift] stars earn one gift pick.
  static const starsPerGift = 2;

  /// A finished book is worth this many stars.
  static const bookStarValue = 2;

  /// Stars already "spent" before the star counter existed (see the constructor).
  int giftBase = 0;

  /// Stars earned since the counter started.
  int get _counted => max(0, giftStars - giftBase);

  int get giftsEarned => min(_counted ~/ starsPerGift, adventure.gifts.length);

  /// Stars toward the next pick (0 or 1 of 2).
  int get starsToNextGift => _counted % starsPerGift;

  bool get allGiftsOwned => adventure.gifts.isNotEmpty && gifts.length >= adventure.gifts.length;

  /// Stars the last finished game, book or puzzle added to the counter.
  int lastGain = 0;

  /// The pre-1.7 rules (a gift per place won, every 3 books, every 3 of a puzzle type), used once to migrate.
  int _oldGiftsEarned() {
    final stops = adventure.stops;
    var n = stops.where((s) => s.unlockStars > 0 && totalStars >= s.unlockStars).length;
    final last = stops.isEmpty ? null : stops.last;
    if (last != null && totalStars >= last.unlockStars && last.games.every((g) => starsFor(g) > 0)) n++;
    n += bookStars.length ~/ 3;
    for (final k in ['maze:', 'trace:', 'jig:', 'word:', 'shadow:']) {
      n += _countDone(k) ~/ 3;
    }
    return min(n, adventure.gifts.length);
  }

  int get booksDone => bookStars.length;

  /// Stars shown per home tile (best result per game, puzzle, word or book).
  int get bookStarTotal => bookStars.values.fold(0, (a, b) => a + b);
  int get brainTeaserStars =>
      puzzleStars.entries.where((e) => !e.key.startsWith('trace:')).fold(0, (a, e) => a + e.value);
  int get writeStars => puzzleStars.entries.where((e) => e.key.startsWith('trace:')).fold(0, (a, e) => a + e.value);
  bool bookDone(String id) => bookStars.containsKey(id);

  /// A level is open when every book of the levels below it (in this language) is done.
  /// A level opens when every book below it is done. It stays open once a book in it was read,
  /// so adding new books to a lower level never locks books a child already reads.
  bool levelOpen(int level, String lang) {
    if (unlockAll) return true;
    final books = library.forLang(lang);
    if (books.any((b) => b.level == level && bookDone(b.id))) return true;
    return books.where((b) => b.level < level).every((b) => bookDone(b.id));
  }

  /// Records a finished book. Returns the levels that opened because of it.
  List<int> recordBook(String id, int value) {
    final levels = {for (final b in library.forLang(lang)) b.level}.toList()..sort();
    final before = levels.where((l) => levelOpen(l, lang)).toSet();
    _earn(bookStarValue);
    if (value > (bookStars[id] ?? 0)) {
      bookStars[id] = value;
      _prefs.setString('bookStars', jsonEncode(bookStars));
      notifyListeners();
    }
    return levels.where((l) => levelOpen(l, lang) && !before.contains(l)).toList();
  }

  int _countDone(String prefix) => puzzleStars.keys.where((k) => k.startsWith(prefix)).length;
  int get mazesDone => _countDone('maze:');
  int get tracesDone => _countDone('trace:');
  int mazeStars(String id) => puzzleStars['maze:$id'] ?? 0;
  int get jigsawsDone => _countDone('jig:');
  int get wordSearchesDone => _countDone('word:');
  int jigsawStars(String id) => puzzleStars['jig:$id'] ?? 0;
  int wordStars(String id) => puzzleStars['word:$id'] ?? 0;
  int get shadowsDone => _countDone('shadow:');
  int shadowStars(String id) => puzzleStars['shadow:$id'] ?? 0;

  /// A shadow match level is open when every puzzle of the levels below it is done.
  bool shadowLevelOpen(int level) =>
      unlockAll || puzzles.shadows.where((m) => m.level < level).every((m) => shadowStars(m.id) > 0);

  List<int> recordShadow(String id, int value) {
    final levels = {for (final m in puzzles.shadows) m.level}.toList()..sort();
    final before = levels.where(shadowLevelOpen).toSet();
    _recordPuzzle('shadow:$id', value);
    return levels.where((l) => shadowLevelOpen(l) && !before.contains(l)).toList();
  }

  /// A jigsaw level is open when every picture of the levels below it is done.
  bool jigsawLevelOpen(int level) =>
      unlockAll || puzzles.jigsaws.where((m) => m.level < level).every((m) => jigsawStars(m.id) > 0);

  /// A word search level is open when every puzzle below it (in this language) is done.
  bool wordLevelOpen(int level) =>
      unlockAll || puzzles.wordSearchesFor(lang).where((m) => m.level < level).every((m) => wordStars(m.id) > 0);

  List<int> recordJigsaw(String id, int value) {
    final levels = {for (final m in puzzles.jigsaws) m.level}.toList()..sort();
    final before = levels.where(jigsawLevelOpen).toSet();
    _recordPuzzle('jig:$id', value);
    return levels.where((l) => jigsawLevelOpen(l) && !before.contains(l)).toList();
  }

  List<int> recordWordSearch(String id, int value) {
    final levels = {for (final m in puzzles.wordSearchesFor(lang)) m.level}.toList()..sort();
    final before = levels.where(wordLevelOpen).toSet();
    _recordPuzzle('word:$id', value);
    return levels.where((l) => wordLevelOpen(l) && !before.contains(l)).toList();
  }

  int traceStars(String id) => puzzleStars['trace:$id'] ?? 0;

  /// A maze level is open when every maze of the levels below it is done.
  bool mazeLevelOpen(int level) =>
      unlockAll || puzzles.mazes.where((m) => m.level < level).every((m) => mazeStars(m.id) > 0);

  /// Records a finished maze. Returns the levels that opened because of it.
  List<int> recordMaze(String id, int value) {
    final levels = {for (final m in puzzles.mazes) m.level}.toList()..sort();
    final before = levels.where(mazeLevelOpen).toSet();
    _recordPuzzle('maze:$id', value);
    return levels.where((l) => mazeLevelOpen(l) && !before.contains(l)).toList();
  }

  void recordTrace(String id, int value) => _recordPuzzle('trace:$id', value);

  void _recordPuzzle(String key, int value) {
    _earn(value);
    if (value > (puzzleStars[key] ?? 0)) {
      puzzleStars[key] = value;
      _prefs.setString('puzzleStars', jsonEncode(puzzleStars));
      notifyListeners();
    }
  }

  /// The game Raef should play next: the first game with no stars in the
  /// first open place that has one; otherwise the first game under 3 stars.
  ({Stop stop, Pack pack})? get nextGame {
    for (final want in [1, 3]) {
      for (final s in adventure.stops) {
        if (!isUnlocked(s)) continue;
        for (final g in s.games) {
          final p = adventure.packs[g];
          if (p != null && starsFor(g) < want) return (stop: s, pack: p);
        }
      }
    }
    return null;
  }

  int get giftsPending => max(0, giftsEarned - gifts.length);

  /// The 3 gifts offered for the next pick. Same 3 until one is picked; gifts not picked stay for later.
  List<Gift> giftOffer() {
    final level = gifts.length + 1;
    final pool = adventure.gifts.where((g) => !gifts.contains(g.id)).toList();
    final ready = pool.where((g) => g.from <= level).toList();
    final rnd = Random(4242 + level);
    ready.shuffle(rnd);
    // Lead with the rarest gift available so every pick has something exciting.
    ready.sort((a, b) => b.rankIndex.compareTo(a.rankIndex));
    final offer = <Gift>[if (ready.isNotEmpty) ready.first];
    final rest = ready.skip(1).toList()..shuffle(rnd);
    offer.addAll(rest.take(2));
    if (offer.length < 3) {
      final later = pool.where((g) => !offer.contains(g)).toList()..sort((a, b) => a.from.compareTo(b.from));
      offer.addAll(later.take(3 - offer.length));
    }
    return offer;
  }

  void pickGift(String id) {
    if (gifts.contains(id) || giftsPending <= 0) return;
    gifts = [...gifts, id];
    _prefs.setStringList('gifts', gifts);
    notifyListeners();
  }

  /// Returns the stops newly unlocked by this result.
  List<Stop> recordStars(String packId, int value) {
    final before = adventure.stops.where(isUnlocked).map((e) => e.id).toSet();
    _earn(value);
    if (value > starsFor(packId)) {
      stars[packId] = value;
      _prefs.setString('stars', jsonEncode(stars));
      notifyListeners();
    }
    return adventure.stops.where((s) => isUnlocked(s) && !before.contains(s.id)).toList();
  }

  void setLang(String v) {
    lang = v;
    _prefs.setString('lang', v);
    notifyListeners();
  }

  void setMusic(bool v) {
    music = v;
    _prefs.setBool('music', v);
    notifyListeners();
  }

  void setSfx(bool v) {
    sfx = v;
    _prefs.setBool('sfx', v);
    notifyListeners();
  }

  void setVoice(bool v) {
    voice = v;
    _prefs.setBool('voice', v);
    notifyListeners();
  }

  void setUnlockAll(bool v) {
    unlockAll = v;
    _prefs.setBool('unlockAll', v);
    notifyListeners();
  }

  /// Voice speed slider range. Today's speed (0.42) sits in the middle.
  static const minSpeechRate = 0.25, maxSpeechRate = 0.59, defaultSpeechRate = 0.42;

  /// How fast recorded clips play for the slider: 0.8x at the left end, 1x in
  /// the middle (the recorded 75% speed), 1.2x at the right end.
  double get clipRate =>
      (1 + (speechRate - defaultSpeechRate) / (maxSpeechRate - defaultSpeechRate) * 0.2).clamp(0.8, 1.2);

  void setSpeechRate(double v) {
    speechRate = v;
    _prefs.setDouble('speechRate', v);
    notifyListeners();
  }

  void setIntroSeen() {
    introSeen = true;
    _prefs.setBool('introSeen', true);
    notifyListeners();
  }

  void resetProgress() {
    stars = {};
    _prefs.remove('stars');
    bookStars = {};
    _prefs.remove('bookStars');
    puzzleStars = {};
    _prefs.remove('puzzleStars');
    raefAt = 0;
    _prefs.remove('raefAt');
    // gifts stay: count from zero again without taking any away
    starBank = 0;
    _prefs.setInt('giftStarBank', 0);
    giftBase = -starsPerGift * gifts.length;
    _prefs.setInt('giftBase', giftBase);
    notifyListeners();
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);

  static AppState of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  static AppState read(BuildContext context) => context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
