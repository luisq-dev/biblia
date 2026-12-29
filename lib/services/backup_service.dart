import 'package:biblia/data/models/user_backup.dart';
import 'package:biblia/state/favorites_controller.dart';
import 'package:biblia/state/history_controller.dart';
import 'package:biblia/state/reading_controller.dart';
import 'package:biblia/state/settings_controller.dart';
import 'package:biblia/state/study_controller.dart';

class BackupService {
  const BackupService({
    required this.settings,
    required this.favorites,
    required this.history,
    required this.reading,
    required this.study,
  });
  final SettingsController settings;
  final FavoritesController favorites;
  final HistoryController history;
  final ReadingController reading;
  final StudyController study;

  UserBackup snapshot() => UserBackup(
    settings: BackupSettings(
      themeMode: settings.themeMode,
      amoled: settings.amoled,
      palette: settings.colorPalette,
      font: settings.readingFont,
      fontSize: settings.readingFontSize,
      spacing: settings.readingSpacing,
    ),
    favorites: favorites.favorites,
    favoriteCategories: favorites.categories,
    history: history.recentChapters,
    progress: history.progress,
    study: study.data,
  );

  Future<void> restore(UserBackup backup) async {
    final previous = snapshot();
    try {
      await _apply(backup);
    } on Object {
      await _apply(previous);
      rethrow;
    }
    reading.restoreSavedPosition();
  }

  Future<void> _apply(UserBackup backup) async {
    await favorites.restore(
      backup.favorites,
      categoryOrder: backup.favoriteCategories,
    );
    await settings.setAmoled(backup.settings.amoled);
    await settings.setThemeMode(backup.settings.themeMode);
    await settings.setColorPalette(backup.settings.palette);
    await settings.setReadingFont(backup.settings.font);
    await settings.setReadingFontSize(backup.settings.fontSize);
    await settings.setReadingSpacing(backup.settings.spacing);
    await history.restore(recent: backup.history, progress: backup.progress);
    await study.restore(backup.study);
  }
}
