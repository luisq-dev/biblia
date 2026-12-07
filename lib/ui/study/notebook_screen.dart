import 'package:biblia/data/models/bible_reference.dart';
import 'package:biblia/data/models/study_data.dart';
import 'package:biblia/state/reading_controller.dart';
import 'package:biblia/state/study_controller.dart';
import 'package:biblia/ui/common/state_views.dart';
import 'package:biblia/ui/reading/passage_picker_sheet.dart';
import 'package:biblia/ui/study/verse_annotation_controls.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class NotebookScreen extends StatelessWidget {
  const NotebookScreen({super.key, required this.onOpenReference});

  final ValueChanged<BibleReference> onOpenReference;

  @override
  Widget build(BuildContext context) {
    final data = context.watch<StudyController>().data;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Cuaderno de estudio'),
          actions: [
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
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: data.entries.length,
                    itemBuilder: (context, index) {
                      final entry = data.entries[index];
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
                                    for (final reference in entry.passages.take(
                                      4,
                                    ))
                                      ActionChip(
                                        label: Text(reference.label),
                                        onPressed: () =>
                                            onOpenReference(reference),
                                      ),
                                    if (entry.passages.length > 4)
                                      ActionChip(
                                        label: Text(
                                          '+${entry.passages.length - 4} pasajes',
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
                : ListView(
                    padding: const EdgeInsets.all(12),
                    children: [
                      for (final item in data.annotations.entries)
                        ListTile(
                          title: Text(item.key.label),
                          subtitle: Text(
                            item.value.note.isEmpty
                                ? 'Subrayado'
                                : item.value.note,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                          leading: Icon(
                            item.value.underline == null
                                ? Icons.sticky_note_2_outlined
                                : Icons.format_underlined_rounded,
                            color: item.value.underline != null
                                ? underlinePaint(
                                    item.value.underline!,
                                    Theme.of(context).brightness,
                                  )
                                : null,
                          ),
                          trailing: IconButton(
                            tooltip: 'Editar nota de ${item.key.label}',
                            onPressed: () => editVerseNote(context, item.key),
                            icon: const Icon(Icons.edit_outlined),
                          ),
                          onTap: () => onOpenReference(item.key),
                        ),
                    ],
                  ),
          ],
        ),
      ),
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

  Future<void> _addPassage() async {
    final reference = await showPassagePicker(
      context,
      reading: context.read<ReadingController>(),
    );
    if (reference != null && mounted) {
      setState(() => _passages.add(reference));
    }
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
                  if (title.length > NotebookEntry.maxTitleLength)
                    return 'El título es demasiado largo.';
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
                    for (final reference in _passages)
                      InputChip(
                        label: Text(reference.label),
                        deleteButtonTooltipMessage: 'Quitar ${reference.label}',
                        onDeleted: _busy
                            ? null
                            : () => setState(() => _passages.remove(reference)),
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
