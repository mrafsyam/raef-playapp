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

  int get totalStars => stars.values.fold(0, (a, b) => a + b);
  int starsFor(String packId) => stars[packId] ?? 0;

  bool isUnlocked(Stop s) => unlockAll || totalStars >= s.unlockStars;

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
