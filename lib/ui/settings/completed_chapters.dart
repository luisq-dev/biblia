import 'package:biblia/core/constants/bible_catalog.dart';
import 'package:biblia/data/models/bible_reference.dart';
import 'package:biblia/data/models/passage_group.dart';
import 'package:biblia/data/search/bible_search_engine.dart';
import 'package:biblia/state/history_controller.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class CompletedChapters extends StatefulWidget {
  const CompletedChapters({super.key});
  @override
  State<CompletedChapters> createState() => _CompletedChaptersState();
}

class _CompletedChaptersState extends State<CompletedChapters> {
  final _search = TextEditingController();
  final _expanded = <String>{};
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final history = context.watch<HistoryController>();
    final all = history.completedChapters;
    final query = normalizeSearchText(_search.text.trim());
    final byBook = <String, List<BibleReference>>{};
    for (final ref in all) {
      (byBook[ref.bookId] ??= []).add(ref);
    }
    final colors = Theme.of(context).colorScheme;
    final slivers = <Widget>[];
    for (final entry in byBook.entries) {
      final id = entry.key;
      final book = BibleCatalog.byId(id)!;
      final name = normalizeSearchText(book.name);
      final matches =
          query.isEmpty ||
              name.contains(query) ||
              normalizeSearchText(book.abbreviation).contains(query)
          ? entry.value
          : entry.value
                .where(
                  (r) =>
                      r.chapter.toString() == query ||
                      '$name ${r.chapter}' == query,
                )
                .toList();
      if (matches.isEmpty) continue;
      final expanded =
          _expanded.contains(id) ||
          byBook.length == 1 ||
          query.isNotEmpty && matches.length == 1;
      final canToggle =
          byBook.length > 1 && !(query.isNotEmpty && matches.length == 1);
      slivers.add(
        SliverToBoxAdapter(
          child: ListTile(
            title: Text(book.name),
            subtitle: Text(
              formatNumbers(matches.map((r) => r.chapter)),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            leading: Icon(
              entry.value.length == book.chapterCount
                  ? Icons.check_circle_rounded
                  : Icons.menu_book_outlined,
              color: colors.primary,
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('${entry.value.length}/${book.chapterCount}'),
                if (canToggle)
                  Icon(expanded ? Icons.expand_less : Icons.expand_more),
              ],
            ),
            onTap: !canToggle
                ? null
                : () => setState(() {
                    if (!_expanded.remove(id)) _expanded.add(id);
                  }),
          ),
        ),
      );
      if (expanded) {
        slivers.add(
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
            sliver: SliverLayoutBuilder(
              builder: (context, constraints) {
                final minWidth =
                    60 + MediaQuery.textScalerOf(context).scale(30);
                return SliverGrid.builder(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount:
                        ((constraints.crossAxisExtent + 8) / (minWidth + 8))
                            .floor()
                            .clamp(1, 8),
                    mainAxisExtent: 48,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                  ),
                  itemCount: matches.length,
                  itemBuilder: (_, i) {
                    final ref = matches[i];
                    return Material(
                      color: colors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: Text(
                              '${ref.chapter}',
                              semanticsLabel: ref.chapterLabel,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Marcar como no leído',
                            icon: const Icon(Icons.close_rounded, size: 17),
                            onPressed: () => history.toggleCompleted(ref),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        );
      }
      slivers.add(
        const SliverToBoxAdapter(child: Divider(indent: 16, endIndent: 16)),
      );
    }
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: FractionallySizedBox(
        heightFactor: 0.9,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(14),
              child: Text(
                'Capítulos leídos · ${all.length}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            if (all.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Buscar libro o capítulo',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Borrar filtro',
                            onPressed: () => setState(_search.clear),
                            icon: const Icon(Icons.close_rounded),
                          ),
                  ),
                ),
              ),
            Expanded(
              child: slivers.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          all.isEmpty
                              ? 'Marca los capítulos desde la lectura para ver tu progreso aquí.'
                              : 'No hay capítulos leídos que coincidan.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : CustomScrollView(
                      key: ValueKey(query),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      slivers: slivers,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
