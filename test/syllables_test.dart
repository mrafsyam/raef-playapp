import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:raef_playapp/core/syllables.dart';

String split(String w, String lang) => splitWord(w, lang).join('·');

void main() {
  test('Malay words split by rule', () {
    const cases = {
      'basikal': 'ba·si·kal',
      'bangun': 'ba·ngun',
      'gelongsor': 'ge·long·sor',
      'dinosaurnya': 'di·no·sa·ur·nya',
      'berbunyi': 'ber·bu·nyi',
      'pakai': 'pa·kai',
      'pulau': 'pu·lau',
      'main': 'ma·in',
      'buaian': 'bu·ai·an',
      'baik': 'ba·ik',
      'cikgu': 'cik·gu',
      'Raef': 'Ra·ef',
      'Besarnya!': 'Be·sar·nya!',
      '"Jom': '"Jom',
      'rama-rama.': 'ra·ma-·ra·ma.',
      'Wiii!': 'Wiii!',
      'siap!': 'si·ap!',
    };
    cases.forEach((w, want) => expect(split(w, 'ms'), want, reason: w));
  });

  test('English words get a rough split', () {
    const cases = {
      'morning': 'mor·ning',
      'butterfly': 'but·ter·fly',
      'holiday': 'ho·li·day',
      'rain': 'rain',
      'make': 'make',
      'Wheee!': 'Wheee!',
      "Let's": "Let's",
    };
    cases.forEach((w, want) => expect(split(w, 'en'), want, reason: w));
  });

  test('splitting never changes the text', () {
    const t = 'Raef masuk ke kelas. "Selamat pagi, cikgu!"';
    expect(syllabify(t, 'ms').join(), t);
  });

  test('every hand-made split in the books matches its page text', () {
    final index = jsonDecode(File('assets/content/books/index.json').readAsStringSync()) as Map;
    for (final id in index['books'] as List) {
      final book = jsonDecode(File('assets/content/books/$id.json').readAsStringSync()) as Map;
      for (final p in book['pages'] as List) {
        final syl = p['syllables'] as Map?;
        if (syl == null) continue;
        syl.forEach((lang, marked) {
          expect((marked as String).replaceAll('·', ''), (p['text'] as Map)[lang], reason: '$id: $marked');
        });
      }
    }
  });
}
