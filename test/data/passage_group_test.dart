import 'package:biblia/data/models/bible_reference.dart';
import 'package:biblia/data/models/passage_group.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const chapter = BibleReference(bookId: '1JN', chapter: 5);
  test('Agrupa por capítulo, ordena y distingue pares de rangos', () {
    final pair = PassageGroup.group([
      chapter.withVerse(8),
      chapter.withVerse(7),
    ]);
    expect(pair.single.label, '1 Juan 5:7,8');
    final ranges = PassageGroup.group([
      for (final n in [8, 7, 7, 9, 11, 14, 15]) chapter.withVerse(n),
      chapter,
      const BibleReference(bookId: '1JN', chapter: 4, verse: 9),
    ]);
    expect(ranges.map((r) => r.label), [
      '1 Juan 5:7-9,11,14,15',
      '1 Juan 5',
      '1 Juan 4:9',
    ]);
  });
  test('Compartir separa el texto y su referencia sin añadir la versión', () {
    const ref = BibleReference(bookId: '1TH', chapter: 5, verse: 21);
    expect(
      sharePassage('Examinadlo todo, retened lo bueno.', [ref]),
      'Examinadlo todo, retened lo bueno.\n\n— 1 Tesalonicenses 5:21',
    );
  });
}
