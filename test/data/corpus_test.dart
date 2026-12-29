import 'dart:convert';
import 'dart:io';

import 'package:biblia/data/bible_data_parser.dart';
import 'package:biblia/data/search/bible_search_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('El corpus local conserva cada referencia y coincidencia literal', () async {
    final source = File('assets/bible/rvr1960.json').readAsStringSync();
    final watch = Stopwatch()..start();
    final data = BibleDataParser.parse(source, origin: 'RVR1960');
    final parse = watch.elapsedMilliseconds;
    watch.reset();
    final engine = BibleSearchEngine(data);
    final index = watch.elapsedMilliseconds;
    final books = jsonDecode(source)['books'] as List;
    expect(data.books.length, books.length);
    final texts = <String>[];
    for (final book in books) {
      final b = data.bookContent(book['id'])!;
      expect(b.chapters.length, book['chapters'].length);
      for (final chapter in book['chapters']) {
        final c = b.chapter(chapter['number'])!;
        final verses = chapter['verses'] as List;
        expect(c.verseCount, verses.length);
        for (var i = 0; i < verses.length; i++) {
          if (c.verse(i + 1)?.text != verses[i]) {
            fail('Diferencia en ${c.reference(i + 1)}');
          }
          texts.add(normalizeSearchText(verses[i]));
        }
      }
    }
    expect(engine.verseCount, texts.length);
    final times = <int>[];
    for (final q in [
      'fe',
      'DIOS',
      'Jesús',
      'señor',
      '¿',
      'el',
      'en el principio',
      '%_',
      'a',
      'Él',
      'Jerusalén',
    ]) {
      final term = normalizeSearchText(q);
      watch.reset();
      final result = engine.search(q);
      times.add(watch.elapsedMicroseconds);
      final expectedPattern = RegExp(
        (term == '¿' || term == '%_')
            ? RegExp.escape(term)
            : r'\b' + RegExp.escape(term) + r'\b',
      );
      expect(
        result.totalMatches,
        texts.where(expectedPattern.hasMatch).length,
        reason: q,
      );
    }
    final scoped = await engine.searchAsync(
      'SeÑor',
      bookId: 'PSA',
      cancelled: () => false,
    );
    final expected = data
        .bookContent('PSA')!
        .chapters
        .expand(
          (c) => c.verses
              .where(
                (v) =>
                    RegExp(r'\bsenor\b').hasMatch(normalizeSearchText(v.text)),
              )
              .map((v) => c.reference(v.number)),
        );
    expect(scoped!.totalMatches, expected.length);
    expect(scoped.results.map((r) => r.reference), expected.take(200));
    stdout.writeln(
      'Corpus ${texts.length}, parse ms $parse, index ms $index, search us $times',
    );
  }, skip: !File('assets/bible/rvr1960.json').existsSync());
}
