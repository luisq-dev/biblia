import 'package:biblia/core/constants/bible_catalog.dart';
import 'package:biblia/data/models/bible_reference.dart';
import 'package:biblia/data/models/favorite_passage.dart';
import 'package:biblia/data/search/bible_search_engine.dart';
import 'package:biblia/state/bible_library.dart';
import 'package:biblia/state/favorites_controller.dart';
import 'package:biblia/theme/app_theme.dart';
import 'package:biblia/ui/common/state_views.dart';
import 'package:biblia/ui/favorites/category_picker.dart';
import 'package:biblia/ui/settings/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key, required this.onOpenReference});

  final ValueChanged<BibleReference> onOpenReference;

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  // Null selects all favorites. The empty string selects uncategorized verses.
  String? _selectedCategory;
  final ScrollController _categoryScroll = ScrollController();
  bool _searching = false;
  String _query = '';
  bool _biblicalOrder = false;

  @override
  void dispose() {
    _categoryScroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final FavoritesController favorites = context.watch<FavoritesController>();
    final BibleLibrary library = context.watch<BibleLibrary>();
    final ColorScheme scheme = Theme.of(context).colorScheme;

    final categories = favorites.categories;
    final selected =
        _selectedCategory == '' || categories.contains(_selectedCategory)
        ? _selectedCategory
        : null;
    final terms = normalizeSearchText(_query.trim()).split(RegExp(r'\s+'));
    final visible = favorites.favorites.where((favorite) {
      if (selected != null && (favorite.category ?? '') != selected) {
        return false;
      }
      if (_query.trim().isEmpty) return true;
      final abbreviation = BibleCatalog.displayAbbreviation(favorite.bookId);
      final shortReference =
          '$abbreviation ${favorite.chapter}'
          '${favorite.verse == null ? '' : ':${favorite.verse}'}';
      final haystack = normalizeSearchText(
        '${favorite.label} $shortReference ${favorite.category ?? 'Sin categoría'} ${favorite.text}',
      );
      return terms.every(haystack.contains);
    }).toList();
    if (_biblicalOrder) {
      visible.sort((a, b) {
        final books = BibleCatalog.indexOf(a.bookId)
            .compareTo(BibleCatalog.indexOf(b.bookId));
        if (books != 0) return books;
        final chapters = a.chapter.compareTo(b.chapter);
        return chapters != 0
            ? chapters
            : (a.verse ?? 0).compareTo(b.verse ?? 0);
      });
    }

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Abrir menú',
          onPressed: () => Scaffold.of(context).openDrawer(),
          icon: const Icon(Icons.menu_rounded),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Text('Favoritos'),
            if (favorites.count > 0)
              Text(
                favorites.countLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
          ],
        ),
        actions: <Widget>[
          IconButton(
            tooltip: _searching
                ? 'Cerrar búsqueda de favoritos'
                : 'Buscar favoritos',
            icon: Icon(_searching ? Icons.close_rounded : Icons.search_rounded),
            onPressed: () => setState(() {
              _searching = !_searching;
              if (!_searching) _query = '';
            }),
          ),
          PopupMenuButton<_FavoritesAction>(
            tooltip: 'Más acciones',
            icon: const Icon(Icons.more_vert_rounded),
            onSelected: (_FavoritesAction action) {
              switch (action) {
                case _FavoritesAction.order:
                  _orderCategories(favorites);
                case _FavoritesAction.clear:
                  _confirmClear(context, favorites);
                case _FavoritesAction.recent:
                case _FavoritesAction.canonical:
                  setState(
                    () => _biblicalOrder = action == _FavoritesAction.canonical,
                  );
              }
            },
            itemBuilder: (BuildContext context) =>
                <PopupMenuEntry<_FavoritesAction>>[
                  const PopupMenuItem<_FavoritesAction>(
                    value: _FavoritesAction.order,
                    child: Text('Ordenar categorías'),
                  ),
                  if (favorites.count > 0)
                    const PopupMenuItem<_FavoritesAction>(
                      value: _FavoritesAction.clear,
                      child: Row(
                        children: <Widget>[
                          Icon(Icons.delete_sweep_outlined),
                          SizedBox(width: 12),
                          Flexible(child: Text('Vaciar favoritos')),
                        ],
                      ),
                    ),
                  CheckedPopupMenuItem(
                    value: _FavoritesAction.recent,
                    checked: !_biblicalOrder,
                    child: const Text('Más recientes'),
                  ),
                  CheckedPopupMenuItem(
                    value: _FavoritesAction.canonical,
                    checked: _biblicalOrder,
                    child: const Text('Orden bíblico'),
                  ),
                ],
          ),
          IconButton(
            tooltip: 'Ajustes',
            onPressed: () => _openSettings(context),
            icon: const Icon(Icons.settings_outlined),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_searching)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: TextField(
                autofocus: true,
                onChanged: (value) => setState(() => _query = value),
                textInputAction: TextInputAction.search,
                decoration: const InputDecoration(
                  labelText: 'Buscar por texto, referencia o categoría',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
            ),
          Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  controller: _categoryScroll,
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.only(left: 16, right: 8),
                  child: Row(
                    spacing: 8,
                    children: [
                      for (final category in <String?>[null, ...categories, ''])
                        ChoiceChip(
                          label: Text(
                            category == null
                                ? 'Todos'
                                : category.isEmpty
                                ? 'Sin categoría'
                                : category,
                          ),
                          selected: selected == category,
                          onSelected: (_) =>
                              setState(() => _selectedCategory = category),
                        ),
                    ],
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Nueva categoría',
                onPressed: () => _createCategory(favorites),
                icon: const Icon(Icons.create_new_folder_outlined),
              ),
              const SizedBox(width: 8),
            ],
          ),
          if (!library.hasData && !favorites.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
              child: _OfflineNotice(
                onOpenSettings: () => _openSettings(context),
              ),
            ),
          Expanded(
            child: visible.isEmpty
                ? AppEmptyState(
                    icon: Icons.bookmark_border_rounded,
                    title: _query.trim().isNotEmpty
                        ? 'No hay favoritos que coincidan'
                        : selected == null
                        ? 'Aún no tienes favoritos'
                        : 'No hay favoritos en esta categoría',
                    message: _query.trim().isNotEmpty
                        ? 'Prueba con otra búsqueda o cambia de categoría.'
                        : selected == null
                        ? 'Selecciona versículos y abre «Acciones» → «Guardar» '
                              'para conservarlos aquí.'
                        : 'Abre «Todos» y usa «Mover a categoría» en un favorito.',
                  )
                : ListView.separated(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      10,
                      16,
                      28 + MediaQuery.paddingOf(context).bottom,
                    ),
                    itemCount: visible.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final favorite = visible[index];
                      return _FavoriteCard(
                        key: ValueKey<String>(favorite.id),
                        favorite: favorite,
                        onTap: () => widget.onOpenReference(favorite.reference),
                        onMove: () => _moveFavorite(favorites, favorite),
                        onRemove: () =>
                            _removeWithUndo(context, favorites, favorite),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _orderCategories(FavoritesController favorites) async {
    final draft = favorites.categories.toList();
    final order = await showDialog<List<String>>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Ordenar categorías'),
        content: SizedBox(
          width: 320,
          height: MediaQuery.sizeOf(dialogContext).height * .4,
          child: StatefulBuilder(
            builder: (context, update) => ReorderableListView.builder(
              itemCount: draft.length,
              buildDefaultDragHandles: false,
              onReorderItem: (oldIndex, newIndex) => update(
                () => draft.insert(newIndex, draft.removeAt(oldIndex)),
              ),
              itemBuilder: (context, index) => ListTile(
                key: ValueKey(draft[index]),
                title: Text(draft[index]),
                trailing: ReorderableDragStartListener(
                  index: index,
                  child: const Padding(
                    padding: EdgeInsets.all(8),
                    child: Icon(Icons.drag_handle_rounded),
                  ),
                ),
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(draft),
            child: const Text('Guardar orden'),
          ),
        ],
      ),
    );
    if (order == null || !mounted) return;
    try {
      await favorites.reorderCategories(order);
    } on Object {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo guardar el orden.')),
      );
    }
  }

  Future<void> _createCategory(FavoritesController favorites) async {
    final form = GlobalKey<FormState>();
    var name = '';
    final category = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        void submit() {
          if (form.currentState!.validate()) {
            Navigator.of(dialogContext).pop(name.trim());
          }
        }

        return AlertDialog(
          title: const Text('Nueva categoría'),
          content: Form(
            key: form,
            child: TextFormField(
              autofocus: true,
              decoration: const InputDecoration(labelText: 'Nombre'),
              maxLength: FavoritesController.maxCategoryLength,
              textCapitalization: TextCapitalization.sentences,
              validator: (value) => favorites.categoryNameError(value ?? ''),
              onChanged: (value) => name = value,
              onFieldSubmitted: (_) => submit(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancelar'),
            ),
            FilledButton(onPressed: submit, child: const Text('Crear')),
          ],
        );
      },
    );
    if (category == null || !mounted) return;
    try {
      await favorites.createCategory(category);
      if (!mounted) return;
      setState(() => _selectedCategory = category);
      if (_categoryScroll.hasClients) {
        _categoryScroll.jumpTo(0);
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Categoría «$category» creada')));
    } on Object {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo crear la categoría.')),
      );
    }
  }

  Future<void> _moveFavorite(
    FavoritesController favorites,
    FavoritePassage favorite,
  ) async {
    final category = await showFavoriteCategoryPicker(
      context,
      title: 'Mover a categoría',
      categories: favorites.categories,
      current: favorite.category ?? '',
    );
    if (category == null || !mounted) return;
    try {
      await favorites.moveToCategory(
        favorite.reference,
        category.isEmpty ? null : category,
      );
    } on Object {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo mover el favorito.')),
      );
    }
  }

  Future<void> _removeWithUndo(
    BuildContext context,
    FavoritesController favorites,
    FavoritePassage favorite,
  ) async {
    await favorites.remove(favorite.reference);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${favorite.label} eliminado de favoritos'),
        action: SnackBarAction(
          label: 'Deshacer',
          onPressed: () => favorites.add(favorite),
        ),
      ),
    );
  }

  Future<void> _confirmClear(
    BuildContext context,
    FavoritesController favorites,
  ) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('¿Vaciar favoritos?'),
          content: const Text(
            'Se eliminarán los capítulos y versículos guardados en este dispositivo. '
            'Esta acción no se puede deshacer.',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Vaciar'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await favorites.clear();
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Favoritos eliminados')));
      }
    }
  }

  void _openSettings(BuildContext context) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen()));
  }
}

enum _FavoritesAction { order, clear, recent, canonical }

class _FavoriteCard extends StatelessWidget {
  const _FavoriteCard({
    super.key,
    required this.favorite,
    required this.onTap,
    required this.onRemove,
    required this.onMove,
  });

  final FavoritePassage favorite;
  final VoidCallback onTap;
  final VoidCallback onRemove;
  final VoidCallback onMove;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Dismissible(
      key: ValueKey<String>('dismiss-${favorite.id}'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onRemove(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        decoration: BoxDecoration(
          color: scheme.errorContainer,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Icon(
          Icons.delete_outline_rounded,
          color: scheme.onErrorContainer,
        ),
      ),
      child: Material(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 8, 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        favorite.label,
                        style: Theme.of(context).textTheme.labelLarge
                            ?.copyWith(color: scheme.primary),
                      ),
                      if (!favorite.reference.isVerse)
                        Text(
                          'Capítulo completo',
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                      if (favorite.category case final category?)
                        Text(
                          category,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      const SizedBox(height: 8),
                      Text(
                        favorite.text,
                        maxLines: 5,
                        overflow: TextOverflow.ellipsis,
                        style: ReadingTypography.body(context, 17),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Mover a categoría',
                  onPressed: onMove,
                  icon: const Icon(Icons.drive_file_move_outline, size: 20),
                  color: scheme.onSurfaceVariant,
                ),
                IconButton(
                  tooltip: 'Quitar de favoritos',
                  onPressed: onRemove,
                  icon: const Icon(Icons.bookmark_remove_outlined, size: 20),
                  color: scheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OfflineNotice extends StatelessWidget {
  const _OfflineNotice({required this.onOpenSettings});

  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            Icons.info_outline_rounded,
            size: 20,
            color: scheme.onSecondaryContainer,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'El texto bíblico no está instalado. Tus favoritos guardados '
              'siguen visibles.',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: scheme.onSecondaryContainer, height: 1.4),
            ),
          ),
          IconButton(
            tooltip: 'Ajustes',
            onPressed: onOpenSettings,
            icon: const Icon(Icons.settings_outlined, size: 20),
            color: scheme.onSecondaryContainer,
          ),
        ],
      ),
    );
  }
}
