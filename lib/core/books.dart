// Baca Buku data: read-along picture books (assets/content/books).
// A new book is data only: books/<id>.json + pictures, listed in index.json.

import 'models.dart';

class BookPage {
  final String? image; // asset path under assets/
  final dynamic text; // per-language map {"ms":..,"en":..,"zh":..}
  final dynamic audio; // optional recorded narration per language (asset path under assets/)
  /// Optional hand-made syllable split per language, the page text with "·"
  /// between syllables ("It is mor·ning."). Without it the reader splits by rule.
  final dynamic syllables;

  /// The page text cut into short phrases per language (tools/book_chunks.py),
  /// read with a pause between when idayu has a clip for every phrase.
  final Map<String, dynamic>? chunks;

  BookPage.fromJson(Map<String, dynamic> j)
    : image = j['image'] as String?,
      text = j['text'],
      audio = j['audio'],
      syllables = j['syllables'],
      chunks = j['chunks'] as Map<String, dynamic>?;

  List<String>? chunksFor(String lang) => (chunks?[lang] as List?)?.cast<String>();
}

class Book {
  final String id;
  final int level;
  final dynamic title;
  final String? cover;
  final List<BookPage> pages;

  /// End questions, in the same format as "pick" game items.
  final List<Map<String, dynamic>> questions;

  Book.fromJson(Map<String, dynamic> j)
    : id = j['id'] as String,
      level = (j['level'] as num?)?.toInt() ?? 1,
      title = j['title'],
      cover = j['cover'] as String?,
      pages = ((j['pages'] as List?) ?? const [])
          .map((e) => BookPage.fromJson((e as Map).cast<String, dynamic>()))
          .toList(),
      questions = ((j['questions'] as List?) ?? const []).map((e) => (e as Map).cast<String, dynamic>()).toList();

  /// A book is on the shelf for a language when its title has that language.
  bool hasLang(String lang) => title is Map ? (title as Map).containsKey(lang) : true;

  /// The end questions as a "pick" content pack, spoken in [lang].
  Pack questionPack(String lang) => Pack(
    id: 'book_$id',
    template: 'pick',
    title: title,
    icon: '📖',
    sticker: '📖',
    instruction: '',
    lang: lang,
    rounds: questions.length,
    items: questions,
    raw: const {},
  );
}

class BookLevel {
  final int level;
  final dynamic name;
  BookLevel(this.level, this.name);
}

class Library {
  final List<BookLevel> levels;
  final List<Book> books;
  const Library(this.levels, this.books);
  static const empty = Library([], []);

  List<Book> forLang(String lang) => books.where((b) => b.hasLang(lang)).toList();

  dynamic levelName(int level) {
    for (final l in levels) {
      if (l.level == level) return l.name;
    }
    return '$level';
  }
}
