import 'dart:typed_data';
import 'dart:math' as math;

import 'package:biblia/core/constants/bible_catalog.dart';
import 'package:biblia/data/models/bible_book.dart';
import 'package:biblia/data/models/bible_dataset.dart';
import 'package:biblia/data/models/bible_reference.dart';
import 'package:biblia/data/models/search_result.dart';

/// Normaliza texto para búsquedas insensibles a mayúsculas y tildes.
///
/// La sustitución es uno a uno para conservar la correspondencia entre
/// posiciones del texto original y del texto normalizado.
String normalizeSearchText(String input) {
  final lower = input.toLowerCase();
  Uint16List? output;
  for (var i = 0; i < lower.length; i++) {
    final code = lower.codeUnitAt(i);
    if (code < 0xe0 || code > 0xfc) continue;
    final replacement = _replacements[code];
    if (replacement == null) continue;
    output ??= Uint16List.fromList(lower.codeUnits);
    output[i] = replacement.codeUnitAt(0);
  }
  return output == null ? lower : String.fromCharCodes(output);
}

const Map<int, String> _replacements = <int, String>{
  0x00E1: 'a', // á
  0x00E0: 'a', // à
  0x00E4: 'a', // ä
  0x00E2: 'a', // â
  0x00E3: 'a', // ã
  0x00E9: 'e', // é
  0x00E8: 'e', // è
  0x00EB: 'e', // ë
  0x00EA: 'e', // ê
  0x00ED: 'i', // í
  0x00EC: 'i', // ì
  0x00EF: 'i', // ï
  0x00EE: 'i', // î
  0x00F3: 'o', // ó
  0x00F2: 'o', // ò
  0x00F6: 'o', // ö
  0x00F4: 'o', // ô
  0x00F5: 'o', // õ
  0x00FA: 'u', // ú
  0x00F9: 'u', // ù
  0x00FC: 'u', // ü
  0x00FB: 'u', // û
  0x00F1: 'n', // ñ
  0x00E7: 'c', // ç
};

class _IndexedVerse {
  const _IndexedVerse({
    required this.bookId,
    required this.chapter,
    required this.verse,
    required this.text,
    required this.normalized,
  });

  final String bookId;
  final int chapter;
  final int verse;
  final String text;
  final String normalized;
}

/// Cada bit indica si un grupo de ocho versículos puede contener un
/// trigrama. Las colisiones se verifican siempre con el texto normalizado.
class BibleSearchEngine {
  static const _buckets = 2048;
  final Uint8List _bits;
  final int _stride;
  final _index = <_IndexedVerse>[];
  final _books = <String, (int, int)>{};
  final _testaments = <Testament, List<(int, int)>>{};

  static int _hash(String s, int i) =>
      ((s.codeUnitAt(i) * 31 + s.codeUnitAt(i + 1)) * 31 +
          s.codeUnitAt(i + 2)) &
      (_buckets - 1);

  BibleSearchEngine(BibleDataset dataset)
    : _stride = (dataset.availableVerseCount + 63) ~/ 64,
      _bits = Uint8List(_buckets * ((dataset.availableVerseCount + 63) ~/ 64)) {
    for (final book in dataset.books) {
      final start = _index.length;
      for (final chapter in book.chapters) {
        for (final verse in chapter.verses) {
          final normalized = normalizeSearchText(verse.text);
          final byte = _index.length >> 6;
          final mask = 1 << ((_index.length >> 3) & 7);
          for (var i = 0; i + 2 < normalized.length; i++) {
            _bits[_hash(normalized, i) * _stride + byte] |= mask;
          }
          _index.add(
            _IndexedVerse(
              bookId: book.bookId,
              chapter: chapter.number,
              verse: verse.number,
              text: verse.text,
              normalized: normalized,
            ),
          );
        }
      }
      final range = (start, _index.length);
      _books[book.bookId] = range;
      final testament = BibleCatalog.byId(book.bookId)?.testament;
      if (testament != null) (_testaments[testament] ??= []).add(range);
    }
  }

  int get verseCount => _index.length;

  SearchResponse search(
    String query, {
    Testament? testament,
    String? bookId,
    int limit = 200,
  }) => _scan(query, testament, bookId, limit).last!;

  Future<SearchResponse?> searchAsync(
    String query, {
    Testament? testament,
    String? bookId,
    required bool Function() cancelled,
  }) async {
    final slice = Stopwatch()..start();
    for (final result in _scan(query, testament, bookId, 200)) {
      if (result != null) return result;
      if (slice.elapsedMicroseconds >= 3000) {
        await Future<void>.delayed(Duration.zero);
        if (cancelled()) return null;
        slice.reset();
      }
    }
    throw StateError('Búsqueda incompleta');
  }

  Iterable<SearchResponse?> _scan(
    String query,
    Testament? testament,
    String? bookId,
    int limit,
  ) sync* {
    final normalizedQuery = normalizeSearchText(query.trim());
    if (normalizedQuery.isEmpty) {
      yield const SearchResponse.empty();
      return;
    }
    final checkLeft = _isWord(normalizedQuery, 0);
    final checkRight = _isWord(normalizedQuery, normalizedQuery.length - 1);
    final ranges = bookId != null
        ? [_books[bookId] ?? (0, 0)]
        : testament != null
        ? _testaments[testament] ?? <(int, int)>[]
        : [(0, verseCount)];
    final offsets = [
      for (var i = 0; i + 2 < normalizedQuery.length && i < 16; i++)
        _hash(normalizedQuery, i) * _stride,
    ];
    final List<SearchResult> results = <SearchResult>[];
    int total = 0;

    for (final (start, end) in ranges) {
      for (var base = start & ~63; base < end; base += 64) {
        if (base % 256 == 0) yield null;
        var mask = 255;
        for (final offset in offsets) {
          mask &= _bits[offset + (base >> 6)];
          if (mask == 0) break;
        }
        for (var group = base; mask != 0; group += 8, mask >>= 1) {
          if (mask & 1 == 0) continue;
          for (
            var i = math.max(start, group);
            i < math.min(end, group + 8);
            i++
          ) {
            final entry = _index[i];
            final matchIndex = _wholeMatch(
              entry.normalized,
              normalizedQuery,
              checkLeft,
              checkRight,
            );
            if (matchIndex < 0) continue;

            total++;
            if (results.length >= limit) continue;

            final _Snippet snippet = _buildSnippet(
              text: entry.text,
              matchStart: matchIndex,
              matchLength: normalizedQuery.length,
            );

            results.add(
              SearchResult(
                reference: BibleReference(
                  bookId: entry.bookId,
                  chapter: entry.chapter,
                  verse: entry.verse,
                ),
                text: entry.text,
                snippet: snippet.text,
                matchStart: snippet.matchStart,
                matchLength: normalizedQuery.length,
              ),
            );
          }
        }
      }
    }
    yield SearchResponse(
      results: List<SearchResult>.unmodifiable(results),
      totalMatches: total,
      truncated: total > results.length,
    );
  }
}

final _spaces = RegExp(r'\s+');

class _Snippet {
  const _Snippet({required this.text, required this.matchStart});

  final String text;
  final int matchStart;
}

_Snippet _buildSnippet({
  required String text,
  required int matchStart,
  required int matchLength,
}) {
  const int context = 70;
  final int start = math.max(0, matchStart - context);
  final int end = math.min(text.length, matchStart + matchLength + context);

  String snippet = text.substring(start, end).replaceAll(_spaces, ' ');
  final String prefix = text
      .substring(start, matchStart)
      .replaceAll(_spaces, ' ');

  // Al recortar los espacios iniciales, el resaltado se desplaza.
  final int leadingSpaces = snippet.length - snippet.trimLeft().length;
  int localMatch = prefix.length - leadingSpaces;
  snippet = snippet.trim();

  if (start > 0) {
    snippet = '…$snippet';
    localMatch += 1;
  }
  if (end < text.length) {
    snippet = '$snippet…';
  }

  return _Snippet(
    text: snippet,
    matchStart: localMatch.clamp(0, snippet.length),
  );
}

final _unicodeWord = RegExp(r'[\p{L}\p{M}\p{N}]', unicode: true);

// El texto ya está normalizado. La vía rápida evita crear un Match por versículo.
bool _isWord(String text, int index) {
  if (index < 0 || index >= text.length) return false;
  final code = text.codeUnitAt(index);
  if (code < 128) {
    return (code >= 97 && code <= 122) ||
        (code >= 48 && code <= 57) ||
        code == 95;
  }
  if (code >= 0xdc00 && code <= 0xdfff && index > 0) index--;
  return _unicodeWord.matchAsPrefix(text, index) != null;
}

int _wholeMatch(String text, String query, bool left, bool right) {
  var at = text.indexOf(query);
  while (at >= 0) {
    if ((!left || !_isWord(text, at - 1)) &&
        (!right || !_isWord(text, at + query.length))) {
      return at;
    }
    at = text.indexOf(query, at + 1);
  }
  return -1;
}
