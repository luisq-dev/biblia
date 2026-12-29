import 'dart:collection';

import 'package:biblia/data/favorites_repository.dart';
import 'package:biblia/data/models/bible_content.dart';
import 'package:biblia/data/models/bible_reference.dart';
import 'package:biblia/data/models/favorite_passage.dart';
import 'package:flutter/foundation.dart';

class FavoritesController extends ChangeNotifier {
  FavoritesController(this._repository)
    : _favorites = _repository.load().toList(),
      _categories = _completeCategoryOrder(_repository.loadCategories());

  final FavoritesRepository _repository;
  final List<FavoritePassage> _favorites;
  List<String> _categories;

  static const List<String> _defaultCategories = ['Fe', 'Oración', 'Esperanza'];
  static const int maxCategoryLength = 40;

  List<String> get customCategories =>
      categories.where((name) => !_defaultCategories.contains(name)).toList();

  List<String> get categories => List.unmodifiable(_categories);

  static List<String> _completeCategoryOrder(List<String> saved) => {
    for (final name in _defaultCategories)
      if (!saved.contains(name)) name,
    ...saved,
  }.toList();

  Future<void> reorderCategories(List<String> order) async {
    if (order.length != _categories.length ||
        order.toSet().length != order.length ||
        !order.every(_categories.contains)) {
      throw ArgumentError('El orden debe incluir todas las categorías.');
    }
    await _saveCategoryOrder(order);
  }

  Future<void> _saveCategoryOrder(List<String> order) async {
    final previous = _categories;
    _categories = List.of(order);
    final pending = _categories;
    try {
      await _repository.saveCategories(pending);
    } catch (_) {
      if (identical(_categories, pending)) _categories = previous;
      notifyListeners();
      rethrow;
    }
    notifyListeners();
  }

  String? categoryNameError(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'Escribe un nombre.';
    if (trimmed.length > maxCategoryLength) {
      return 'Usa como máximo $maxCategoryLength caracteres.';
    }
    final normalized = trimmed.toLowerCase();
    if ([
      'todos',
      'sin categoría',
      ...categories.map((name) => name.toLowerCase()),
    ].contains(normalized)) {
      return 'Ya existe una categoría con ese nombre.';
    }
    return null;
  }

  Future<void> createCategory(String name) async {
    final error = categoryNameError(name);
    if (error != null) throw ArgumentError(error);
    await _saveCategoryOrder([name.trim(), ..._categories]);
  }

  Future<void> saveVerses({
    required BibleReference chapter,
    required Iterable<Verse> verses,
    required String? category,
    bool wholeChapter = false,
  }) async {
    if (category != null && !_categories.contains(category)) {
      throw ArgumentError.value(category, 'category');
    }
    final previous = List<FavoritePassage>.of(_favorites);
    final updated = {for (final item in previous) item.reference: item};
    final savedAt = DateTime.now();
    void savePassage(BibleReference reference, String text, DateTime date) {
      final existing = updated[reference];
      updated[reference] =
          existing?.inCategory(category) ??
          FavoritePassage(
            bookId: reference.bookId,
            chapter: reference.chapter,
            verse: reference.verse,
            text: text,
            createdAt: date,
            category: category,
          );
    }

    if (wholeChapter) {
      savePassage(
        chapter.chapterReference(),
        verses.map((verse) => '${verse.number} ${verse.text}').join('\n'),
        savedAt,
      );
    } else {
      var position = 0;
      for (final verse in verses) {
        savePassage(
          chapter.withVerse(verse.number),
          verse.text,
          savedAt.subtract(Duration(microseconds: position++)),
        );
      }
    }
    final saved = updated.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    _favorites
      ..clear()
      ..addAll(saved);
    try {
      await _repository.save(saved);
    } catch (_) {
      if (_favorites.length == saved.length &&
          Iterable<int>.generate(saved.length)
              .every((index) => identical(_favorites[index], saved[index]))) {
        _favorites
          ..clear()
          ..addAll(previous);
      }
      rethrow;
    } finally {
      notifyListeners();
    }
  }

  Future<void> moveToCategory(
    BibleReference reference,
    String? category,
  ) async {
    if (category != null && !categories.contains(category)) {
      throw ArgumentError.value(category, 'category');
    }
    final index = _favorites.indexWhere((item) => item.reference == reference);
    if (index < 0 || _favorites[index].category == category) return;
    final previous = _favorites[index];
    final moved = previous.inCategory(category);
    _favorites[index] = moved;
    notifyListeners();
    try {
      await _persist();
    } catch (_) {
      final currentIndex = _favorites.indexWhere(
        (item) => identical(item, moved),
      );
      if (currentIndex >= 0) {
        _favorites[currentIndex] = previous;
        notifyListeners();
      }
      rethrow;
    }
  }

  late final List<FavoritePassage> _view =
      UnmodifiableListView<FavoritePassage>(_favorites);

  List<FavoritePassage> get favorites => _view;

  bool get isEmpty => _favorites.isEmpty;

  int get count => _favorites.length;

  String get countLabel {
    final chapters = _favorites.where((item) => !item.reference.isVerse).length;
    final verses = count - chapters;
    final parts = [
      if (verses > 0 || chapters == 0)
        verses == 1 ? '1 versículo guardado' : '$verses versículos guardados',
      if (chapters > 0)
        chapters == 1 ? '1 capítulo guardado' : '$chapters capítulos guardados',
    ];
    return parts.join(' · ');
  }

  Set<BibleReference>? _references;

  @override
  void notifyListeners() {
    _references = null;
    super.notifyListeners();
  }

  bool isFavorite(BibleReference reference) => (_references ??= {
    for (final favorite in _favorites) favorite.reference,
  }).contains(reference);

  FavoritePassage? favoriteFor(BibleReference reference) {
    for (final FavoritePassage favorite in _favorites) {
      if (favorite.reference == reference) return favorite;
    }
    return null;
  }

  /// Devuelve `true` si el versículo quedó guardado.
  Future<bool> toggle({
    required BibleReference reference,
    required String text,
  }) async {
    final int? verseNumber = reference.verse;
    if (verseNumber == null) {
      throw ArgumentError('Solo se pueden guardar versículos completos.');
    }

    final int existingIndex = _favorites.indexWhere(
      (FavoritePassage favorite) => favorite.reference == reference,
    );
    if (existingIndex >= 0) {
      _favorites.removeAt(existingIndex);
      notifyListeners();
      await _persist();
      return false;
    }

    _favorites.insert(
      0,
      FavoritePassage(
        bookId: reference.bookId,
        chapter: reference.chapter,
        verse: verseNumber,
        text: text,
        createdAt: DateTime.now(),
      ),
    );
    notifyListeners();
    await _persist();
    return true;
  }

  Future<void> add(FavoritePassage favorite) async {
    final int existingIndex = _favorites.indexWhere(
      (FavoritePassage item) => item.reference == favorite.reference,
    );
    if (existingIndex >= 0) {
      _favorites[existingIndex] = favorite;
    } else {
      _favorites.insert(0, favorite);
    }
    _sort();
    notifyListeners();
    await _persist();
  }

  Future<void> remove(BibleReference reference) async {
    final int removed = _favorites.length;
    _favorites.removeWhere(
      (FavoritePassage favorite) => favorite.reference == reference,
    );
    if (_favorites.length == removed) return;
    notifyListeners();
    await _persist();
  }

  Future<void> restore(
    List<FavoritePassage> favorites, {
    List<String> categoryOrder = const [],
  }) async {
    final order = _completeCategoryOrder(categoryOrder);
    await _repository.save(favorites);
    await _repository.saveCategories(order);
    _categories = order;
    _favorites
      ..clear()
      ..addAll(favorites);
    _sort();
    notifyListeners();
  }

  Future<void> clear() async {
    if (_favorites.isEmpty) return;
    _favorites.clear();
    notifyListeners();
    await _persist();
  }

  void _sort() {
    _favorites.sort(
      (FavoritePassage a, FavoritePassage b) =>
          b.createdAt.compareTo(a.createdAt),
    );
  }

  Future<void> _persist() => _repository.save(_favorites);
}
