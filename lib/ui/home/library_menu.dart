import 'package:biblia/ui/study/links_screen.dart';
import 'package:biblia/ui/study/practice.dart';

import 'dart:math';

import 'package:biblia/data/models/bible_content.dart';
import 'package:biblia/data/models/bible_dataset.dart';
import 'package:biblia/data/models/bible_reference.dart';
import 'package:biblia/state/history_controller.dart';
import 'package:biblia/state/reading_controller.dart';
import 'package:biblia/ui/reading/passage_picker_sheet.dart';
import 'package:biblia/ui/settings/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

class LibraryMenu extends StatelessWidget {
  const LibraryMenu({
    super.key,
    required this.dictionary,
    required this.focus,
    required this.open,
  });
  final VoidCallback focus, dictionary;
  final ValueChanged<BibleReference> open;

  BibleReference _randomVerse(BibleDataset data) {
    var target = Random().nextInt(data.availableVerseCount);
    for (final book in data.books) {
      for (final chapter in book.chapters) {
        if (target < chapter.verseCount) {
          return chapter.reference(chapter.verses[target].number);
        }
        target -= chapter.verseCount;
      }
    }
    throw StateError('No se encontró el versículo en el texto local.');
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final reading = context.watch<ReadingController>();
    final history = context.watch<HistoryController>();
    final current = reading.reference;
    final chapter = reading.currentChapter;
    final data = reading.dataset;
    final chapters = current == null
        ? const <BibleChapter>[]
        : data?.bookContent(current.bookId)?.chapters ?? const <BibleChapter>[];
    final pending = chapters
        .where((c) => !history.isCompleted(c.reference()))
        .toList();
    final next =
        pending.where((c) => c.number > (current?.chapter ?? 0)).firstOrNull ??
        pending.where((c) => c.number != current?.chapter).firstOrNull;
    final opened = history.recentChapters
        .where((r) => data?.contains(r) == true)
        .take(5);
    final recent = history.recentlyCompleted
        .where((r) => data?.contains(r) == true)
        .take(5);
    final done = chapters.length - pending.length;
    void close() => Scaffold.of(context).closeDrawer();
    Widget item(
      IconData icon,
      String title,
      VoidCallback action, {
      bool primary = false,
    }) => ListTile(
      shape: const StadiumBorder(),
      selected: primary,
      selectedTileColor: colors.onSurface,
      selectedColor: colors.surface,
      leading: Icon(icon, size: 21),
      title: Text(title),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      onTap: () {
        close();
        action();
      },
    );
    Widget recentList(
      String title,
      IconData icon,
      Iterable<BibleReference> refs,
      String empty,
    ) => Column(
      key: ValueKey(title),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: Semantics(
            header: true,
            child: Text(title, style: Theme.of(context).textTheme.titleSmall),
          ),
        ),
        if (refs.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Text(empty, style: Theme.of(context).textTheme.bodySmall),
          ),
        for (final ref in refs) item(icon, ref.chapterLabel, () => open(ref)),
      ],
    );
    const divider = Divider(height: 26, indent: 12, endIndent: 12);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 0, 12),
        child: Drawer(
          width: 316,
          elevation: 0,
          backgroundColor: colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(34),
            side: BorderSide(color: colors.surfaceContainerLowest),
          ),
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
            children: [
              Row(
                children: [
                  const SizedBox(width: 14),
                  const Icon(Icons.menu_book_outlined),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Herramientas',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Cerrar menú',
                    onPressed: close,
                    icon: const Icon(Icons.close_rounded, size: 20),
                  ),
                ],
              ),
              divider,
              if (current != null && chapter != null && data != null) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        current.chapterLabel,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '$done de ${chapters.length} capítulos leídos',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 10),
                      LinearProgressIndicator(
                        value: done / chapters.length,
                        borderRadius: BorderRadius.circular(4),
                        backgroundColor: colors.outlineVariant,
                      ),
                    ],
                  ),
                ),
                item(
                  Icons.fullscreen_rounded,
                  'Modo lectura',
                  focus,
                  primary: true,
                ),
                item(Icons.manage_search_outlined, 'Ir a un pasaje', () async {
                  final result = await showPassagePicker(
                    context,
                    reading: reading,
                  );
                  if (result != null) open(result);
                }),
                if (next != null)
                  item(
                    Icons.skip_next_outlined,
                    'Siguiente pendiente',
                    () => open(next.reference()),
                  ),
                item(
                  Icons.shuffle_rounded,
                  'Versículo al azar',
                  () => open(_randomVerse(data)),
                ),
                item(Icons.abc_rounded, 'Diccionario', dictionary),
                item(
                  Icons.style_outlined,
                  'Memorizar',
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const PracticeScreen()),
                  ),
                ),
                item(
                  Icons.link_rounded,
                  'Vínculos',
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => LinksScreen(open: open)),
                  ),
                ),
                item(Icons.copy_outlined, 'Copiar capítulo', () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final text = [
                    current.chapterLabel,
                    for (final verse in chapter.verses)
                      '${verse.number} ${verse.text}',
                  ].join('\n');
                  try {
                    await Clipboard.setData(ClipboardData(text: text));
                    if (messenger.mounted) {
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text('${current.chapterLabel} copiado'),
                        ),
                      );
                    }
                  } on PlatformException catch (error) {
                    if (messenger.mounted) {
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(
                            'No se pudo copiar el capítulo: ${error.code}',
                          ),
                        ),
                      );
                    }
                  }
                }),
              ],
              divider,
              item(
                Icons.settings_outlined,
                'Ajustes',
                () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const SettingsScreen(),
                  ),
                ),
              ),
              divider,
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  'Lecturas recientes',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              recentList(
                'Leídos',
                Icons.task_alt_rounded,
                recent,
                'Aún no has marcado capítulos como leídos.',
              ),
              recentList(
                'Abiertos',
                Icons.history_rounded,
                opened,
                'Elige un pasaje para iniciar el historial.',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
