import 'package:biblia/data/models/bible_reference.dart';
import 'package:biblia/data/models/reading_progress.dart';

enum UnderlineColor { gold, blue, rose }

class VerseAnnotation {
  const VerseAnnotation({this.note = '', this.underline});

  static const maxNoteLength = 5000;
  final String note;
  final UnderlineColor? underline;

  bool get isEmpty => note.isEmpty && underline == null;

  Map<String, Object?> toJson() => {
    if (note.isNotEmpty) 'note': note,
    if (underline != null) 'underline': underline!.name,
  };

  factory VerseAnnotation.fromJson(Map<String, dynamic> json) {
    final note = json['note'] ?? '';
    final color = json['underline'];
    if (note is! String ||
        note.length > maxNoteLength ||
        (color != null &&
            !UnderlineColor.values.any((item) => item.name == color))) {
      throw const FormatException('Anotación de versículo no válida.');
    }
    return VerseAnnotation(
      note: note,
      underline: color == null
          ? null
          : UnderlineColor.values.firstWhere((item) => item.name == color),
    );
  }
}

class NotebookEntry {
  NotebookEntry({
    required this.id,
    required this.title,
    required this.text,
    required Iterable<BibleReference> passages,
  }) : passages = List.unmodifiable(passages);

  static const maxTitleLength = 100;
  static const maxTextLength = 20000;
  static const maxPassages = 200;

  final String id;
  final String title;
  final String text;
  final List<BibleReference> passages;

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'text': text,
    'passages': passages.map((reference) => reference.toJson()).toList(),
  };

  factory NotebookEntry.fromJson(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Entrada del cuaderno no válida.');
    }
    final id = value['id'];
    final title = value['title'];
    final text = value['text'];
    final passages = value['passages'];
    if (id is! String ||
        id.isEmpty ||
        id.length > 32 ||
        title is! String ||
        title.trim().isEmpty ||
        title.length > maxTitleLength ||
        text is! String ||
        text.length > maxTextLength ||
        passages is! List ||
        passages.length > maxPassages) {
      throw const FormatException('Entrada del cuaderno no válida.');
    }
    return NotebookEntry(
      id: id,
      title: title,
      text: text,
      passages: passages.map((item) => validReference(item)).toSet(),
    );
  }
}

class StudyData {
  const StudyData.empty() : annotations = const {}, entries = const [];

  StudyData({
    required Map<BibleReference, VerseAnnotation> annotations,
    required Iterable<NotebookEntry> entries,
  }) : annotations = Map.unmodifiable(annotations),
       entries = List.unmodifiable(entries);

  final Map<BibleReference, VerseAnnotation> annotations;
  final List<NotebookEntry> entries;

  bool get isEmpty => annotations.isEmpty && entries.isEmpty;

  Map<String, Object?> toJson() => {
    'annotations': [
      for (final item in annotations.entries)
        {'reference': item.key.toJson(), ...item.value.toJson()},
    ],
    'entries': entries.map((entry) => entry.toJson()).toList(),
  };

  factory StudyData.fromJson(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Datos de estudio no válidos.');
    }
    final rawAnnotations = value['annotations'];
    final rawEntries = value['entries'];
    if (rawAnnotations is! List ||
        rawEntries is! List ||
        rawAnnotations.length > 50000 ||
        rawEntries.length > 10000) {
      throw const FormatException('Datos de estudio no válidos.');
    }

    final annotations = <BibleReference, VerseAnnotation>{};
    for (final item in rawAnnotations) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('Anotación de versículo no válida.');
      }
      final reference = validReference(item['reference']);
      if (!reference.isVerse || annotations.containsKey(reference)) {
        throw const FormatException('Referencia de anotación no válida.');
      }
      annotations[reference] = VerseAnnotation.fromJson(item);
    }

    final entries = rawEntries.map(NotebookEntry.fromJson).toList();
    if (entries.map((entry) => entry.id).toSet().length != entries.length) {
      throw const FormatException('El cuaderno contiene entradas duplicadas.');
    }
    return StudyData(annotations: annotations, entries: entries);
  }
}
