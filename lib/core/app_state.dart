import 'dart:math';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'books.dart';
import 'models.dart';

/// Settings and progress, saved on the device.
class AppState extends ChangeNotifier {
  AppState(this._prefs, this.adventure, [this.library = Library.empty]) {
    lang = _prefs.getString('lang') ?? 'ms';
    music = _prefs.getBool('music') ?? true;
    sfx = _prefs.getBool('sfx') ?? true;
    voice = _prefs.getBool('voice') ?? true;
    unlockAll = _prefs.getBool('unlockAll') ?? false;
    introSeen = _prefs.getBool('introSeen') ?? false;
    speechRate = _prefs.getDouble('speechRate') ?? 0.42;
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
  }

  final SharedPreferences _prefs;
  final Adventure adventure;
  final Library library;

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

  /// Places won by stars (not by the parent "unlock all" switch), plus the final place when all its games are done.
  int get giftsEarned {
    final stops = adventure.stops;
    var n = stops.where((s) => s.unlockStars > 0 && totalStars >= s.unlockStars).length;
    final last = stops.isEmpty ? null : stops.last;
    if (last != null && totalStars >= last.unlockStars && last.games.every((g) => starsFor(g) > 0)) n++;
    n += booksDone ~/ booksPerGift;
    return min(n, adventure.gifts.length);
  }

  /// Every [booksPerGift] finished books earn one gift pick too.
  static const booksPerGift = 3;
  int get booksDone => bookStars.length;
  bool bookDone(String id) => bookStars.containsKey(id);

  /// A level is open when every book of the levels below it (in this language) is done.
  bool levelOpen(int level, String lang) =>
      unlockAll || library.forLang(lang).where((b) => b.level < level).every((b) => bookDone(b.id));

  /// Records a finished book. Returns the levels that opened because of it.
  List<int> recordBook(String id, int value) {
    final levels = {for (final b in library.forLang(lang)) b.level}.toList()..sort();
    final before = levels.where((l) => levelOpen(l, lang)).toSet();
    if (value > (bookStars[id] ?? 0)) {
      bookStars[id] = value;
      _prefs.setString('bookStars', jsonEncode(bookStars));
      notifyListeners();
    }
    return levels.where((l) => levelOpen(l, lang) && !before.contains(l)).toList();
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
    raefAt = 0;
    _prefs.remove('raefAt');
    notifyListeners();
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);

  static AppState of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  static AppState read(BuildContext context) => context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
