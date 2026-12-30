import 'package:biblia/data/search/bible_search_engine.dart';
import 'package:biblia/ui/study/practice.dart';
import 'package:biblia/ui/study/links_screen.dart';
import 'package:biblia/data/models/passage_group.dart';
import 'package:biblia/data/models/bible_reference.dart';
import 'package:biblia/data/models/study_data.dart';
import 'package:biblia/state/reading_controller.dart';
import 'package:biblia/state/study_controller.dart';
import 'package:biblia/ui/common/state_views.dart';
import 'package:biblia/ui/reading/passage_picker_sheet.dart';
import 'package:biblia/ui/study/verse_annotation_controls.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class NotebookScreen extends StatefulWidget {
  const NotebookScreen({super.key, required this.onOpenReference});

  final void Function(BibleReference, {Iterable<int> additionalVerses})
  onOpenReference;

  @override
  State<NotebookScreen> createState() => _NotebookScreenState();
}

class _NotebookScreenState extends State<NotebookScreen> {
  String? query;
  @override
  Widget build(BuildContext context) {
    final data = context.watch<StudyController>().data;
    final term = normalizeSearchText(query?.trim() ?? '');
    bool matches(String text) => normalizeSearchText(text).contains(term);
    final entries = term.isEmpty
        ? data.entries
        : data.entries
              .where(
                (e) =>
                    matches(e.title) ||
                    matches(e.text) ||
                    e.passages.any((p) => matches(p.label)),
              )
              .toList();
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Abrir menú',
            onPressed: () => Scaffold.of(context).openDrawer(),
            icon: const Icon(Icons.menu_rounded),
          ),
          title: query == null
              ? const Text('Cuaderno de estudio')
              : TextField(
                  autofocus: true,
                  onChanged: (v) => setState(() => query = v),
                  decoration: const InputDecoration(
                    hintText: 'Nota o libro',
                    border: InputBorder.none,
                  ),
                ),
          actions: [
            IconButton(
              tooltip: query == null
                  ? 'Buscar en el cuaderno'
                  : 'Cerrar búsqueda',
              icon: Icon(query == null ? Icons.search : Icons.close),
              onPressed: () =>
                  setState(() => query = query == null ? '' : null),
            ),
            if (query == null)
              IconButton(
                tooltip: 'Nuevo estudio',
                onPressed: () => openStudyEditor(context),
                icon: const Icon(Icons.add_rounded),
              ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Estudios'),
              Tab(text: 'Anotaciones'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            data.entries.isEmpty
                ? AppEmptyState(
                    icon: Icons.menu_book_outlined,
                    title: 'Aún no tienes estudios',
                    message: 'Reúne tus apuntes y pasajes en una entrada.',
                    actions: [
                      FilledButton(
                        onPressed: () => openStudyEditor(context),
                        child: const Text('Nuevo estudio'),
                      ),
                    ],
                  )
                : entries.isEmpty
                ? const Center(child: Text('No se encontraron estudios'))
                : ListView.builder(
                    key: ValueKey(term),
                    padding: const EdgeInsets.all(16),
                    itemCount: entries.length,
                    itemBuilder: (context, index) {
                      final entry = entries[index];
                      final groups = PassageGroup.group(entry.passages);
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(entry.title),
                                onTap: () =>
                                    openStudyEditor(context, entry: entry),
                                trailing: const Icon(Icons.edit_outlined),
                              ),
                              if (entry.text.isNotEmpty)
                                Text(
                                  entry.text,
                                  maxLines: 4,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              if (entry.passages.isNotEmpty)
                                Wrap(
                                  spacing: 8,
                                  children: [
                                    for (final reference in groups.take(4))
                                      ActionChip(
                                        label: Text(reference.label),
                                        onPressed: () => widget.onOpenReference(
                                          reference.first,
                                          additionalVerses: reference.references
                                              .skip(1)
                                              .map((r) => r.verse!),
                                        ),
                                      ),
                                    if (groups.length > 4)
                                      ActionChip(
                                        label: Text(
                                          '+${groups.length - 4} pasajes',
                                        ),
                                        onPressed: () => openStudyEditor(
                                          context,
                                          entry: entry,
                                        ),
                                      ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
            data.annotations.isEmpty
                ? const AppEmptyState(
                    icon: Icons.format_underlined_rounded,
                    title: 'Aún no tienes anotaciones',
                    message: 'Selecciona un versículo en Lectura y abre Acciones para añadir una nota o un subrayado.',
                  )
                : _Annotations(
                    annotations: data.annotations,
                    term: term,
                    onOpen: widget.onOpenReference,
                  ),
          ],
        ),
      ),
    );
  }
}

class _Annotations extends StatefulWidget {
  const _Annotations({
    required this.annotations,
    required this.onOpen,
    required this.term,
  });
  final String term;
  final Map<BibleReference, VerseAnnotation> annotations;
  final ValueChanged<BibleReference> onOpen;

  @override
  State<_Annotations> createState() => _AnnotationsState();
}

class _AnnotationsState extends State<_Annotations> {
  String? tag;
  bool notesOnly = false;
  UnderlineColor? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final data = context.watch<StudyController>().data;
    final tags =
        widget.annotations.values.expand((a) => a.tags).toSet().toList()
          ..sort();
    if (!tags.contains(tag)) tag = null;
    final refs = widget.annotations.keys.where((ref) {
      final item = widget.annotations[ref]!;
      return (widget.term.isEmpty ||
              normalizeSearchText(ref.label).contains(widget.term) ||
              normalizeSearchText(item.note).contains(widget.term) ||
              item.links.any(
                (r) => normalizeSearchText(r.label).contains(widget.term),
              )) &&
          (tag == null || item.tags.contains(tag)) &&
          (!notesOnly || item.note.isNotEmpty) &&
          (color == null || item.underline == color);
    }).toList()..sort(compareVerses);

    Widget filter(String label, {bool notes = false, UnderlineColor? shade}) =>
        ChoiceChip(
          label: Text(label),
          selected: tag == null && notesOnly == notes && color == shade,
          avatar: shade == null
              ? null
              : Icon(
                  Icons.format_underlined_rounded,
                  color: underlinePaint(shade, theme.brightness),
                ),
          onSelected: (_) => setState(() {
            tag = null;
            notesOnly = notes;
            color = shade;
          }),
        );
    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            spacing: 8,
            children: [
              filter('Todas'),
              filter('Con nota', notes: true),
              for (final name in tags)
                ChoiceChip(
                  label: Text('#$name'),
                  selected: tag == name,
                  onSelected: (v) => setState(() {
                    tag = v ? name : null;
                    notesOnly = false;
                    color = null;
                  }),
                ),
              for (final shade in data.activeColors)
                filter(colorLabel(data, shade), shade: shade),
            ],
          ),
        ),
        Expanded(
          child: refs.isEmpty && widget.term.isNotEmpty
              ? const Center(child: Text("No se encontraron anotaciones"))
              : refs.isEmpty
              ? Center(
                  child: TextButton(
                    onPressed: () => setState(() {
                      tag = null;
                      notesOnly = false;
                      color = null;
                    }),
                    child: const Text('Sin resultados. Ver todas'),
                  ),
                )
              : ListView.builder(
                  key: ValueKey((notesOnly, color, tag, widget.term)),
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  itemCount: refs.length,
                  itemBuilder: (context, index) {
                    final ref = refs[index];
                    final item = widget.annotations[ref]!;
                    final shade = item.underline;
                    final paint = shade == null
                        ? null
                        : underlinePaint(shade, theme.brightness);
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (index == 0 || refs[index - 1].bookId != ref.bookId)
                          Padding(
                            padding: const EdgeInsets.only(top: 16, bottom: 6),
                            child: Semantics(
                              header: true,
                              child: Text(
                                ref.bookName,
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontFamily: 'Literata',
                                ),
                              ),
                            ),
                          ),
                        const Divider(height: 1),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(ref.label),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (shade != null)
                                Text(
                                  'Subrayado · ${colorLabel(data, shade)}',
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: paint,
                                  ),
                                ),
                              if (item.tags.isNotEmpty)
                                Text(item.tags.map((t) => '#$t').join('  ')),
                              if (item.memorize) const Text('En repaso'),
                              if (item.links.isNotEmpty)
                                Wrap(
                                  spacing: 6,
                                  children: [
                                    for (final link in item.links)
                                      ActionChip(
                                        avatar: const Icon(
                                          Icons.link,
                                          size: 16,
                                        ),
                                        label: Text(link.label),
                                        onPressed: () => widget.onOpen(link),
                                      ),
                                  ],
                                ),
                              if (item.note.isNotEmpty)
                                Text(
                                  item.note,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                ),
                            ],
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Etiquetas de ${ref.label}',
                                onPressed: () => editTags(context, [ref]),
                                icon: const Icon(Icons.sell_outlined),
                              ),
                              IconButton(
                                tooltip: 'Editar nota de ${ref.label}',
                                onPressed: () => editVerseNote(context, ref),
                                icon: const Icon(Icons.edit_outlined),
                              ),
                            ],
                          ),
                          onTap: () => widget.onOpen(ref),
                        ),
                      ],
                    );
                  },
                ),
        ),
      ],
    );
  }
}

Future<void> openStudyEditor(
  BuildContext context, {
  NotebookEntry? entry,
  Iterable<BibleReference> passages = const [],
}) => Navigator.of(context).push<void>(
  MaterialPageRoute(
    builder: (_) => _StudyEditor(entry: entry, passages: passages),
  ),
);

class _StudyEditor extends StatefulWidget {
  const _StudyEditor({this.entry, required this.passages});

  final NotebookEntry? entry;
  final Iterable<BibleReference> passages;

  @override
  State<_StudyEditor> createState() => _StudyEditorState();
}

class _StudyEditorState extends State<_StudyEditor> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _text;
  late final Set<BibleReference> _passages;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.entry?.title);
    _text = TextEditingController(text: widget.entry?.text);
    _passages = {...?widget.entry?.passages, ...widget.passages};
  }

  @override
  void dispose() {
    _title.dispose();
    _text.dispose();
    super.dispose();
  }

  Future<void> _addPassage([PassageGroup? editing]) async {
    final remaining = {..._passages}
      ..removeAll(editing?.references ?? const []);
    final result = await showStudyPicker(
      context,
      initial: editing?.references ?? const [],
      existing: remaining,
      limit: NotebookEntry.maxPassages,
    );
    if (result == null || !mounted) return;
    // Al editar, la cita conserva su posición entre las demás.
    final updated = <BibleReference>{};
    var inserted = false;
    for (final ref in _passages) {
      if (remaining.contains(ref)) {
        updated.add(ref);
      } else if (!inserted) {
        updated.addAll(result);
        inserted = true;
      }
    }
    if (!inserted) updated.addAll(result);
    setState(() {
      _passages
        ..clear()
        ..addAll(updated);
    });
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    await _finish(
      () => context.read<StudyController>().saveEntry(
        id: widget.entry?.id,
        title: _title.text,
        text: _text.text,
        passages: _passages,
      ),
    );
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('¿Borrar este estudio?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Borrar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _finish(
      () => context.read<StudyController>().removeEntry(widget.entry!.id),
    );
  }

  Future<void> _finish(Future<void> Function() operation) async {
    setState(() => _busy = true);
    try {
      await operation();
      if (mounted) Navigator.of(context).pop();
    } on Object {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo actualizar el estudio.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasText = context.watch<ReadingController>().isReady;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.entry == null ? 'Nuevo estudio' : 'Editar estudio'),
        actions: [
          if (widget.entry != null)
            IconButton(
              tooltip: 'Borrar estudio',
              onPressed: _busy ? null : _delete,
              icon: const Icon(Icons.delete_outline_rounded),
            ),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              TextFormField(
                controller: _title,
                enabled: !_busy,
                maxLength: NotebookEntry.maxTitleLength,
                decoration: const InputDecoration(labelText: 'Título'),
                validator: (value) {
                  final title = value?.trim() ?? '';
                  if (title.isEmpty) return 'Escribe un título.';
                  if (title.length > NotebookEntry.maxTitleLength) {
                    return 'El título es demasiado largo.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _text,
                enabled: !_busy,
                minLines: 5,
                maxLines: 12,
                maxLength: NotebookEntry.maxTextLength,
                decoration: const InputDecoration(labelText: 'Apuntes'),
                validator: (value) =>
                    (value?.length ?? 0) > NotebookEntry.maxTextLength
                    ? 'Los apuntes son demasiado largos.'
                    : null,
              ),
              const SizedBox(height: 12),
              if (_passages.isNotEmpty)
                Wrap(
                  spacing: 8,
                  children: [
                    for (final reference in PassageGroup.group(_passages))
                      InputChip(
                        label: Text(reference.label),
                        onPressed: _busy ? null : () => _addPassage(reference),
                        deleteButtonTooltipMessage: 'Quitar ${reference.label}',
                        onDeleted: _busy
                            ? null
                            : () => setState(
                                () => _passages.removeAll(reference.references),
                              ),
                      ),
                  ],
                ),
              OutlinedButton.icon(
                onPressed:
                    _busy ||
                        !hasText ||
                        _passages.length >= NotebookEntry.maxPassages
                    ? null
                    : _addPassage,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Añadir pasaje'),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _busy ? null : _save,
                child: const Text('Guardar estudio'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
