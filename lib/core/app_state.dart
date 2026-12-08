import 'dart:math';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

/// Settings and progress, saved on the device.
class AppState extends ChangeNotifier {
  AppState(this._prefs, this.adventure) {
    lang = _prefs.getString('lang') ?? 'ms';
    music = _prefs.getBool('music') ?? true;
    sfx = _prefs.getBool('sfx') ?? true;
    voice = _prefs.getBool('voice') ?? true;
    unlockAll = _prefs.getBool('unlockAll') ?? false;
    introSeen = _prefs.getBool('introSeen') ?? false;
    speechRate = _prefs.getDouble('speechRate') ?? 0.42;
    gifts = _prefs.getStringList('gifts') ?? [];
    final s = _prefs.getString('stars');
    if (s != null) {
      stars = (jsonDecode(s) as Map).map((k, v) => MapEntry(k as String, (v as num).toInt()));
    }
  }

  final SharedPreferences _prefs;
  final Adventure adventure;

  late String lang;
  late bool music;
  late bool sfx;
  late bool voice;
  late bool unlockAll;
  late bool introSeen;
  late double speechRate;
  Map<String, int> stars = {};
  List<String> gifts = []; // collected gift ids, in the order picked

  int get totalStars => stars.values.fold(0, (a, b) => a + b);
  int starsFor(String packId) => stars[packId] ?? 0;

  bool isUnlocked(Stop s) => unlockAll || totalStars >= s.unlockStars;

  /// Places won by stars (not by the parent "unlock all" switch), plus the final place when all its games are done.
  int get giftsEarned {
    final stops = adventure.stops;
    var n = stops.where((s) => s.unlockStars > 0 && totalStars >= s.unlockStars).length;
    final last = stops.isEmpty ? null : stops.last;
    if (last != null && totalStars >= last.unlockStars && last.games.every((g) => starsFor(g) > 0)) n++;
    return min(n, adventure.gifts.length);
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
    notifyListeners();
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);

  static AppState of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  static AppState read(BuildContext context) => context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
