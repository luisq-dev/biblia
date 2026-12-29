import 'dart:async';

import 'package:biblia/app.dart';
import 'package:biblia/data/bible_repository.dart';
import 'package:biblia/data/favorites_repository.dart';
import 'package:biblia/data/history_repository.dart';
import 'package:biblia/data/local_bible_repository.dart';
import 'package:biblia/data/preferences_repository.dart';
import 'package:biblia/data/study_repository.dart';
import 'package:biblia/state/bible_library.dart';
import 'package:biblia/state/bible_search_controller.dart';
import 'package:biblia/state/favorites_controller.dart';
import 'package:biblia/state/history_controller.dart';
import 'package:biblia/state/reading_controller.dart';
import 'package:biblia/state/settings_controller.dart';
import 'package:biblia/state/study_controller.dart';
import 'package:biblia/ui/startup/app_startup.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(const <String>[
      'Literata',
    ], await rootBundle.loadString('assets/fonts/OFL.txt'));
    yield LicenseEntryWithLineBreaks(const <String>[
      'Liberation Sans',
      'Liberation Serif',
    ], await rootBundle.loadString('assets/fonts/Liberation-LICENSE.txt'));
  });
  unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));

  runApp(
    AppStartup(
      loadApplication: () => prepareApplication(LocalBibleRepository()),
    ),
  );
}

Future<Widget> prepareApplication(BibleRepository repository) async {
  final library = BibleLibrary(repository);
  unawaited(library.load());
  final SharedPreferences preferences;
  try {
    preferences = await SharedPreferences.getInstance();
  } catch (_) {
    library.dispose();
    rethrow;
  }

  return MultiProvider(
    providers: [
      ChangeNotifierProvider<SettingsController>(
        create: (_) => SettingsController(PreferencesRepository(preferences)),
      ),
      ChangeNotifierProvider<FavoritesController>(
        create: (_) => FavoritesController(FavoritesRepository(preferences)),
      ),
      ChangeNotifierProvider<StudyController>(
        create: (_) => StudyController(StudyRepository(preferences)),
      ),
      ChangeNotifierProvider<HistoryController>(
        create: (_) => HistoryController(HistoryRepository(preferences)),
      ),
      ChangeNotifierProvider<BibleLibrary>(lazy: false, create: (_) => library),
      ChangeNotifierProvider<ReadingController>(
        create: (context) => ReadingController(
          context.read<BibleLibrary>(),
          context.read<HistoryController>(),
        ),
      ),
      ChangeNotifierProvider<BibleSearchController>(
        create: (context) =>
            BibleSearchController(context.read<BibleLibrary>()),
      ),
    ],
    child: const BibliaApp(),
  );
}
