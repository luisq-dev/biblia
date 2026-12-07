import 'package:biblia/data/preferences_repository.dart';
import 'package:biblia/state/settings_controller.dart';
import 'package:biblia/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

Future<void> showReadingControls(BuildContext context, String preview) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _ReadingControlsSheet(preview: preview),
    );

class _ReadingControlsSheet extends StatelessWidget {
  const _ReadingControlsSheet({required this.preview});

  final String preview;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();
    final theme = Theme.of(context);
    final size = settings.readingFontSize;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Ajustar lectura', style: theme.textTheme.titleLarge),
            const SizedBox(height: 12),
            Row(
              children: [
                const Expanded(child: Text('Tamaño del texto')),
                IconButton.outlined(
                  tooltip: 'Reducir tamaño del texto',
                  onPressed: size <= PreferencesRepository.minFontSize
                      ? null
                      : () => settings.setReadingFontSize(size - 1),
                  icon: const Icon(Icons.remove_rounded),
                ),
                SizedBox(
                  width: 52,
                  child: Text(
                    '${size.round()} pt',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelLarge,
                  ),
                ),
                IconButton.outlined(
                  tooltip: 'Aumentar tamaño del texto',
                  onPressed: size >= PreferencesRepository.maxFontSize
                      ? null
                      : () => settings.setReadingFontSize(size + 1),
                  icon: const Icon(Icons.add_rounded),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text('Interlineado', style: theme.textTheme.labelLarge),
            Wrap(
              spacing: 8,
              children: [
                for (final spacing in ReadingSpacing.values)
                  ChoiceChip(
                    label: Text(spacing.label),
                    selected: settings.readingSpacing == spacing,
                    onSelected: (_) => settings.setReadingSpacing(spacing),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text('Fuente', style: theme.textTheme.labelLarge),
            Wrap(
              spacing: 8,
              children: [
                for (final font in ReadingFont.values)
                  ChoiceChip(
                    label: Text(font.label),
                    selected: settings.readingFont == font,
                    onSelected: (_) => settings.setReadingFont(font),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text('Tema', style: theme.textTheme.labelLarge),
            Wrap(
              spacing: 8,
              children: [
                for (final (mode, label) in [
                  (ThemeMode.system, 'Sistema'),
                  (ThemeMode.light, 'Claro'),
                  (ThemeMode.dark, 'Oscuro'),
                ])
                  ChoiceChip(
                    label: Text(label),
                    selected: settings.themeMode == mode,
                    onSelected: (_) => settings.setThemeMode(mode),
                  ),
              ],
            ),
            if (preview.isNotEmpty) ...[
              const SizedBox(height: 8),
              Semantics(
                label: 'Vista previa del texto',
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Text(
                      preview,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: ReadingTypography.body(
                        context,
                        size,
                        spacing: settings.readingSpacing,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
