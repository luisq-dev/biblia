import 'package:biblia/data/search/bible_search_engine.dart';
import 'package:biblia/data/models/bible_reference.dart';
import 'package:biblia/data/models/passage_group.dart';
import 'package:biblia/data/models/study_data.dart';
import 'package:biblia/ui/reading/passage_picker_sheet.dart';
import 'package:biblia/state/study_controller.dart';
import 'package:biblia/ui/common/state_views.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class WordsScreen extends StatefulWidget {
  const WordsScreen({super.key, required this.onOpenReference});
  final void Function(BibleReference, {Iterable<int> additionalVerses})
  onOpenReference;

  @override
  State<WordsScreen> createState() => _WordsScreenState();
}

class _WordsScreenState extends State<WordsScreen> {
  String? query;
  @override
  Widget build(BuildContext context) {
    final study = context.watch<StudyController>();
    final words = study.data.words;
    final term = normalizeSearchText(query?.trim() ?? '');
    final names =
        words.keys
            .where(
              (key) =>
                  term.isEmpty ||
                  normalizeSearchText(key).contains(term) ||
                  normalizeSearchText(words[key]!).contains(term),
            )
            .toList()
          ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    void edit([String? name]) => showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _WordEditor(study: study, name: name),
    );
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Abrir menú',
          onPressed: () => Scaffold.of(context).openDrawer(),
          icon: const Icon(Icons.menu_rounded),
        ),
        title: query == null
            ? const Text('Mis palabras')
            : TextField(
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Palabra o significado',
                ),
                onChanged: (v) => setState(() => query = v),
              ),
        actions: [
          IconButton(
            tooltip: query == null
                ? 'Buscar en el diccionario'
                : 'Cerrar búsqueda',
            onPressed: () => setState(() => query = query == null ? '' : null),
            icon: Icon(query == null ? Icons.search : Icons.close),
          ),
          IconButton(
            tooltip: 'Nueva palabra',
            onPressed: () {
              setState(() => query = null);
              edit();
            },
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: names.isEmpty && term.isNotEmpty
          ? const Center(child: Text("No se encontraron palabras"))
          : names.isEmpty
          ? AppEmptyState(
              icon: Icons.abc_rounded,
              title: 'Tu primera palabra',
              message: 'Anota una palabra y escribe su significado ahora o más tarde.',
              actions: [
                FilledButton(
                  onPressed: edit,
                  child: const Text('Añadir palabra'),
                ),
              ],
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: names.length,
              separatorBuilder: (_, _) => const Divider(),
              itemBuilder: (context, i) {
                final name = names[i];
                final meaning = words[name]!;
                final groups = PassageGroup.group(
                  study.data.wordPassages[name] ?? const [],
                );
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ListTile(
                      title: Text(
                        name,
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontFamily: 'Literata'),
                      ),
                      subtitle: Text(
                        meaning.isEmpty ? 'Añadir significado' : meaning,
                      ),
                      onTap: () => edit(name),
                    ),
                    if (groups.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Wrap(
                          spacing: 8,
                          children: [
                            for (final group in groups)
                              ActionChip(
                                label: Text(group.label),
                                onPressed: () => widget.onOpenReference(
                                  group.first,
                                  additionalVerses: group.references
                                      .skip(1)
                                      .map((r) => r.verse!),
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
    );
  }
}

Future<void> dictionaryFromVerse(
  BuildContext context,
  Map<BibleReference, String> verses,
) async {
  final study = context.read<StudyController>();
  final choice = await showDialog<(String, BibleReference)>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: const Text('Elige una palabra'),
      scrollable: true,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final e in verses.entries) ...[
            Text(e.key.label, style: Theme.of(context).textTheme.titleMedium),
            Wrap(
              spacing: 6,
              children: [
                for (final word in RegExp(
                  r"[\p{L}\p{M}]+(?:[-’'][\p{L}\p{M}]+)*",
                  unicode: true,
                ).allMatches(e.value).map((m) => m[0]!).toSet())
                  ActionChip(
                    label: Text(word),
                    onPressed: () => Navigator.pop(dialog, (word, e.key)),
                  ),
              ],
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialog),
          child: const Text('Cancelar'),
        ),
      ],
    ),
  );
  if (choice == null || !context.mounted) return;
  final name = study.data.words.keys
      .where((key) => key.toLowerCase() == choice.$1.toLowerCase())
      .firstOrNull;
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _WordEditor(
      study: study,
      name: name,
      initial: choice.$1,
      source: choice.$2,
    ),
  );
}

class _WordEditor extends StatefulWidget {
  const _WordEditor({
    required this.study,
    this.name,
    this.initial,
    this.source,
  });
  final StudyController study;
  final String? name, initial;
  final BibleReference? source;
  @override
  State<_WordEditor> createState() => _WordEditorState();
}

class _WordEditorState extends State<_WordEditor> {
  late String word = widget.name ?? widget.initial ?? '';
  late String meaning = widget.study.data.words[widget.name] ?? '';
  late final passages = <BibleReference>{
    ...?widget.study.data.wordPassages[widget.name],
    ?widget.source,
  };
  Future<void> pick([PassageGroup? group]) async {
    FocusScope.of(context).unfocus();
    final remaining = {...passages}..removeAll(group?.references ?? const []);
    final selected = await showStudyPicker(
      context,
      initial: group?.references ?? const [],
      existing: remaining,
      limit: NotebookEntry.maxPassages,
    );
    if (!mounted || selected == null) return;
    setState(() {
      passages
        ..clear()
        ..addAll(remaining)
        ..addAll(selected);
    });
  }

  String? error;
  bool busy = false;

  Future<void> submit({bool delete = false}) async {
    if (delete) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('¿Eliminar palabra?'),
          content: const Text('También se borrará su significado.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Eliminar'),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
    }
    setState(() => busy = true);
    try {
      if (delete) {
        await widget.study.removeWord(widget.name!);
      } else {
        await widget.study.saveWord(
          word,
          meaning,
          previous: widget.name,
          passages: passages,
        );
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = e is ArgumentError
              ? e.message.toString()
              : 'No se pudieron guardar los cambios. Inténtalo de nuevo.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text(widget.name == null ? 'Nueva palabra' : 'Editar palabra'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextFormField(
          initialValue: word,
          autofocus: widget.name == null && widget.source == null,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(labelText: 'Palabra'),
          onChanged: (v) => word = v,
        ),
        const SizedBox(height: 16),
        TextFormField(
          initialValue: meaning,
          autofocus: widget.source != null && meaning.isEmpty,
          minLines: 3,
          maxLines: 6,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Significado (opcional)',
            alignLabelWithHint: true,
          ),
          onChanged: (v) => meaning = v,
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: [
            for (final group in PassageGroup.group(passages))
              InputChip(
                label: Text(group.label),
                onPressed: busy ? null : () => pick(group),
                deleteButtonTooltipMessage: 'Quitar ${group.label}',
                onDeleted: busy
                    ? null
                    : () =>
                          setState(() => passages.removeAll(group.references)),
              ),
          ],
        ),
        OutlinedButton.icon(
          onPressed: busy || passages.length >= NotebookEntry.maxPassages
              ? null
              : pick,
          icon: const Icon(Icons.add_rounded),
          label: const Text('Añadir pasaje'),
        ),
        if (error != null)
          Text(
            error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
      ],
    ),
    actions: [
      if (widget.name != null)
        IconButton(
          tooltip: 'Eliminar palabra',
          onPressed: busy ? null : () => submit(delete: true),
          icon: const Icon(Icons.delete_outline),
        ),
      TextButton(
        onPressed: busy ? null : () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: busy ? null : () => submit(),
        child: const Text('Guardar'),
      ),
    ],
  );
}
