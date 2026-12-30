import 'package:biblia/ui/study/links_screen.dart';
import 'package:biblia/data/models/bible_reference.dart';
import 'package:biblia/data/models/study_data.dart';
import 'package:biblia/state/reading_controller.dart';
import 'package:biblia/state/study_controller.dart';
import 'package:biblia/ui/reading/passage_picker_sheet.dart';
import 'package:biblia/ui/study/verse_annotation_controls.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

String maskedVerse(String text, int level) {
  var index = 0;
  return text.replaceAllMapped(RegExp(r'[\p{L}\p{M}\d]+', unicode: true), (m) {
    final hidden = const [0, 2, 1, 3][index++ % 4] < level;
    return hidden ? '____' : m[0]!;
  });
}

class PracticeScreen extends StatefulWidget {
  const PracticeScreen({super.key});
  @override
  State<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends State<PracticeScreen> {
  int index = 0, level = 0;
  bool reveal = false;
  void move(int to) => setState(() {
    index = to;
    level = 0;
    reveal = false;
  });

  @override
  Widget build(BuildContext context) {
    final study = context.watch<StudyController>();
    final bible = context.watch<ReadingController>().dataset;
    final cards = study.data.annotations.entries
        .where((e) => e.value.memorize)
        .map((e) => e.key)
        .toList();
    final i = index.clamp(0, cards.isEmpty ? 0 : cards.length - 1);
    final ref = cards.isEmpty ? null : cards[i];
    final text = ref == null
        ? null
        : bible?.verse(ref.bookId, ref.chapter, ref.verse!)?.text;
    Future<void> add() async {
      final selected = await showStudyPicker(
        context,
        initial: const [],
        versesOnly: true,
        existing: cards.toSet(),
        limit: cards.length + NotebookEntry.maxPassages,
      );
      if (selected == null || !context.mounted) return;
      final verses = selected.where((r) => r.isVerse).toList();
      if (verses.isEmpty) return;
      if (await saveStudyChange(context, () => study.setMemory(verses, true)) &&
          mounted) {
        move(
          study.data.annotations.entries
              .where((e) => e.value.memorize)
              .toList()
              .indexWhere((e) => e.key == verses.first),
        );
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Memorizar'),
        actions: [
          IconButton(
            tooltip: 'Añadir versículos',
            onPressed: add,
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (ref == null) ...[
              const SizedBox(height: 60),
              const Icon(Icons.style_outlined, size: 56),
              const SizedBox(height: 18),
              Text(
                'Crea tu primera tarjeta',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 18),
                child: Text(
                  'Elige un versículo y oculta palabras poco a poco hasta recitarlo de memoria.',
                  textAlign: TextAlign.center,
                ),
              ),
              FilledButton(
                onPressed: add,
                child: const Text('Elegir versículos'),
              ),
            ] else ...[
              Text(
                'Tarjeta ${i + 1} de ${cards.length}',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    children: [
                      Text(
                        ref.label,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const Divider(height: 32),
                      Text(
                        text == null
                            ? 'Versículo no disponible'
                            : maskedVerse(text, reveal ? 0 : level),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: 'Literata',
                          fontSize: 21,
                          height: 1.6,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              LinearProgressIndicator(value: level / 4),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: text == null
                    ? null
                    : () => setState(() {
                        if (level == 4) {
                          level = 0;
                        } else {
                          level++;
                        }
                        reveal = false;
                      }),
                child: Text(
                  level == 4 ? 'Volver a practicar' : 'Ocultar más palabras',
                ),
              ),
              if (level > 0)
                TextButton(
                  onPressed: () => setState(() => reveal = !reveal),
                  child: Text(reveal ? 'Seguir practicando' : 'Ver respuesta'),
                ),
              if (cards.length > 1)
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    OutlinedButton(
                      onPressed: () => move((i - 1) % cards.length),
                      child: const Text('Anterior'),
                    ),
                    OutlinedButton(
                      onPressed: () => move((i + 1) % cards.length),
                      child: const Text('Siguiente'),
                    ),
                  ],
                ),
              TextButton(
                onPressed: () async {
                  if (await saveStudyChange(
                        context,
                        () => study.setMemory([ref], false),
                      ) &&
                      mounted) {
                    move(i);
                  }
                },
                child: const Text('Quitar del repaso'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

Future<BibleReference?> chooseSource(
  BuildContext context,
  List<BibleReference> refs,
) async {
  if (refs.length == 1) return refs.first;
  return showDialog<BibleReference>(
    context: context,
    builder: (d) => SimpleDialog(
      title: const Text('Elige un versículo'),
      children: [
        for (final ref in refs)
          ListTile(title: Text(ref.label), onTap: () => Navigator.pop(d, ref)),
      ],
    ),
  );
}

Future<void> editTags(BuildContext context, List<BibleReference> refs) async {
  final ref = await chooseSource(context, refs);
  if (!context.mounted || ref == null) return;
  final study = context.read<StudyController>();
  final tags = {...study.annotationFor(ref).tags};
  final known = study.data.annotations.values.expand((a) => a.tags).toSet();
  var value = '';
  final result = await showDialog<bool>(
    context: context,
    builder: (d) => StatefulBuilder(
      builder: (d, update) => AlertDialog(
        title: Text('Etiquetas · ${ref.label}'),
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              decoration: const InputDecoration(
                labelText: 'Nuevas etiquetas',
                helperText: 'Sepáralas con comas',
              ),
              onChanged: (v) => value = v,
            ),
            Wrap(
              spacing: 6,
              children: [
                for (final tag in known)
                  FilterChip(
                    label: Text(tag),
                    selected: tags.contains(tag),
                    onSelected: (on) => update(() {
                      if (on) {
                        tags.add(tag);
                      } else {
                        tags.remove(tag);
                      }
                    }),
                  ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(d, true),
            child: const Text('Guardar'),
          ),
        ],
      ),
    ),
  );
  if (result != true || !context.mounted) return;
  for (final name
      in value.split(',').map((v) => v.trim()).where((v) => v.isNotEmpty)) {
    tags.add(
      known.where((t) => t.toLowerCase() == name.toLowerCase()).firstOrNull ??
          name,
    );
    known.addAll(tags);
  }
  await saveStudyChange(context, () => study.setTags(ref, tags));
}

Future<void> crossReferences(
  BuildContext context,
  List<BibleReference> refs, {
  bool fromSheet = true,
}) async {
  final ref = await chooseSource(context, refs);
  if (ref == null || !context.mounted) return;
  final target = await showDialog<BibleReference>(
    context: context,
    builder: (d) {
      final study = d.watch<StudyController>();
      final groups = study.annotationFor(ref).groups;
      return SimpleDialog(
        title: Text('Referencias · ${ref.label}'),
        children: [
          ListTile(
            leading: const Icon(Icons.add_link),
            title: const Text('Vincular pasaje'),
            onTap: () async {
              final selected = await showStudyPicker(
                d,
                initial: const [],
                versesOnly: true,
                existing: {ref},
                limit: 1 + NotebookEntry.maxPassages,
              );
              if (selected != null && d.mounted) {
                await editGroup(d, initial: {ref, ...selected});
              }
            },
          ),
          for (final group in groups) ...[
            const Divider(),
            ListTile(
              title: Text(
                group.title,
                style: Theme.of(d).textTheme.titleMedium,
              ),
              trailing: IconButton(
                tooltip: 'Editar ${group.title}',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => editGroup(d, group: group),
              ),
            ),
            for (final link in group.verses.where((v) => v != ref))
              ListTile(
                title: Text(link.label),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.pop(d, link),
              ),
          ],
          TextButton(
            onPressed: () => Navigator.pop(d),
            child: const Text('Cerrar'),
          ),
        ],
      );
    },
  );
  if (target == null || !context.mounted) return;
  final reading = context.read<ReadingController>();
  if (fromSheet) Navigator.pop(context);
  reading.openReference(target);
}
