import 'dart:convert';

import 'package:biblia/data/models/favorite_passage.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FavoritesRepository {
  FavoritesRepository(this._preferences);

  final SharedPreferences _preferences;

  static const String _key = 'favorites.verses.v1';
  static const String _categoriesKey = 'favorites.categories.v1';

  List<String> loadCategories() =>
      _preferences.getStringList(_categoriesKey) ?? <String>[];

  Future<void> saveCategories(List<String> categories) async {
    if (!await _preferences.setStringList(_categoriesKey, categories)) {
      throw StateError('No se pudieron guardar las categorías.');
    }
  }

  List<FavoritePassage> load() {
    final String? raw = _preferences.getString(_key);
    if (raw == null || raw.isEmpty) return <FavoritePassage>[];

    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! List) return <FavoritePassage>[];
      final List<FavoritePassage> favorites = <FavoritePassage>[];
      for (final Object? item in decoded) {
        if (item is! Map) continue;
        try {
          favorites.add(
            FavoritePassage.fromJson(Map<String, Object?>.from(item)),
          );
        } on FormatException catch (error) {
          debugPrint('Favorito descartado: ${error.message}');
        }
      }
      favorites.sort(
        (FavoritePassage a, FavoritePassage b) =>
            b.createdAt.compareTo(a.createdAt),
      );
      return favorites;
    } on FormatException catch (error) {
      debugPrint('No se pudieron leer los favoritos: ${error.message}');
      return <FavoritePassage>[];
    }
  }

  Future<void> save(List<FavoritePassage> favorites) async {
    final String encoded = jsonEncode(
      favorites.map((FavoritePassage favorite) => favorite.toJson()).toList(),
    );
    if (!await _preferences.setString(_key, encoded)) {
      throw StateError('No se pudieron guardar los favoritos.');
    }
  }
}
