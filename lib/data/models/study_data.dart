import 'package:biblia/data/models/bible_reference.dart';
import 'package:biblia/data/models/reading_progress.dart';

enum UnderlineColor {
  gold,
  blue,
  rose,
  green,
  purple,
  orange,
  teal,
  red,
  indigo,
  brown,
  lime,
  cyan,
  coral,
  plum,
  graphite,
}

class VerseGroup {
  VerseGroup(this.id, this.name, Iterable<BibleReference> references)
    : verses = Set.unmodifiable(references) {
    if (id.isEmpty || verses.length < 2 || verses.any((r) => !r.isVerse)) {
      throw const FormatException('Vínculo no válido.');
    }
  }
  final String id;
  final String name;
  final Set<BibleReference> verses;
  String get title => name.isEmpty ? 'Vínculo sin nombre' : name;

  Map<String, Object> toJson() => {
    'name': name,
    'verses': verses.map((v) => v.toJson()).toList(),
  };
  factory VerseGroup.fromJson(String id, Object? value) {
    if (value is! Map<String, dynamic> ||
        value['name'] is! String ||
        value['verses'] is! List) {
      throw const FormatException('Vínculo no válido.');
    }
    return VerseGroup(
      id,
      value['name'] as String,
      (value['verses'] as List).map((v) => validReference(v)),
    );
  }
}

class VerseAnnotation {
  const VerseAnnotation({
    this.note = '',
    this.underline,
    this.tags = const {},
    this.groups = const {},
    this.owner,
    this.memorize = false,
  });
  final Set<String> tags;
  final BibleReference? owner;
  final Set<VerseGroup> groups;
  Set<BibleReference> get links =>
      {for (final group in groups) ...group.verses}..remove(owner);
  final bool memorize;

  VerseAnnotation update({
    String? note,
    UnderlineColor? underline,
    bool clearColor = false,
    Set<String>? tags,
    Set<VerseGroup>? groups,
    BibleReference? owner,
    bool? memorize,
  }) => VerseAnnotation(
    note: note ?? this.note,
    underline: clearColor ? null : underline ?? this.underline,
    tags: tags == null ? this.tags : Set.unmodifiable(tags),
    groups: groups == null ? this.groups : Set.unmodifiable(groups),
    owner: owner ?? this.owner,
    memorize: memorize ?? this.memorize,
  );

  static const maxNoteLength = 5000;
  final String note;
  final UnderlineColor? underline;

  bool get isEmpty =>
      note.isEmpty &&
      underline == null &&
      tags.isEmpty &&
      groups.isEmpty &&
      !memorize;

  Map<String, Object?> toJson() => {
    if (tags.isNotEmpty) 'tags': tags.toList(),
    if (memorize) 'memorize': true,
    if (note.isNotEmpty) 'note': note,
    if (underline != null) 'underline': underline!.name,
  };

  factory VerseAnnotation.fromJson(Map<String, dynamic> json) {
    final note = json['note'] ?? '';
    final color = json['underline'];
    final tags = json['tags'] ?? [];
    final memorize = json['memorize'] ?? false;
    if (tags is! List ||
        tags.any((t) => t is! String || t.trim().isEmpty) ||
        memorize is! bool) {
      throw const FormatException('Anotación no válida.');
    }
    if (note is! String ||
        note.length > maxNoteLength ||
        (color != null &&
            !UnderlineColor.values.any((item) => item.name == color))) {
      throw const FormatException('Anotación de versículo no válida.');
    }
    return VerseAnnotation(
      tags: Set<String>.unmodifiable(tags.cast<String>()),
      memorize: memorize,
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
  static const maxColors = 10;
  Set<UnderlineColor> get activeColors => {
    UnderlineColor.gold,
    UnderlineColor.blue,
    UnderlineColor.rose,
    ...meanings.keys,
    ...annotations.values.map((a) => a.underline).whereType<UnderlineColor>(),
  };

  const StudyData.empty()
    : meanings = const {},
      wordPassages = const {},
      words = const {},
      annotations = const {},
      entries = const [];

  final Map<String, String> words;
  final Map<String, List<BibleReference>> wordPassages;
  final Map<UnderlineColor, String> meanings;
  StudyData({
    Map<UnderlineColor, String> meanings = const {},
    Map<String, Iterable<BibleReference>> wordPassages = const {},
    Map<String, String> words = const {},
    required Map<BibleReference, VerseAnnotation> annotations,
    required Iterable<NotebookEntry> entries,
  }) : meanings = Map.unmodifiable(meanings),
       wordPassages = Map.unmodifiable({
         for (final entry in wordPassages.entries)
           if (words.containsKey(entry.key) && entry.value.isNotEmpty)
             entry.key: List<BibleReference>.unmodifiable(entry.value),
       }),
       words = Map.unmodifiable(words),
       annotations = Map.unmodifiable(annotations),
       entries = List.unmodifiable(entries);

  final Map<BibleReference, VerseAnnotation> annotations;
  final List<NotebookEntry> entries;
  // All members point to the same group. Store it only once in backups.
  Set<VerseGroup> get groups =>
      annotations.values.expand((a) => a.groups).toSet();

  bool get isEmpty =>
      meanings.isEmpty &&
      words.isEmpty &&
      annotations.isEmpty &&
      entries.isEmpty;

  Map<String, Object?> toJson() => {
    if (groups.isNotEmpty)
      'verseGroups': {for (final group in groups) group.id: group.toJson()},
    if (meanings.isNotEmpty)
      'meanings': {for (final e in meanings.entries) e.key.name: e.value},
    if (wordPassages.isNotEmpty)
      'wordPassages': {
        for (final entry in wordPassages.entries)
          entry.key: entry.value.map((ref) => ref.toJson()).toList(),
      },
    if (words.isNotEmpty) 'words': words,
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
    final palette = value['meanings'] ?? <String, dynamic>{};
    if (palette is! Map<String, dynamic> ||
        palette.entries.any(
          (e) =>
              e.value is! String ||
              !UnderlineColor.values.any((c) => c.name == e.key),
        )) {
      throw const FormatException('Colores no válidos.');
    }
    final rawWords = value['words'] ?? <String, dynamic>{};
    if (rawWords is! Map<String, dynamic> ||
        rawWords.entries.any(
          (e) => e.key.trim().isEmpty || e.value is! String,
        )) {
      throw const FormatException('Palabras no válidas.');
    }
    final rawLinks = value['wordPassages'] ?? <String, dynamic>{};
    if (rawLinks is! Map<String, dynamic>) {
      throw const FormatException('Pasajes de palabras no válidos.');
    }
    final links = <String, Set<BibleReference>>{};
    for (final entry in rawLinks.entries) {
      final refs = entry.value;
      if (!rawWords.containsKey(entry.key) ||
          refs is! List ||
          refs.length > NotebookEntry.maxPassages) {
        throw const FormatException('Pasajes de palabra no válidos.');
      }
      links[entry.key] = refs.map((item) => validReference(item)).toSet();
    }
    final rawAnnotations = value['annotations'];
    final rawEntries = value['entries'];
    if (rawAnnotations is! List ||
        rawEntries is! List ||
        rawAnnotations.length > 50000 ||
        rawEntries.length > 10000) {
      throw const FormatException('Datos de estudio no válidos.');
    }

    final rawGroups = value['verseGroups'] ?? <String, dynamic>{};
    if (rawGroups is! Map<String, dynamic>) {
      throw const FormatException('Vínculos no válidos.');
    }
    final groups = {
      for (final e in rawGroups.entries)
        e.key: VerseGroup.fromJson(e.key, e.value),
    };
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
      // Old backups contain each pair in both directions.
      final legacy = item['links'] ?? [];
      if (legacy is! List) throw const FormatException('Vínculos no válidos.');
      for (final raw in legacy) {
        final target = validReference(raw);
        if (target == reference) continue;
        final id = ([reference.key, target.key]..sort()).join('|');
        groups.putIfAbsent(id, () => VerseGroup(id, '', [reference, target]));
      }
    }
    final memberships = <BibleReference, Set<VerseGroup>>{};
    for (final group in groups.values) {
      for (final ref in group.verses) {
        (memberships[ref] ??= {}).add(group);
      }
    }
    for (final e in memberships.entries) {
      annotations[e.key] = (annotations[e.key] ?? const VerseAnnotation())
          .update(owner: e.key, groups: e.value);
    }

    final entries = rawEntries.map(NotebookEntry.fromJson).toList();
    if (entries.map((entry) => entry.id).toSet().length != entries.length) {
      throw const FormatException('El cuaderno contiene entradas duplicadas.');
    }
    return StudyData(
      meanings: {
        for (final e in palette.entries)
          UnderlineColor.values.byName(e.key): e.value as String,
      },
      words: Map<String, String>.from(rawWords),
      wordPassages: links,
      annotations: annotations,
      entries: entries,
    );
  }
}
