import 'package:biblia/data/models/bible_reference.dart';
import 'package:biblia/data/models/study_data.dart';
import 'package:biblia/data/study_repository.dart';
import 'package:flutter/foundation.dart';

class StudyController extends ChangeNotifier {
  StudyController(this._repository) : _data = _repository.load();

  final StudyRepository _repository;
  StudyData _data;
  Future<void> _pending = Future.value();

  StudyData get data => _data;

  VerseAnnotation annotationFor(BibleReference reference) =>
      _data.annotations[reference] ?? const VerseAnnotation();

  Future<void> setNote(BibleReference reference, String text) =>
      _update((data) {
        final note = text.trim();
        if (note.length > VerseAnnotation.maxNoteLength) {
          throw ArgumentError('La nota es demasiado larga.');
        }
        final previous = data.annotations[reference];
        return _withAnnotations(data, {
          reference: (previous ?? const VerseAnnotation()).update(note: note),
        });
      });

  void _checkColor(StudyData data, UnderlineColor? color) {
    if (color == null) return;
    final active = data.activeColors;
    if (!active.contains(color) && active.length >= StudyData.maxColors) {
      throw StateError('Solo se permiten diez colores.');
    }
  }

  Future<void> setUnderline(
    Iterable<BibleReference> references,
    UnderlineColor? color,
  ) => _update((data) {
    _checkColor(data, color);
    return _withAnnotations(data, {
      for (final ref in references)
        ref: (data.annotations[ref] ?? const VerseAnnotation()).update(
          underline: color,
          clearColor: color == null,
        ),
    });
  });

  Future<void> nameColor(UnderlineColor color, String? meaning) =>
      _update((data) {
        final meanings = Map.of(data.meanings);
        if (meaning == null) {
          meanings.remove(color);
        } else {
          _checkColor(data, color);
          meanings[color] = meaning.trim();
        }
        return StudyData(
          meanings: meanings,
          annotations: data.annotations,
          entries: data.entries,
          words: data.words,
          wordPassages: data.wordPassages,
        );
      });

  Future<void> setTags(BibleReference ref, Set<String> tags) => _update(
    (data) => _withAnnotations(data, {
      ref: (data.annotations[ref] ?? const VerseAnnotation()).update(
        tags: tags,
      ),
    }),
  );

  Future<void> setMemory(Iterable<BibleReference> refs, bool enabled) =>
      _update(
        (data) => _withAnnotations(data, {
          for (final ref in refs)
            ref: (data.annotations[ref] ?? const VerseAnnotation()).update(
              memorize: enabled,
            ),
        }),
      );

  Future<void> saveGroup(
    String name,
    Iterable<BibleReference> verses, {
    VerseGroup? previous,
  }) => _update((data) {
    var id = previous?.id ?? DateTime.now().microsecondsSinceEpoch.toString();
    if (previous == null) {
      final ids = data.groups.map((g) => g.id).toSet();
      while (ids.contains(id)) {
        id += '+';
      }
    }
    return _replaceGroup(data, previous, VerseGroup(id, name.trim(), verses));
  });

  Future<void> deleteGroup(VerseGroup group) =>
      _update((data) => _replaceGroup(data, group, null));

  StudyData _replaceGroup(StudyData data, VerseGroup? old, VerseGroup? next) {
    final changes = <BibleReference, VerseAnnotation>{};
    for (final ref in {...?old?.verses, ...?next?.verses}) {
      final annotation = data.annotations[ref] ?? const VerseAnnotation();
      final groups = {...annotation.groups}
        ..removeWhere((g) => g.id == old?.id);
      if (next != null && next.verses.contains(ref)) groups.add(next);
      changes[ref] = annotation.update(owner: ref, groups: groups);
    }
    return _withAnnotations(data, changes);
  }

  StudyData _withAnnotations(
    StudyData data,
    Map<BibleReference, VerseAnnotation> changes,
  ) {
    final annotations = Map.of(data.annotations);
    for (final item in changes.entries) {
      if (!item.key.isVerse) throw ArgumentError('Selecciona un versículo.');
      if (item.value.isEmpty) {
        annotations.remove(item.key);
      } else {
        annotations[item.key] = item.value;
      }
    }
    return StudyData(
      meanings: data.meanings,
      words: data.words,
      wordPassages: data.wordPassages,
      annotations: annotations,
      entries: data.entries,
    );
  }

  Future<void> saveEntry({
    String? id,
    required String title,
    required String text,
    required Iterable<BibleReference> passages,
  }) => _update((data) {
    var nextId = DateTime.now().microsecondsSinceEpoch;
    while (data.entries.any((entry) => entry.id == '$nextId')) {
      nextId++;
    }
    final normalizedTitle = title.trim();
    final references = passages.toSet();
    if (normalizedTitle.isEmpty ||
        normalizedTitle.length > NotebookEntry.maxTitleLength ||
        text.length > NotebookEntry.maxTextLength ||
        references.length > NotebookEntry.maxPassages) {
      throw ArgumentError('La entrada del cuaderno no es válida.');
    }
    final entry = NotebookEntry(
      id: id ?? '$nextId',
      title: normalizedTitle,
      text: text.trim(),
      passages: references,
    );
    return StudyData(
      meanings: data.meanings,
      words: data.words,
      wordPassages: data.wordPassages,
      annotations: data.annotations,
      entries: [entry, ...data.entries.where((item) => item.id != entry.id)],
    );
  });

  Future<void> removeEntry(String id) => _update(
    (data) => StudyData(
      meanings: data.meanings,
      words: data.words,
      wordPassages: data.wordPassages,
      annotations: data.annotations,
      entries: data.entries.where((entry) => entry.id != id),
    ),
  );

  Future<void> saveWord(
    String word,
    String meaning, {
    String? previous,
    Iterable<BibleReference>? passages,
  }) => _update((data) {
    final words = Map.of(data.words)..remove(previous);
    final name = word.trim();
    if (name.isEmpty ||
        words.keys.any((key) => key.toLowerCase() == name.toLowerCase())) {
      throw ArgumentError('Escribe una palabra que aún no esté en tu lista.');
    }
    final refs =
        (passages ?? data.wordPassages[previous] ?? const <BibleReference>[])
            .toSet();
    if (refs.length > NotebookEntry.maxPassages) {
      throw ArgumentError('La palabra tiene demasiados pasajes.');
    }
    words[name] = meaning.trim();
    return StudyData(
      meanings: data.meanings,
      words: words,
      wordPassages: {...data.wordPassages, name: refs},
      annotations: data.annotations,
      entries: data.entries,
    );
  });

  Future<void> removeWord(String word) => _update(
    (data) => StudyData(
      meanings: data.meanings,
      words: Map.of(data.words)..remove(word),
      wordPassages: data.wordPassages,
      annotations: data.annotations,
      entries: data.entries,
    ),
  );

  Future<void> restore(StudyData data) => _update((_) => data);

  Future<void> _update(StudyData Function(StudyData) apply) {
    final operation = _pending.then((_) async {
      final next = apply(_data);
      await _repository.save(next);
      _data = next;
      notifyListeners();
    });
    _pending = operation.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return operation;
  }
}
