import 'package:biblia/data/models/bible_reference.dart';

/// Una cita por capítulo, manteniendo las referencias originales en respaldos.
class PassageGroup {
  PassageGroup._(this.references);
  final List<BibleReference> references;
  BibleReference get first => references.first;
  String get label => first.isVerse
      ? '${first.chapterLabel}:${formatNumbers(references.map((r) => r.verse!))}'
      : first.label;

  static List<PassageGroup> group(Iterable<BibleReference> source) {
    final groups = <(String, int, bool), Set<BibleReference>>{};
    for (final ref in source) {
      (groups[(ref.bookId, ref.chapter, ref.isVerse)] ??= {}).add(ref);
    }
    return [
      for (final refs in groups.values)
        PassageGroup._(
          refs.toList()..sort((a, b) => (a.verse ?? 0).compareTo(b.verse ?? 0)),
        ),
    ];
  }
}

String formatNumbers(Iterable<int> numbers) {
  final sorted = numbers.toSet().toList()..sort();
  final parts = <String>[];
  for (var i = 0; i < sorted.length; i++) {
    final start = sorted[i];
    while (i + 1 < sorted.length && sorted[i + 1] == sorted[i] + 1) {
      i++;
    }
    final end = sorted[i];
    parts.add(
      end == start
          ? '$start'
          : end == start + 1
          ? '$start,$end'
          : '$start-$end',
    );
  }
  return parts.join(',');
}

String sharePassage(String text, Iterable<BibleReference> references) =>
    '$text\n\n— ${PassageGroup.group(references).single.label}';
