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

  Future<void> setNote(BibleReference reference, String text) => _update((
    data,
  ) {
    final note = text.trim();
    if (note.length > VerseAnnotation.maxNoteLength) {
      throw ArgumentError('La nota es demasiado larga.');
    }
    final previous = data.annotations[reference];
    return _withAnnotations(data, {
      reference: VerseAnnotation(note: note, underline: previous?.underline),
    });
  });

  Future<void> setUnderline(
    Iterable<BibleReference> references,
    UnderlineColor? color,
  ) => _update(
    (data) => _withAnnotations(data, {
      for (final reference in references)
        reference: VerseAnnotation(
          note: data.annotations[reference]?.note ?? '',
          underline: color,
        ),
    }),
  );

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
    return StudyData(annotations: annotations, entries: data.entries);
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
      annotations: data.annotations,
      entries: [entry, ...data.entries.where((item) => item.id != entry.id)],
    );
  });

  Future<void> removeEntry(String id) => _update(
    (data) => StudyData(
      annotations: data.annotations,
      entries: data.entries.where((entry) => entry.id != id),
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
