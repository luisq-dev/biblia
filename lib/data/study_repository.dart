import 'dart:convert';

import 'package:biblia/data/models/study_data.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StudyRepository {
  const StudyRepository(this._preferences);

  final SharedPreferences _preferences;
  static const _key = 'study.data.v1';

  StudyData load() {
    final raw = _preferences.getString(_key);
    if (raw != null) {
      try {
        return StudyData.fromJson(jsonDecode(raw));
      } on FormatException catch (error) {
        debugPrint(
          'No se pudieron leer los datos de estudio: ${error.message}',
        );
      }
    }
    return const StudyData.empty();
  }

  Future<void> save(StudyData data) async {
    if (!await _preferences.setString(_key, jsonEncode(data.toJson()))) {
      throw StateError('No se pudieron guardar los datos de estudio.');
    }
  }
}
