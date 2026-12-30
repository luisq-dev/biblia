import 'package:biblia/data/models/study_data.dart';
import 'package:biblia/data/search/bible_search_engine.dart';
import 'package:biblia/ui/reading/passage_picker_sheet.dart';
import 'package:biblia/ui/study/verse_annotation_controls.dart';
import 'package:biblia/core/constants/bible_catalog.dart';
import 'package:biblia/data/models/bible_reference.dart';
import 'package:biblia/state/reading_controller.dart';
import 'package:biblia/state/study_controller.dart';
import 'package:biblia/ui/common/state_views.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class LinksScreen extends StatefulWidget {
  const LinksScreen({super.key, required this.open});
  final ValueChanged<BibleReference> open;

  @override
  State<LinksScreen> createState() => _LinksScreenState();
}

class _LinksScreenState extends State<LinksScreen> {
  final search = TextEditingController();
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = context.watch<StudyController>().data;
    final bible = context.watch<ReadingController>().dataset;
    final term = normalizeSearchText(search.text.trim());
    final groups =
        data.groups
            .where((g) => normalizeSearchText(g.title).contains(term))
            .toList()
          ..sort((a, b) {
            final name = normalizeSearchText(a.title)
                .compareTo(normalizeSearchText(b.title));
            return name == 0
                ? compareVerses(a.verses.first, b.verses.first)
                : name;
          });
    Future<void> edit([VerseGroup? group]) async {
      if (await editGroup(context, group: group) && mounted) {
        setState(search.clear);
      }
    }

    Widget verse(BibleReference ref) {
      final text = bible?.verse(ref.bookId, ref.chapter, ref.verse!)?.text;
      return ListTile(
        title: Text(ref.label, style: Theme.of(context).textTheme.titleMedium),
        subtitle: text == null
            ? null
            : Text(text, maxLines: 2, overflow: TextOverflow.ellipsis),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () {
          Navigator.pop(context);
          widget.open(ref);
        },
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Vínculos'),
        actions: [
          IconButton(
            tooltip: 'Nuevo vínculo',
            onPressed: edit,
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: TextField(
                controller: search,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Buscar por nombre',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: search.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Borrar búsqueda',
                          onPressed: () => setState(search.clear),
                          icon: const Icon(Icons.close),
                        ),
                ),
              ),
            ),
            Expanded(
              child: groups.isEmpty
                  ? term.isNotEmpty
                        ? const Center(
                            child: Text('No se encontraron vínculos'),
                          )
                        : AppEmptyState(
                            icon: Icons.link_rounded,
                            title: 'Aún no tienes vínculos',
                            message: 'Reúne versículos de distintos libros bajo un mismo tema.',
                            actions: [
                              FilledButton(
                                onPressed: edit,
                                child: const Text('Crear vínculo'),
                              ),
                            ],
                          )
                  : ListView.builder(
                      key: ValueKey(term),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                      itemCount: groups.length,
                      itemBuilder: (_, i) {
                        final group = groups[i];
                        final verses = group.verses.toList()
                          ..sort(compareVerses);
                        return Card(
                          child: Column(
                            children: [
                              ListTile(
                                title: Text(
                                  group.title,
                                  style: Theme.of(context).textTheme.titleLarge
                                      ?.copyWith(fontFamily: 'Literata'),
                                ),
                                subtitle: Text('${verses.length} versículos'),
                                trailing: IconButton(
                                  tooltip: 'Editar ${group.title}',
                                  icon: const Icon(Icons.edit_outlined),
                                  onPressed: () => edit(group),
                                ),
                                onTap: () => edit(group),
                              ),
                              const Divider(height: 1),
                              for (final ref in verses) verse(ref),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<bool> editGroup(
  BuildContext context, {
  VerseGroup? group,
  Iterable<BibleReference> initial = const [],
}) async {
  final study = context.read<StudyController>();
  final refs = {...?group?.verses, ...initial};
  var name = group?.name ?? '';
  var busy = false;
  return await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialog) => StatefulBuilder(
          builder: (d, update) {
            Future<void> add() async {
              FocusScope.of(d).unfocus();
              final selection = await showStudyPicker(
                d,
                initial: const [],
                existing: refs,
                versesOnly: true,
                limit: refs.length + NotebookEntry.maxPassages,
              );
              if (selection != null && d.mounted) {
                update(() => refs.addAll(selection));
              }
            }

            Future<void> save({bool remove = false}) async {
              if (remove) {
                final confirmed = await showDialog<bool>(
                  context: d,
                  builder: (c) => AlertDialog(
                    title: const Text('¿Eliminar este vínculo?'),
                    content: const Text(
                      'Se conservarán tus notas, etiquetas y los demás vínculos.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(c),
                        child: const Text('Cancelar'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(c, true),
                        child: const Text('Eliminar'),
                      ),
                    ],
                  ),
                );
                if (confirmed != true || !d.mounted) return;
              }
              update(() => busy = true);
              final ok = await saveStudyChange(
                d,
                () => remove
                    ? study.deleteGroup(group!)
                    : study.saveGroup(name, refs, previous: group),
              );
              if (!d.mounted) return;
              if (ok) {
                Navigator.pop(d, true);
              } else {
                update(() => busy = false);
              }
            }

            return AlertDialog(
              scrollable: true,
              title: Text(group == null ? 'Nuevo vínculo' : 'Editar vínculo'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextFormField(
                    initialValue: name,
                    onChanged: (v) => name = v,
                    decoration: const InputDecoration(
                      labelText: 'Nombre del vínculo',
                      hintText: 'Ej. La fe y las obras',
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    refs.length < 2
                        ? 'Elige al menos dos versículos.'
                        : '${refs.length} versículos',
                  ),
                  Wrap(
                    spacing: 6,
                    children: [
                      for (final ref in refs)
                        InputChip(
                          label: Text(ref.label),
                          deleteButtonTooltipMessage: 'Quitar ${ref.label}',
                          onDeleted: busy
                              ? null
                              : () => update(() => refs.remove(ref)),
                        ),
                    ],
                  ),
                  OutlinedButton.icon(
                    onPressed: busy ? null : add,
                    icon: const Icon(Icons.add),
                    label: const Text('Añadir pasaje'),
                  ),
                ],
              ),
              actions: [
                if (group != null)
                  IconButton(
                    tooltip: 'Eliminar vínculo',
                    onPressed: busy ? null : () => save(remove: true),
                    icon: const Icon(Icons.delete_outline),
                  ),
                TextButton(
                  onPressed: busy ? null : () => Navigator.pop(d),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  onPressed: busy || refs.length < 2 ? null : () => save(),
                  child: const Text('Guardar vínculo'),
                ),
              ],
            );
          },
        ),
      ) ??
      false;
}

int compareVerses(BibleReference a, BibleReference b) {
  final book = BibleCatalog.indexOf(a.bookId)
      .compareTo(BibleCatalog.indexOf(b.bookId));
  if (book != 0) return book;
  final chapter = a.chapter.compareTo(b.chapter);
  return chapter != 0 ? chapter : a.verse!.compareTo(b.verse!);
}
