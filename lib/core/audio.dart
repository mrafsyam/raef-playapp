import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'app_state.dart';
import 'models.dart';

enum Sfx {
  correct,
  correct2,
  correct3,
  correct4,
  correct5,
  correct6,
  wrong,
  tap,
  pop,
  win,
  star,
  unlock,
  clack,
  whoosh,
}

/// The different "right answer" jingles; one is picked at random each time.
const correctSounds = [Sfx.correct, Sfx.correct2, Sfx.correct3, Sfx.correct4, Sfx.correct5, Sfx.correct6];

/// Background music tracks (made by tools/music.py). The app opens with the
/// first one, the original music box, then picks the others at random.
const musicTracks = ['music.ogg', 'music2.ogg', 'music3.ogg', 'music4.ogg', 'music5.ogg', 'music6.ogg'];

/// The track to play after [last]: the first track at start, then a random
/// other one, never the same one twice in a row.
String nextTrack(String? last, [Random? rnd]) {
  if (last == null) return musicTracks.first;
  final options = musicTracks.where((t) => t != last).toList();
  return options[(rnd ?? Random()).nextInt(options.length)];
}

/// Sound effects, background music and the spoken voice (text-to-speech).
class Sound {
  Sound._();
  static final Sound I = Sound._();

  AppState? _state;
  AudioPlayer? _musicPlayer;
  AudioPlayer get _music => _musicPlayer ??= AudioPlayer(playerId: 'music');
  final Map<Sfx, AudioPlayer> _sfx = {};
  FlutterTts? _ttsInst;
  FlutterTts get _tts => _ttsInst ??= FlutterTts();
  final Map<String, String?> _voiceLang = {};
  int _speakToken = 0;
  bool _musicStarted = false;
  String? _track;
  bool _paused = false;

  /// Screens that want quiet (the book reader) hold the music off while open.
  int _musicHolds = 0;

  /// Raf: no music while a book is read, so the reading voice is clear.
  void holdMusic() {
    _musicHolds++;
    _musicPlayer?.pause();
  }

  void releaseMusic() {
    if (_musicHolds > 0) _musicHolds--;
    if (_musicHolds == 0) startMusic();
  }

  bool get musicHeld => _musicHolds > 0;

  /// Volume of the reading voice, 0..1. Only below 1 where the phone's own
  /// volume can't be set (see PhoneVolume).
  double voiceVolume = 1.0;

  static const _ttsCandidates = {
    'ms': ['ms-MY', 'ms', 'id-ID', 'id'],
    'en': ['en-US', 'en-GB', 'en-AU', 'en'],
    'zh': ['zh-CN', 'cmn-CN', 'zh-TW', 'zh'],
  };

  /// Recorded voice clips (idayu, Malay + English): "lang|text" -> file under
  /// assets/voice/. Lines without a clip use the phone's text-to-speech.
  Map<String, String> _clips = const {};

  Future<void> _loadClips() async {
    try {
      final j = jsonDecode(await rootBundle.loadString('assets/voice/manifest.json')) as Map<String, dynamic>;
      _clips = j.map((k, v) => MapEntry(k, v as String));
    } catch (_) {}
  }

  String? clipFor(Speech p) => _clips['${p.lang}|${_clean(p.text)}'];

  /// Book phrases (assets/voice/chunks.json, "lang|phrase" -> file): a page is
  /// read phrase by phrase, slower, with a short pause between (Raf's own
  /// reading for Raef). Kept apart from [_clips] because the same word can
  /// also be a whole line read at the normal speed.
  Map<String, String> _chunkClips = const {};

  /// Pause between two phrases of a page. The clips carry ~0.05 s of silence
  /// at the end, so the gap heard is about 0.3 s, like Raf's.
  static const chunkGap = Duration(milliseconds: 250);

  Future<void> _loadChunkClips() async {
    try {
      final j = jsonDecode(await rootBundle.loadString('assets/voice/chunks.json')) as Map<String, dynamic>;
      _chunkClips = j.map((k, v) => MapEntry(k, v as String));
    } catch (_) {}
  }

  Future<void> init(AppState state) async {
    _state = state;
    await _loadClips();
    await _loadChunkClips();
    state.addListener(_onSettings);
    try {
      await AudioPlayer.global.setAudioContext(
        AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build(),
      );
    } catch (_) {}
    for (final s in Sfx.values) {
      final p = AudioPlayer(playerId: 'sfx_${s.name}');
      try {
        await p.setReleaseMode(ReleaseMode.stop);
        await p.setSource(AssetSource('sounds/${s.name}.wav'));
      } catch (e) {
        debugPrint('sfx load failed $s: $e');
      }
      _sfx[s] = p;
    }
    try {
      await _music.setReleaseMode(ReleaseMode.stop);
      await _music.setVolume(0.22);
      // When a track ends, the next one starts, so the music never gets boring.
      _music.onPlayerComplete.listen((_) {
        _musicStarted = false;
        startMusic();
      });
    } catch (_) {}
    try {
      await _tts.awaitSpeakCompletion(true);
      await _tts.setPitch(1.1);
      await _tts.setVolume(1.0);
    } catch (_) {}
  }

  void _onSettings() {
    final s = _state!;
    if (s.music && !_paused && _musicHolds == 0) {
      startMusic();
    } else {
      _musicPlayer?.pause();
    }
  }

  Future<void> startMusic() async {
    if (_state?.music != true || _paused || _musicHolds > 0) return;
    try {
      if (!_musicStarted) {
        _musicStarted = true;
        _track = nextTrack(_track);
        await _music.play(AssetSource('sounds/$_track'), volume: 0.22);
      } else {
        await _music.resume();
      }
    } catch (e) {
      _musicStarted = false;
      debugPrint('music failed: $e');
    }
  }

  void appPaused() {
    _paused = true;
    _musicPlayer?.pause();
    stopSpeaking();
  }

  void appResumed() {
    _paused = false;
    startMusic();
  }

  Sfx? _lastCorrect;

  /// A random right-answer jingle, never the same one twice in a row.
  Future<void> playCorrect() {
    final options = correctSounds.where((s) => s != _lastCorrect).toList();
    final s = options[Random().nextInt(options.length)];
    _lastCorrect = s;
    return play(s);
  }

  Future<void> play(Sfx s) async {
    if (_state?.sfx != true) return;
    final p = _sfx[s];
    if (p == null) return;
    try {
      await p.stop();
      await p.resume();
    } catch (e) {
      try {
        await p.play(AssetSource('sounds/${s.name}.wav'));
      } catch (_) {}
    }
  }

  Future<String?> _pickVoiceLang(String lang) async {
    if (_voiceLang.containsKey(lang)) return _voiceLang[lang];
    String? found;
    for (final c in _ttsCandidates[lang] ?? [lang]) {
      try {
        final ok = await _tts.isLanguageAvailable(c);
        if (ok == true || ok == 1) {
          found = c;
          break;
        }
      } catch (_) {}
    }
    found ??= (_ttsCandidates[lang] ?? [lang]).first;
    _voiceLang[lang] = found;
    return found;
  }

  Future<void> stopSpeaking() async {
    _speakToken++;
    try {
      await _narrator?.stop();
    } catch (_) {}
    if (_ttsInst == null) return;
    try {
      await _tts.stop();
    } catch (_) {}
  }

  /// Speak a sequence of phrases. A new call interrupts the previous one.
  Future<void> say(List<Speech?> parts) async {
    final token = ++_speakToken;
    if (_state?.voice != true) return;
    try {
      await _narrator?.stop();
      await _tts.stop();
    } catch (_) {}
    for (final p in parts) {
      if (p == null || p.text.trim().isEmpty) continue;
      if (token != _speakToken) return;
      final clip = clipFor(p);
      if (clip != null) {
        try {
          final pl = _narrator ??= AudioPlayer(playerId: 'narrator');
          await pl.stop();
          if (token != _speakToken) return;
          await pl.play(AssetSource('voice/$clip'));
          await _setClipRate(pl);
          await pl.onPlayerComplete.first.timeout(const Duration(seconds: 40));
          continue;
        } catch (e) {
          debugPrint('clip failed, using phone voice: $e');
        }
        if (token != _speakToken) return;
      }
      try {
        final l = await _pickVoiceLang(p.lang);
        if (l != null) await _tts.setLanguage(l);
        await _tts.setSpeechRate(_state?.speechRate ?? 0.42);
        await _tts.setVolume(voiceVolume);
        if (token != _speakToken) return;
        await _tts.speak(sayName(_clean(p.text), p.lang));
      } catch (e) {
        debugPrint('tts failed: $e');
      }
    }
  }

  /// Read one page aloud. [onWord] gets the character range of the word being
  /// spoken (when the phone's voice reports it) so the page can light it up.
  /// A recorded file ([audioAsset], under assets/) is played instead when given.
  /// Completes when reading ends or is interrupted.
  Future<void> readAloud(
    String text,
    String lang, {
    String? audioAsset,
    List<String>? chunks,
    void Function(int start, int end)? onWord,
  }) async {
    final token = ++_speakToken;
    if (_state?.voice != true) return;
    try {
      await _tts.stop();
    } catch (_) {}
    if (audioAsset != null) {
      final p = _narrator ??= AudioPlayer(playerId: 'narrator');
      try {
        await p.stop();
        await p.play(AssetSource(audioAsset.replaceFirst('assets/', '')));
        await _setClipRate(p);
        await p.onPlayerComplete.first.timeout(const Duration(seconds: 80));
      } catch (e) {
        debugPrint('narration failed: $e');
      }
      return;
    }
    if (chunks != null && chunks.isNotEmpty) {
      final files = [for (final c in chunks) _chunkClips['$lang|$c']];
      if (files.every((f) => f != null)) {
        try {
          if (await _readChunks(text, chunks, files.cast<String>(), token, onWord)) return;
        } catch (e) {
          debugPrint('phrase clips failed, using the whole line: $e');
        }
        if (token != _speakToken) return;
      }
    }
    final clip = clipFor(Speech(text, lang));
    if (clip != null) {
      try {
        if (await _readClip(clip, text, token, onWord)) return;
      } catch (e) {
        debugPrint('clip failed, using phone voice: $e');
      }
      if (token != _speakToken) return;
    }
    try {
      final l = await _pickVoiceLang(lang);
      if (l != null) await _tts.setLanguage(l);
      await _tts.setSpeechRate(_state?.speechRate ?? 0.42);
      await _tts.setVolume(voiceVolume);
      if (token != _speakToken) return;
      _tts.setProgressHandler((t, start, end, word) {
        if (token == _speakToken) onWord?.call(start, end);
      });
      // Keep the text the same length so the word positions line up.
      await _tts.speak(text.replaceAll(RegExp(r'[_=]'), ' '));
    } catch (e) {
      debugPrint('tts failed: $e');
    } finally {
      try {
        _tts.setProgressHandler((a, b, c, d) {});
      } catch (_) {}
    }
  }

  AudioPlayer? _narrator;

  /// The parent's voice speed slider also speeds up or slows down recordings
  /// (0.8x to 1.2x, pitch kept).
  double get _clipRate => _state?.clipRate ?? 1.0;

  Future<void> _setClipRate(AudioPlayer p) async {
    try {
      await p.setVolume(voiceVolume);
    } catch (_) {}
    try {
      await p.setPlaybackRate(_clipRate);
    } catch (e) {
      debugPrint('playback rate failed: $e');
    }
  }

  /// Plays a recorded page and lights up each word in turn. The recording has
  /// no word times, so each word gets a share of the clip by its length (plus a
  /// little for the pause after a comma or full stop). Returns false if the
  /// clip could not play, so the caller falls back to the phone voice.
  Future<bool> _readClip(String clip, String text, int token, void Function(int, int)? onWord) async {
    final pl = _narrator ??= AudioPlayer(playerId: 'narrator');
    await pl.stop();
    if (token != _speakToken) return true;
    await pl.setSource(AssetSource('voice/$clip'));
    final rate = _clipRate;
    final media = await pl.getDuration();
    // How long the clip takes at the chosen speed.
    final total = media == null ? null : Duration(milliseconds: (media.inMilliseconds / rate).round());
    final words = RegExp(r"[\p{L}\p{N}'’-]+", unicode: true).allMatches(text).toList();
    final weights = [
      for (final w in words)
        w.group(0)!.length + 2.0 + (RegExp(r'^\s*[,.!?;:]').hasMatch(text.substring(w.end)) ? 3 : 0),
    ];
    final sum = weights.fold<double>(0, (a, b) => a + b);
    final timers = <Timer>[];
    if (onWord != null && total != null && sum > 0) {
      // Leave out the short lead-in and the pad at the end of each clip.
      final ms = (total.inMilliseconds - 220 / rate).clamp(300.0, 1e9);
      var at = 60.0 / rate;
      for (var i = 0; i < words.length; i++) {
        final w = words[i];
        timers.add(
          Timer(Duration(milliseconds: at.round()), () {
            if (token == _speakToken) onWord(w.start, w.end);
          }),
        );
        at += ms * weights[i] / sum;
      }
    }
    try {
      await pl.resume();
      await _setClipRate(pl);
      await pl.onPlayerComplete.first.timeout(Duration(milliseconds: (total?.inMilliseconds ?? 30000) + 5000));
    } finally {
      for (final t in timers) {
        t.cancel();
      }
    }
    return true;
  }

  /// Plays a page phrase by phrase with [chunkGap] between, lighting up each
  /// phrase while it is spoken. Returns false if nothing could play.
  Future<bool> _readChunks(
    String text,
    List<String> chunks,
    List<String> files,
    int token,
    void Function(int, int)? onWord,
  ) async {
    final pl = _narrator ??= AudioPlayer(playerId: 'narrator');
    await pl.stop();
    // The speed slider also stretches or shortens the pause between phrases.
    final rate = _clipRate;
    final gap = Duration(milliseconds: (chunkGap.inMilliseconds / rate).round());
    var from = 0;
    for (var i = 0; i < chunks.length; i++) {
      if (token != _speakToken) return true;
      final started = DateTime.now();
      await pl.setSource(AssetSource('voice/${files[i]}'));
      if (i > 0) {
        // Loading the next clip is part of the pause.
        final left = gap - DateTime.now().difference(started);
        if (left > Duration.zero) await Future.delayed(left);
      }
      if (token != _speakToken) return true;
      final at = text.indexOf(chunks[i], from);
      if (at >= 0) {
        from = at + chunks[i].length;
        // Light up the words, not the quotes or the full stop around them.
        final m = RegExp(r"[\p{L}\p{N}].*[\p{L}\p{N}]|[\p{L}\p{N}]", unicode: true).firstMatch(chunks[i]);
        onWord?.call(at + (m?.start ?? 0), at + (m?.end ?? chunks[i].length));
      }
      final dur = await pl.getDuration();
      await pl.resume();
      await _setClipRate(pl);
      await pl.onPlayerComplete.first.timeout(
        Duration(milliseconds: ((dur?.inMilliseconds ?? 10000) / rate).round() + 3000),
      );
    }
    return true;
  }

  /// Raf: "Raef" is said "ra-eef", not "ra-f". Respell it for the phone voice.
  static String sayName(String t, String lang) => t.replaceAll(RegExp(r'\bRaef\b'), lang == 'ms' ? 'Ra-iif' : 'Ra-eef');

  String _clean(String t) => t.replaceAll(RegExp(r'[_?]+'), ' ').replaceAll('=', ' ').trim();

  final _rnd = Random();
  T pickRandom<T>(List<T> l) => l[_rnd.nextInt(l.length)];
}
