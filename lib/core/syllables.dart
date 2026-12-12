// Splits words into syllables so the book reader can colour them in turn
// (orange, blue, orange...), which helps children see how a word is spelt.
//
// Malay is regular, so it is split by rule. English is not, so a book page may
// store its own split with "·" marks (see [splitMarked]); the rule-based
// English split below is only a fallback for pages that have none.

const _vowels = 'aeiou';
const _bmDigraphs = ['ng', 'ny', 'sy', 'kh', 'gh'];
const _enDigraphs = ['th', 'sh', 'ch', 'ph', 'wh', 'ck', 'gh', 'qu'];
const _onsetPairs = {
  'tr',
  'pr',
  'kr',
  'br',
  'gr',
  'dr',
  'bl',
  'pl',
  'kl',
  'fl',
  'gl',
  'sl',
  'cr',
  'cl',
  'fr',
  'st',
  'sp',
  'sk',
};

bool _isLetter(String c) => RegExp(r'\p{L}', unicode: true).hasMatch(c);

/// Splits [text] into pieces: whitespace stays its own piece, and every word
/// is cut into syllables. Joining the pieces gives back [text] exactly.
List<String> syllabify(String text, String lang) {
  final out = <String>[];
  for (final m in RegExp(r'\s+|\S+').allMatches(text)) {
    final w = m.group(0)!;
    if (w.trim().isEmpty) {
      out.add(w);
    } else {
      out.addAll(splitWord(w, lang));
    }
  }
  return out;
}

/// Uses a hand-made split such as "It is mor·ning." when it matches [text];
/// otherwise splits by rule.
List<String> splitMarked(String text, String? marked, String lang) {
  if (marked == null || marked.replaceAll('·', '') != text) return syllabify(text, lang);
  final out = <String>[];
  for (final m in RegExp(r'\s+|\S+').allMatches(marked)) {
    final w = m.group(0)!;
    if (w.trim().isEmpty) {
      out.add(w);
    } else {
      out.addAll(w.split('·').where((s) => s.isNotEmpty));
    }
  }
  return out;
}

/// One word (it may carry punctuation, like `"Jom` or `rama-rama.`).
List<String> splitWord(String word, String lang) {
  if (lang != 'ms' && lang != 'en') return [word];
  // Hyphenated words are split part by part; the hyphen stays on the left part.
  if (word.contains('-')) {
    final parts = word.split('-');
    final out = <String>[];
    for (var i = 0; i < parts.length; i++) {
      final p = splitWord(parts[i], lang);
      if (i < parts.length - 1) {
        if (p.isEmpty) {
          out.add('-');
        } else {
          p[p.length - 1] = '${p.last}-';
        }
      }
      out.addAll(p);
    }
    return out.where((s) => s.isNotEmpty).toList();
  }
  // Keep leading/trailing punctuation with the first/last syllable.
  var a = 0, b = word.length;
  while (a < b && !_isLetter(word[a])) {
    a++;
  }
  while (b > a && !_isLetter(word[b - 1])) {
    b--;
  }
  if (a >= b) return [word];
  final core = word.substring(a, b);
  final cuts = lang == 'ms' ? _cutsMs(core.toLowerCase()) : _cutsEn(core.toLowerCase());
  final out = <String>[];
  var prev = 0;
  for (final c in [...cuts, core.length]) {
    out.add(core.substring(prev, c));
    prev = c;
  }
  out[0] = word.substring(0, a) + out[0];
  out[out.length - 1] = out.last + word.substring(b);
  return out;
}

/// A letter group: one consonant sound or one vowel sound.
class _Unit {
  final int start;
  final int end;
  final bool vowel;
  _Unit(this.start, this.end, this.vowel);
}

List<_Unit> _units(String w, List<String> digraphs, {bool yVowel = false}) {
  final u = <_Unit>[];
  var i = 0;
  bool isV(int k) {
    final c = w[k];
    if (_vowels.contains(c)) return true;
    // English "y" is a vowel unless it starts the word or follows a vowel (yes, play).
    return yVowel && c == 'y' && k > 0 && !_vowels.contains(w[k - 1]);
  }

  while (i < w.length) {
    if (!_isLetter(w[i])) {
      // An apostrophe and the like: glue it to the unit before.
      if (u.isNotEmpty) {
        final l = u.removeLast();
        u.add(_Unit(l.start, i + 1, l.vowel));
      } else {
        u.add(_Unit(i, i + 1, false));
      }
      i++;
      continue;
    }
    if (isV(i)) {
      var j = i + 1;
      // The same vowel said longer ("Wiii", "Wheee") is still one sound.
      while (j < w.length && w[j] == w[i]) {
        j++;
      }
      u.add(_Unit(i, j, true));
      i = j;
      continue;
    }
    final two = i + 1 < w.length ? w.substring(i, i + 2) : '';
    if (digraphs.contains(two)) {
      u.add(_Unit(i, i + 2, false));
      i += 2;
    } else {
      u.add(_Unit(i, i + 1, false));
      i++;
    }
  }
  return u;
}

/// Cut positions for a lowercase Malay word.
List<int> _cutsMs(String w) {
  final u = _units(w, _bmDigraphs);
  // ai / au / oi are one sound at the end of a word or before another vowel
  // (pakai, pulau, bu-ai-an), but split before a consonant (ma-in, ba-ik).
  for (var k = u.length - 1; k > 0; k--) {
    if (!u[k].vowel || !u[k - 1].vowel) continue;
    final pair = w[u[k - 1].start] + w[u[k].start];
    final next = k + 1 < u.length ? u[k + 1] : null;
    if ((pair == 'ai' || pair == 'au' || pair == 'oi') && (next == null || next.vowel)) {
      final l = u.removeAt(k);
      final p = u.removeAt(k - 1);
      u.insert(k - 1, _Unit(p.start, l.end, true));
    }
  }
  return _cutBetweenVowels(w, u);
}

/// Cut positions for a lowercase English word. A rough guide only.
List<int> _cutsEn(String w) {
  final u = _units(w, _enDigraphs, yVowel: true);
  // English vowel teams (rain, boat, sleep, out) are one sound.
  for (var k = u.length - 1; k > 0; k--) {
    if (u[k].vowel && u[k - 1].vowel) {
      final l = u.removeAt(k);
      final p = u.removeAt(k - 1);
      u.insert(k - 1, _Unit(p.start, l.end, true));
    }
  }
  // A silent final "e" (make, ride) or "-es"/"-ed" after most letters is no new syllable.
  final vowels = u.where((x) => x.vowel).length;
  if (vowels >= 2 && u.last.vowel && w.endsWith('e') && u.last.end - u.last.start == 1) {
    final before = w.length >= 2 ? w[w.length - 2] : '';
    if (before != 'l') {
      final l = u.removeLast();
      final p = u.removeLast();
      u.add(_Unit(p.start, l.end, false));
    }
  } else if (vowels >= 2 && (w.endsWith('es') || w.endsWith('ed')) && w.length > 3) {
    final c = w[w.length - 3];
    final keep = w.endsWith('ed') ? (c == 't' || c == 'd') : 'sxzhc'.contains(c);
    if (!keep) {
      // Fold "e" + final consonant into the consonant before.
      final last = u.removeLast();
      final e = u.removeLast();
      final p = u.removeLast();
      u.add(_Unit(p.start, last.end, false));
      assert(e.vowel);
    }
  }
  return _cutBetweenVowels(w, u);
}

/// Between two vowel sounds: no consonant → cut between them; one → it starts
/// the next syllable; two → one each side; more → the last one (or a common
/// pair like "tr") starts the next syllable.
List<int> _cutBetweenVowels(String w, List<_Unit> u) {
  final cuts = <int>[];
  final vIdx = [
    for (var k = 0; k < u.length; k++)
      if (u[k].vowel) k,
  ];
  for (var n = 0; n + 1 < vIdx.length; n++) {
    final a = vIdx[n], b = vIdx[n + 1];
    final k = b - a - 1; // consonant units in between
    int cutUnit;
    if (k == 0) {
      cutUnit = b;
    } else if (k == 1) {
      cutUnit = a + 1;
    } else if (k == 2) {
      cutUnit = a + 2;
    } else {
      final pair = w.substring(u[b - 2].start, u[b - 1].end);
      cutUnit = _onsetPairs.contains(pair) ? b - 2 : b - 1;
    }
    cuts.add(u[cutUnit].start);
  }
  return cuts;
}
