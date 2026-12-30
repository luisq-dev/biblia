import 'package:biblia/data/models/passage_group.dart';

import 'dart:async';
import 'dart:math' as math;

import 'package:biblia/core/constants/bible_catalog.dart';
import 'package:biblia/data/bible_repository.dart';
import 'package:biblia/data/models/bible_book.dart';
import 'package:biblia/data/models/bible_content.dart';
import 'package:biblia/data/models/bible_dataset.dart';
import 'package:biblia/data/models/bible_reference.dart';
import 'package:biblia/data/models/reading_progress.dart';
import 'package:biblia/data/models/study_data.dart';
import 'package:biblia/state/history_controller.dart';
import 'package:biblia/state/bible_library.dart';
import 'package:biblia/state/favorites_controller.dart';
import 'package:biblia/state/reading_controller.dart';
import 'package:biblia/state/settings_controller.dart';
import 'package:biblia/state/study_controller.dart';
import 'package:biblia/theme/app_theme.dart';
import 'package:biblia/ui/common/state_views.dart';
import 'package:biblia/ui/favorites/category_picker.dart';
import 'package:biblia/ui/reading/passage_picker_sheet.dart';
import 'package:biblia/ui/reading/reading_controls_sheet.dart';
import 'package:biblia/ui/settings/about_bible_screen.dart';
import 'package:biblia/ui/settings/settings_screen.dart';
import 'package:biblia/ui/study/notebook_screen.dart';
import "package:biblia/ui/study/words_screen.dart";
import "package:biblia/ui/study/practice.dart";
import 'package:biblia/ui/study/verse_annotation_controls.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

class ReadingScreen extends StatelessWidget {
  const ReadingScreen({
    super.key,
    required this.focusMode,
    required this.onToggleFocus,
  });

  final bool focusMode;
  final VoidCallback onToggleFocus;

  @override
  Widget build(BuildContext context) {
    final BibleLibrary library = context.watch<BibleLibrary>();
    final ReadingController reading = context.watch<ReadingController>();
    final SettingsController settings = context.watch<SettingsController>();
    final BibleReference? reference = reading.reference;
    final BibleChapter? chapter = reading.currentChapter;

    return Scaffold(
      appBar: focusMode ? null : _buildAppBar(context, library, reading),
      body: SafeArea(
        top: focusMode,
        bottom: focusMode,
        child: switch (library.status) {
          BibleLibraryStatus.initial ||
          BibleLibraryStatus.loading => const Align(
            alignment: Alignment.topCenter,
            child: LinearProgressIndicator(
              semanticsLabel: 'Abriendo el texto bíblico',
            ),
          ),
          BibleLibraryStatus.error => AppErrorState(
            title: 'No se pudo cargar la Biblia',
            message:
                library.errorMessage ??
                'Ocurrió un problema al leer los datos locales.',
            onRetry: library.reload,
            secondaryLabel: 'Ajustes',
            onSecondary: () => _openSettings(context),
          ),
          BibleLibraryStatus.empty => AppEmptyState(
            icon: Icons.menu_book_outlined,
            title: 'El texto bíblico aún no está instalado',
            message:
                'No se encontró el texto bíblico local. Verifica los archivos.',
            actions: <Widget>[
              FilledButton.icon(
                onPressed: () => _openSettings(context),
                icon: const Icon(Icons.settings_outlined),
                label: const Text('Abrir Ajustes'),
              ),
              OutlinedButton(
                onPressed: () => _openAbout(context),
                child: const Text('Sobre la licencia'),
              ),
            ],
          ),
          BibleLibraryStatus.ready =>
            chapter == null || reference == null
                ? AppEmptyState(
                    icon: Icons.menu_book_outlined,
                    title: 'Selecciona un pasaje',
                    message:
                        'Elige un libro y un capítulo disponibles para comenzar '
                        'a leer.',
                    actions: <Widget>[
                      FilledButton.icon(
                        onPressed: () => _openPicker(context, reading),
                        icon: const Icon(Icons.library_books_outlined),
                        label: const Text('Elegir pasaje'),
                      ),
                    ],
                  )
                : _ReadingBody(
                    dataset: library.dataset!,
                    reference: reference,
                    chapter: chapter,
                    highlightedVerses: reading.highlightedVerses,
                    resumePosition: reading.resumePosition,
                    navigationRevision: reading.navigationRevision,
                    fontSize: settings.readingFontSize,
                    spacing: settings.readingSpacing,
                    source: library.source,
                    previous: reading.previousReference,
                    next: reading.nextReference,
                    onPrevious: reading.goToPreviousChapter,
                    onNext: reading.goToNextChapter,
                    onChooseBookChapter: () => _openPicker(
                      context,
                      reading,
                      mode: PassagePickerMode.currentBookChapter,
                    ),
                    onChooseAnyChapter: () => _openPicker(
                      context,
                      reading,
                      mode: PassagePickerMode.anyChapter,
                    ),
                    onOpenSettings: () => _openSettings(context),
                    focusMode: focusMode,
                    onToggleFocus: onToggleFocus,
                  ),
        },
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(
    BuildContext context,
    BibleLibrary library,
    ReadingController reading,
  ) {
    final BibleReference? reference = reading.reference;
    final BibleChapter? chapter = reading.currentChapter;
    final history = context.read<HistoryController>();
    final isCompleted = context.select<HistoryController, bool>(
      (state) => reference != null && state.isCompleted(reference),
    );
    final String title = reference?.chapterLabel ?? 'Biblia';
    final String subtitle = library.dataset?.translation.isDemo == true
        ? 'Demostración · sin texto bíblico'
        : library.dataset?.translation.abbreviation ?? 'Reina-Valera 1960';

    return AppBar(
      leading: IconButton(
        tooltip: 'Abrir menú',
        onPressed: () => Scaffold.of(context).openDrawer(),
        icon: const Icon(Icons.menu_rounded),
      ),
      title: Tooltip(
        message: 'Elegir libro y capítulo',
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: library.hasData ? () => _openPicker(context, reading) : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                if (library.hasData)
                  const Padding(
                    padding: EdgeInsets.only(left: 4),
                    child: Icon(Icons.expand_more_rounded, size: 20),
                  ),
              ],
            ),
          ),
        ),
      ),
      actions: <Widget>[
        if (reference != null && chapter != null)
          IconButton(
            tooltip: 'Guardar capítulo',
            onPressed: () => _saveInCategory(
              context,
              context.read<FavoritesController>(),
              reference,
              chapter.verses,
              wholeChapter: true,
            ),
            icon: const Icon(Icons.bookmark_add_outlined),
          ),
        if (reference != null)
          IconButton(
            tooltip: isCompleted
                ? 'Marcar como no leído'
                : 'Marcar capítulo como leído',
            onPressed: () async {
              await history.toggleCompleted(reference);
              if (!context.mounted) return;
              final messenger = ScaffoldMessenger.of(context);
              messenger
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  SnackBar(
                    content: Text(
                      history.isCompleted(reference)
                          ? 'Marcado como leído'
                          : 'Marcado como no leído',
                    ),
                    duration: const Duration(milliseconds: 1500),
                  ),
                );
            },
            icon: Icon(
              isCompleted
                  ? Icons.check_circle_rounded
                  : Icons.check_circle_outline_rounded,
            ),
          ),
        IconButton(
          tooltip: 'Ajustes',
          onPressed: () => _openSettings(context),
          icon: const Icon(Icons.settings_outlined),
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  void _openPicker(
    BuildContext context,
    ReadingController reading, {
    PassagePickerMode mode = PassagePickerMode.passage,
  }) async {
    final BibleReference? target = await showPassagePicker(
      context,
      reading: reading,
      mode: mode,
    );
    if (target != null && context.mounted) {
      reading.openReference(target);
    }
  }

  void _openSettings(BuildContext context) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen()));
  }

  void _openAbout(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const AboutBibleScreen()));
  }
}

class _ReadingBody extends StatefulWidget {
  const _ReadingBody({
    required this.dataset,
    required this.reference,
    required this.chapter,
    required this.highlightedVerses,
    required this.resumePosition,
    required this.navigationRevision,
    required this.fontSize,
    required this.spacing,
    required this.source,

    required this.previous,
    required this.next,
    required this.onPrevious,
    required this.onNext,
    required this.onChooseBookChapter,
    required this.onChooseAnyChapter,
    required this.onOpenSettings,
    required this.focusMode,
    required this.onToggleFocus,
  });

  final BibleDataset dataset;
  final BibleReference reference;
  final BibleChapter chapter;
  final Set<int> highlightedVerses;
  int? get highlightedVerse => highlightedVerses.firstOrNull;
  final ReadingPosition? resumePosition;
  final int navigationRevision;
  final double fontSize;
  final ReadingSpacing spacing;
  final BibleSource source;

  final BibleReference? previous;
  final BibleReference? next;
  final bool Function() onPrevious;
  final bool Function() onNext;
  final VoidCallback onChooseBookChapter;
  final VoidCallback onChooseAnyChapter;
  final VoidCallback onOpenSettings;
  final bool focusMode;
  final VoidCallback onToggleFocus;

  @override
  State<_ReadingBody> createState() => _ReadingBodyState();
}

class _ReadingBodyState extends State<_ReadingBody>
    with WidgetsBindingObserver {
  final ScrollController _scrollController = ScrollController();
  final Map<int, GlobalKey> _verseKeys = <int, GlobalKey>{};
  final Set<int> _selectedVerses = <int>{};
  final Map<int, ValueNotifier<bool>> _verseSelections =
      <int, ValueNotifier<bool>>{};
  final ValueNotifier<int> _selectionCount = ValueNotifier<int>(0);
  final ValueNotifier<double> _chapterProgress = ValueNotifier<double>(0);
  final GlobalKey _viewportKey = GlobalKey();
  int? _dragAnchor;
  Set<int> _selectionBeforeDrag = <int>{};
  Offset? _dragPosition;
  Timer? _autoScrollTimer;
  bool _restoringScroll = true;
  bool _positionSaveScheduled = false;
  bool _progressScheduled = false;
  late final HistoryController _history;

  @override
  void initState() {
    super.initState();
    _history = context.read<HistoryController>();
    WidgetsBinding.instance.addObserver(this);
    _scrollController.addListener(_queueChapterProgress);
    _initVerseKeys();
    _scheduleScroll();
  }

  void _initVerseKeys() {
    for (final Verse verse in widget.chapter.verses) {
      _verseKeys[verse.number] = GlobalKey();
      _verseSelections[verse.number] = ValueNotifier<bool>(false);
    }
  }

  @override
  void didUpdateWidget(covariant _ReadingBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.focusMode) _zoomSize = null;
    final bool chapterChanged =
        !identical(oldWidget.chapter, widget.chapter) ||
        oldWidget.reference.bookId != widget.reference.bookId ||
        oldWidget.reference.chapter != widget.reference.chapter;

    if (chapterChanged) {
      _verseKeys.clear();
      for (final ValueNotifier<bool> selection in _verseSelections.values) {
        selection.dispose();
      }
      _verseSelections.clear();
      _selectedVerses.clear();
      _selectionCount.value = 0;
      _endDrag();
      _initVerseKeys();
      _queueChapterProgress();
      _scheduleScroll();
    } else if (oldWidget.navigationRevision != widget.navigationRevision ||
        (oldWidget.highlightedVerse != widget.highlightedVerse &&
            widget.highlightedVerse != null)) {
      _scheduleScroll();
    } else if (oldWidget.fontSize != widget.fontSize ||
        oldWidget.spacing != widget.spacing ||
        oldWidget.focusMode != widget.focusMode) {
      final anchor = _visiblePosition();
      if (anchor != null) _scheduleScroll(anchor: anchor);
    }
  }

  double? _zoomSize;
  final _touches = <int, Offset>{};
  bool _multiTouch = false;
  double _initialSpan = 0;
  double _initialSize = 0;
  bool _zooming = false;

  double get _span => (_touches.values.first - _touches.values.last).distance;

  void _touchDown(PointerDownEvent event) {
    _touches[event.pointer] = event.position;
    if (_touches.length == 1) _multiTouch = false;
    if (_touches.length != 2) return;
    _multiTouch = true;
    _endDrag();
    _initialSpan = _span;
    _initialSize = _zoomSize ?? widget.fontSize;
    _zooming = false;
  }

  void _touchMove(PointerMoveEvent event) {
    if (!_touches.containsKey(event.pointer)) return;
    _touches[event.pointer] = event.position;
    if (_touches.length != 2 || _initialSpan < 1) return;
    final distance = _span;
    if (!_zooming) {
      if ((distance - _initialSpan).abs() < 14) return;
      if (!widget.focusMode && distance < _initialSpan) return;
      _zooming = true;
      if (!widget.focusMode) widget.onToggleFocus();
    }
    final size = (_initialSize * distance / _initialSpan)
        .clamp(15.0, 42.0)
        .roundToDouble();
    if (size != _zoomSize) setState(() => _zoomSize = size);
  }

  void _touchEnd(PointerEvent event) {
    _touches.remove(event.pointer);
    if (_touches.length < 2) _zooming = false;
  }

  void _tapInFocus() {
    if (!_multiTouch) widget.onToggleFocus();
  }

  bool _measureForJump = false;
  void _scheduleScroll({ReadingPosition? anchor}) {
    _measureForJump =
        widget.highlightedVerse != null ||
        (anchor ?? widget.resumePosition)?.reference.verse != null;
    _restoringScroll = true;
    final int revision = widget.navigationRevision;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted ||
          revision != widget.navigationRevision ||
          !_scrollController.hasClients) {
        return;
      }
      final int? target = anchor == null ? widget.highlightedVerse : null;
      final ReadingPosition? saved = anchor ?? widget.resumePosition;
      final BuildContext? targetContext = _verseKeys[target]?.currentContext;
      if (targetContext != null) {
        await Scrollable.ensureVisible(
          targetContext,
          alignment: 0.15,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
        );
      } else if (saved != null &&
          saved.reference.chapterReference() == widget.reference) {
        final RenderObject? verse = _verseKeys[saved.reference.verse]
            ?.currentContext
            ?.findRenderObject();
        final RenderObject? viewport = _viewportKey.currentContext
            ?.findRenderObject();
        if (verse is RenderBox && viewport is RenderBox) {
          final double top = verse
              .localToGlobal(Offset.zero, ancestor: viewport)
              .dy;
          final double offset = _scrollController.offset + top + saved.offset;
          _scrollController.jumpTo(
            offset.clamp(0.0, _scrollController.position.maxScrollExtent),
          );
        } else {
          _scrollController.jumpTo(0);
        }
      } else {
        _scrollController.jumpTo(0);
      }
      if (!mounted || revision != widget.navigationRevision) return;
      _restoringScroll = false;
      if (_measureForJump) setState(() => _measureForJump = false);
      _queueSavePosition();
      _queueChapterProgress();
    });
  }

  void _queueSavePosition() {
    if (_positionSaveScheduled) return;
    _positionSaveScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _positionSaveScheduled = false;
      if (mounted && _dragAnchor == null) _savePosition();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _savePosition() {
    if (_restoringScroll) return;
    final position = _visiblePosition();
    if (position != null) unawaited(_history.savePosition(position));
  }

  ReadingPosition? _visiblePosition() {
    if (!_scrollController.hasClients || _verseKeys.isEmpty) return null;
    final RenderObject? viewport = _viewportKey.currentContext
        ?.findRenderObject();
    if (viewport is! RenderBox || !viewport.attached) return null;
    int anchor = widget.chapter.verses.last.number;
    double offset = 0;
    for (final entry in _verseKeys.entries) {
      final RenderObject? verse = entry.value.currentContext
          ?.findRenderObject();
      if (verse is! RenderBox || !verse.attached || !verse.hasSize) continue;
      final double top = verse
          .localToGlobal(Offset.zero, ancestor: viewport)
          .dy;
      anchor = entry.key;
      offset = -top;
      if (top + verse.size.height > 0) break;
    }
    return ReadingPosition(
      reference: widget.reference.withVerse(anchor),
      offset: offset,
    );
  }

  void _queueChapterProgress() {
    if (_progressScheduled) return;
    _progressScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _progressScheduled = false;
      if (!mounted || !_scrollController.hasClients) return;
      final position = _scrollController.position;
      if (!position.hasContentDimensions) return;
      final extent = position.maxScrollExtent;
      _chapterProgress.value = extent <= 0
          ? 1
          : (position.pixels / extent).clamp(0.0, 1.0);
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _openReadingControls() {
    final verseNumber = _visiblePosition()?.reference.verse;
    final verse = verseNumber == null
        ? null
        : widget.chapter.verse(verseNumber);
    unawaited(showReadingControls(context, verse?.text ?? ''));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _savePosition();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _endDrag();
    for (final ValueNotifier<bool> selection in _verseSelections.values) {
      selection.dispose();
    }
    _selectionCount.dispose();
    _chapterProgress.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final BibleBook? book = BibleCatalog.byId(widget.reference.bookId);
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final bool showDemoBanner = widget.dataset.translation.isDemo;
    final bool showPartialBanner =
        !showDemoBanner && !widget.dataset.translation.isComplete;

    return Column(
      children: <Widget>[
        _ChapterProgress(
          value: _chapterProgress,
          onAdjust: widget.focusMode ? null : _openReadingControls,
        ),
        Expanded(
          child: Listener(
            onPointerDown: _touchDown,
            onPointerMove: _touchMove,
            onPointerUp: _touchEnd,
            onPointerCancel: _touchEnd,
            child: _ChapterNavigation(
              onChooseChapter: widget.focusMode
                  ? null
                  : widget.onChooseAnyChapter,
              onReadingTap: widget.focusMode ? _tapInFocus : null,
              onPrevious: () {
                if (!_multiTouch) widget.onPrevious();
              },
              onNext: () {
                if (!_multiTouch) widget.onNext();
              },
              child: NotificationListener<Notification>(
                onNotification: (notification) {
                  if (notification is ScrollEndNotification &&
                      notification.depth == 0) {
                    _queueSavePosition();
                  } else if (notification is ScrollMetricsNotification &&
                      notification.depth == 0) {
                    _queueChapterProgress();
                  }
                  return false;
                },
                child: Scrollbar(
                  key: _viewportKey,
                  controller: _scrollController,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onLongPressStart: widget.focusMode ? null : _startDrag,
                    onLongPressMoveUpdate: (details) =>
                        _updateDrag(details.globalPosition),
                    onLongPressEnd: (_) => _endDrag(),
                    onLongPressCancel: _endDrag,
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 720),
                        child: CustomScrollView(
                          controller: _scrollController,
                          // Solo el salto directo necesita medir también las filas fuera de pantalla.
                          scrollCacheExtent: _measureForJump
                              ? const ScrollCacheExtent.pixels(double.maxFinite)
                              : null,
                          slivers: [
                            SliverToBoxAdapter(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  const SizedBox(height: 12),
                                  if (!widget.focusMode &&
                                      (showDemoBanner || showPartialBanner))
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        24,
                                        6,
                                        24,
                                        10,
                                      ),
                                      child: showDemoBanner
                                          ? DemoDataBanner(
                                              onOpenSettings:
                                                  widget.onOpenSettings,
                                            )
                                          : PartialDataBanner(
                                              bookCount: widget
                                                  .dataset
                                                  .translation
                                                  .bookCount,
                                              chapterCount: widget
                                                  .dataset
                                                  .translation
                                                  .chapterCount,
                                              onOpenSettings:
                                                  widget.onOpenSettings,
                                            ),
                                    ),
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      28,
                                      10,
                                      28,
                                      18,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text(
                                          book?.testament.label ?? '',
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelMedium
                                              ?.copyWith(
                                                color: scheme.onSurfaceVariant,
                                                fontWeight: FontWeight.w500,
                                                letterSpacing: 0.1,
                                              ),
                                        ),
                                        const SizedBox(height: 8),
                                        SizedBox(
                                          width: double.infinity,
                                          child: Wrap(
                                            alignment:
                                                WrapAlignment.spaceBetween,
                                            crossAxisAlignment:
                                                WrapCrossAlignment.end,
                                            spacing: 12,
                                            runSpacing: 8,
                                            children: <Widget>[
                                              Text(
                                                book?.name ??
                                                    widget.reference.bookName,
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .titleLarge
                                                    ?.copyWith(
                                                      fontSize: 30,
                                                      letterSpacing: -1,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                              ),
                                              if (widget.focusMode)
                                                Text(
                                                  'Capítulo ${widget.chapter.number}',
                                                )
                                              else
                                                FilledButton.tonalIcon(
                                                  onPressed: widget
                                                      .onChooseBookChapter,
                                                  icon: const Icon(
                                                    Icons.expand_more,
                                                    size: 18,
                                                  ),
                                                  label: Text(
                                                    'Capítulo ${widget.chapter.number}',
                                                  ),
                                                  style: FilledButton.styleFrom(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 12,
                                                        ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 14),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                widget.source ==
                                                        BibleSource.demo
                                                    ? 'Texto de interfaz · no es la Biblia'
                                                    : '${widget.dataset.translation.name} · '
                                                          '${widget.chapter.verseCount} versículos',
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .bodySmall
                                                    ?.copyWith(
                                                      color: scheme
                                                          .onSurfaceVariant,
                                                    ),
                                              ),
                                            ),
                                            if (!widget.focusMode)
                                              IconButton(
                                                tooltip:
                                                    'Modo sin distracciones',
                                                onPressed: widget.onToggleFocus,
                                                icon: const Icon(
                                                  Icons.fullscreen_rounded,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SliverPadding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                              ),
                              sliver: SliverList.builder(
                                addAutomaticKeepAlives: false,
                                addRepaintBoundaries: false,
                                itemCount: widget.chapter.verseCount,
                                itemBuilder: (context, index) {
                                  final verse = widget.chapter.verses[index];
                                  return ValueListenableBuilder<bool>(
                                    key: _verseKeys[verse.number],
                                    valueListenable:
                                        _verseSelections[verse.number]!,
                                    builder: (context, selected, child) =>
                                        RepaintBoundary(
                                          child: _VerseRow(
                                            verse: verse,
                                            reference: widget.reference
                                                .withVerse(verse.number),
                                            fontSize:
                                                _zoomSize ?? widget.fontSize,
                                            spacing: widget.spacing,
                                            highlighted:
                                                selected ||
                                                widget.highlightedVerses
                                                    .contains(verse.number),
                                            selected: selected,
                                            showNoteButton: !widget.focusMode,
                                            onTap: widget.focusMode
                                                ? _tapInFocus
                                                : () => _toggleVerse(
                                                    verse.number,
                                                  ),
                                          ),
                                        ),
                                  );
                                },
                              ),
                            ),
                            SliverToBoxAdapter(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  const SizedBox(height: 24),
                                  if (!widget.focusMode)
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 24,
                                      ),
                                      child: _ChapterFooter(
                                        current: widget.reference,
                                        previous: widget.previous,
                                        next: widget.next,
                                        onPrevious: () {
                                          widget.onPrevious();
                                        },
                                        onNext: () {
                                          widget.onNext();
                                        },
                                      ),
                                    ),
                                  SizedBox(
                                    height:
                                        84 +
                                        MediaQuery.paddingOf(context).bottom,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (!widget.focusMode)
          ValueListenableBuilder<int>(
            valueListenable: _selectionCount,
            builder: (context, count, child) {
              if (count == 0) return const SizedBox.shrink();
              return Material(
                color: scheme.surfaceContainer,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Row(
                    children: <Widget>[
                      IconButton(
                        tooltip: 'Deseleccionar todo',
                        onPressed: () => _applySelection(<int>{}),
                        icon: const Icon(Icons.close_rounded),
                      ),
                      Expanded(
                        child: Text(
                          count == 1
                              ? '1 versículo seleccionado'
                              : '$count versículos seleccionados',
                        ),
                      ),
                      FilledButton.tonal(
                        onPressed: _showVerseActions,
                        child: const Text('Acciones'),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }

  void _toggleVerse(int number) {
    if (_multiTouch) return;
    final bool wasSelected =
        _selectedVerses.contains(number) ||
        widget.highlightedVerses.contains(number);
    context.read<ReadingController>().clearHighlight();
    final Set<int> selection = Set<int>.of(_selectedVerses);
    if (wasSelected) {
      selection.remove(number);
    } else {
      selection.add(number);
    }
    _applySelection(selection);
    HapticFeedback.selectionClick();
  }

  void _applySelection(Set<int> selection) {
    for (final int number in _selectedVerses.difference(selection)) {
      _verseSelections[number]?.value = false;
    }
    for (final int number in selection.difference(_selectedVerses)) {
      _verseSelections[number]?.value = true;
    }
    _selectedVerses
      ..clear()
      ..addAll(selection);
    _selectionCount.value = selection.length;
  }

  int? _verseAt(Offset position) {
    for (final MapEntry<int, GlobalKey> entry in _verseKeys.entries) {
      final RenderObject? object = entry.value.currentContext
          ?.findRenderObject();
      if (object is RenderBox && object.hasSize) {
        final Offset local = object.globalToLocal(position);
        if (local.dy >= 0 && local.dy < object.size.height) return entry.key;
      }
    }
    return null;
  }

  void _startDrag(LongPressStartDetails details) {
    if (_multiTouch) return;
    final int? anchor = _verseAt(details.globalPosition);
    if (anchor == null) return;
    context.read<ReadingController>().clearHighlight();
    _dragAnchor = anchor;
    _selectionBeforeDrag = Set<int>.of(_selectedVerses);
    _updateDrag(details.globalPosition);
    HapticFeedback.selectionClick();
    _autoScrollTimer = Timer.periodic(const Duration(milliseconds: 40), (_) {
      final Offset? position = _dragPosition;
      final RenderObject? object = _viewportKey.currentContext
          ?.findRenderObject();
      if (position == null ||
          object is! RenderBox ||
          !_scrollController.hasClients) {
        return;
      }
      final double y = object.globalToLocal(position).dy;
      final double delta = y < 56
          ? -12
          : (y > object.size.height - 56 ? 12 : 0);
      if (delta == 0) return;
      final ScrollPosition scroll = _scrollController.position;
      final double target = (scroll.pixels + delta).clamp(
        scroll.minScrollExtent,
        scroll.maxScrollExtent,
      );
      if (target != scroll.pixels) {
        _scrollController.jumpTo(target);
        _updateDrag(position);
      }
    });
  }

  void _updateDrag(Offset position) {
    _dragPosition = position;
    final int? anchor = _dragAnchor;
    final int? current = _verseAt(position);
    if (anchor == null || current == null) return;
    final int first = math.min(anchor, current);
    final int last = math.max(anchor, current);
    _applySelection(<int>{
      ..._selectionBeforeDrag,
      ...widget.chapter.verses
          .where((verse) => verse.number >= first && verse.number <= last)
          .map((verse) => verse.number),
    });
  }

  void _endDrag() {
    if (_dragAnchor != null) _queueSavePosition();
    _autoScrollTimer?.cancel();
    _autoScrollTimer = null;
    _dragAnchor = null;
    _dragPosition = null;
    _selectionBeforeDrag = <int>{};
  }

  Future<void> _showVerseActions() async {
    final List<Verse> verses = widget.chapter.verses
        .where((verse) => _selectedVerses.contains(verse.number))
        .toList();
    if (verses.isEmpty) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (BuildContext sheetContext) => _VerseActionsSheet(
        verses: verses,
        reference: widget.reference,
        translation: widget.dataset.translation.abbreviation,
      ),
    );
  }
}

class _ChapterProgress extends StatelessWidget {
  const _ChapterProgress({required this.value, required this.onAdjust});

  final ValueListenable<double> value;
  final VoidCallback? onAdjust;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ValueListenableBuilder<double>(
      valueListenable: value,
      builder: (context, progress, child) {
        final percent = '${(progress * 100).round()} %';
        final bar = LinearProgressIndicator(
          value: progress,
          minHeight: 3,
          borderRadius: BorderRadius.circular(3),
          semanticsLabel: 'Avance del capítulo',
          semanticsValue: percent,
        );
        if (onAdjust == null) return bar;
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(child: bar),
                  const SizedBox(width: 10),
                  ExcludeSemantics(
                    child: SizedBox(
                      width: 42,
                      child: Text(
                        percent,
                        textAlign: TextAlign.end,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Ajustar lectura',
                    onPressed: onAdjust,
                    icon: const Icon(Icons.text_fields_rounded),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _VerseRow extends StatelessWidget {
  const _VerseRow({
    required this.verse,
    required this.reference,
    required this.fontSize,
    required this.spacing,
    required this.highlighted,
    required this.selected,

    required this.showNoteButton,
    required this.onTap,
  });

  final Verse verse;
  final BibleReference reference;
  final double fontSize;
  final ReadingSpacing spacing;
  final bool highlighted;
  final bool selected;

  final bool showNoteButton;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final annotation = context.select<StudyController, VerseAnnotation>(
      (study) => study.annotationFor(reference),
    );
    final isFavorite = context.select<FavoritesController, bool>(
      (favorites) => favorites.isFavorite(reference),
    );
    final underline = annotation.underline;
    final bodyStyle = ReadingTypography.body(
      context,
      fontSize,
      spacing: spacing,
      color: highlighted ? scheme.onPrimaryContainer : null,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Semantics(
        button: true,
        selected: selected,
        label: '${reference.label}. ${verse.text}',
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              decoration: BoxDecoration(
                color: highlighted
                    ? scheme.primaryContainer
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: highlighted
                      ? scheme.primary.withValues(alpha: 0.55)
                      : Colors.transparent,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  SizedBox(
                    width: 34,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        '${verse.number}',
                        textAlign: TextAlign.right,
                        style: ReadingTypography.verseNumber(context, fontSize)
                            .copyWith(
                              fontWeight: highlighted
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color: highlighted ? scheme.primary : null,
                            ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      verse.text,
                      style: underline == null
                          ? bodyStyle
                          : bodyStyle.copyWith(
                              decoration: TextDecoration.underline,
                              decorationColor: underlinePaint(
                                underline,
                                Theme.of(context).brightness,
                              ),
                              decorationThickness: 1.6,
                            ),
                    ),
                  ),
                  if (showNoteButton &&
                      (annotation.tags.isNotEmpty ||
                          annotation.groups.isNotEmpty ||
                          annotation.note.isNotEmpty))
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (annotation.groups.isNotEmpty)
                          IconButton(
                            tooltip: 'Vínculos de ${reference.label}',
                            onPressed: () => crossReferences(context, [
                              reference,
                            ], fromSheet: false),
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.link_rounded, size: 19),
                          ),
                        if (annotation.tags.isNotEmpty)
                          IconButton(
                            tooltip: 'Etiquetas de ${reference.label}',
                            onPressed: () => editTags(context, [reference]),
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.sell_outlined, size: 18),
                          ),
                        if (annotation.note.isNotEmpty)
                          IconButton(
                            tooltip: 'Nota de ${reference.label}',
                            onPressed: () => editVerseNote(context, reference),
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(
                              Icons.sticky_note_2_outlined,
                              size: 18,
                            ),
                          ),
                      ],
                    ),
                  if (isFavorite)
                    Padding(
                      padding: const EdgeInsets.only(left: 8, top: 6),
                      child: Icon(
                        Icons.bookmark_rounded,
                        size: 16,
                        color: scheme.primary,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ChapterNavigation extends StatefulWidget {
  const _ChapterNavigation({
    required this.child,
    required this.onChooseChapter,
    this.onReadingTap,
    required this.onPrevious,
    required this.onNext,
  });

  final Widget child;
  final VoidCallback? onChooseChapter;
  final VoidCallback? onReadingTap;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  State<_ChapterNavigation> createState() => _ChapterNavigationState();
}

class _ChapterNavigationState extends State<_ChapterNavigation> {
  static const double _size = 56;
  static const double _margin = 16;
  Offset _position = const Offset(1, 1);
  double _chapterSwipe = 0;

  void _finishSwipe(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    final isFling =
        _chapterSwipe.abs() >= 16 &&
        velocity.abs() >= 450 &&
        velocity.sign == _chapterSwipe.sign;
    if (_chapterSwipe.abs() < 56 && !isFling) return;
    if (_chapterSwipe < 0) {
      widget.onNext();
    } else {
      widget.onPrevious();
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final padding = MediaQuery.paddingOf(context);
        final left = padding.left + _margin;
        final width = math.max(
          0.0,
          constraints.maxWidth - left - padding.right - _margin - _size,
        );
        final height = math.max(
          0.0,
          constraints.maxHeight - 2 * _margin - _size,
        );

        return Stack(
          fit: StackFit.expand,
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: widget.onReadingTap,
              onHorizontalDragStart: (_) => _chapterSwipe = 0,
              onHorizontalDragUpdate: (details) =>
                  _chapterSwipe += details.primaryDelta ?? 0,
              onHorizontalDragEnd: _finishSwipe,
              child: widget.child,
            ),
            if (widget.onChooseChapter != null)
              Positioned(
                left: left + width * _position.dx,
                top: _margin + height * _position.dy,
                width: _size,
                height: _size,
                child: GestureDetector(
                  onPanUpdate: (details) {
                    setState(() {
                      _position = Offset(
                        width == 0
                            ? _position.dx
                            : (_position.dx + details.delta.dx / width).clamp(
                                0.0,
                                1.0,
                              ),
                        height == 0
                            ? _position.dy
                            : (_position.dy + details.delta.dy / height).clamp(
                                0.0,
                                1.0,
                              ),
                      );
                    });
                  },
                  child: FloatingActionButton(
                    heroTag: null,
                    tooltip: 'Elegir capítulo',
                    onPressed: widget.onChooseChapter,
                    child: const Icon(Icons.grid_view_rounded),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ChapterFooter extends StatelessWidget {
  const _ChapterFooter({
    required this.current,
    required this.previous,
    required this.next,
    required this.onPrevious,
    required this.onNext,
  });

  final BibleReference current;
  final BibleReference? previous;
  final BibleReference? next;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  String _label(BibleReference? reference, String fallback) {
    if (reference == null) return fallback;
    if (reference.bookId == current.bookId) {
      return 'Capítulo ${reference.chapter}';
    }
    return reference.chapterLabel;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        Divider(color: Theme.of(context).colorScheme.outlineVariant),
        const SizedBox(height: 16),
        Row(
          children: <Widget>[
            Expanded(
              child: OutlinedButton.icon(
                onPressed: previous == null ? null : onPrevious,
                icon: const Icon(Icons.arrow_back_rounded, size: 18),
                label: Text(
                  _label(previous, 'Anterior'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.tonalIcon(
                onPressed: next == null ? null : onNext,
                icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                label: Text(
                  _label(next, 'Siguiente'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

Future<void> _saveInCategory(
  BuildContext context,
  FavoritesController favorites,
  BibleReference reference,
  List<Verse> verses, {
  bool wholeChapter = false,
}) async {
  final category = await showFavoriteCategoryPicker(
    context,
    title: 'Guardar en categoría',
    categories: favorites.categories,
  );
  if (category == null || !context.mounted) return;
  final String message;
  try {
    await favorites.saveVerses(
      chapter: reference,
      verses: verses,
      category: category.isEmpty ? null : category,
      wholeChapter: wholeChapter,
    );
    message = wholeChapter
        ? 'Capítulo guardado en favoritos'
        : verses.length == 1
        ? 'Versículo guardado en favoritos'
        : 'Versículos guardados en favoritos';
  } on Object {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo guardar en favoritos.')),
      );
    }
    return;
  }
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
  );
}

class _VerseActionsSheet extends StatelessWidget {
  const _VerseActionsSheet({
    required this.verses,
    required this.reference,
    required this.translation,
  });

  final List<Verse> verses;
  final String translation;
  final BibleReference reference;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final FavoritesController favorites = context.watch<FavoritesController>();
    final study = context.watch<StudyController>();
    final memorizing = verses.every(
      (v) => study.annotationFor(reference.withVerse(v.number)).memorize,
    );
    final bool isFavorite = verses.every(
      (verse) => favorites.isFavorite(reference.withVerse(verse.number)),
    );
    final String label = verses.length == 1
        ? reference.withVerse(verses.first.number).label
        : '${reference.chapterLabel}:${verses.map((verse) => verse.number).join(', ')}';
    final String text = verses.length == 1
        ? verses.first.text
        : verses.map((verse) => '${verse.number} ${verse.text}').join('\n');
    final references = [
      for (final verse in verses) reference.withVerse(verse.number),
    ];

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        24,
        4,
        24,
        20 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer.withValues(alpha: 0.8),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: scheme.onPrimaryContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                translation,
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHigh.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(18),
            ),
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.35,
            ),
            child: SingleChildScrollView(
              child: Text(
                text,
                style: ReadingTypography.body(
                  context,
                  19,
                  color: scheme.onSurface,
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    HapticFeedback.selectionClick();
                    if (!isFavorite) {
                      await _saveInCategory(
                        context,
                        favorites,
                        reference,
                        verses,
                      );
                      return;
                    }
                    for (final Verse verse in verses) {
                      await favorites.remove(reference.withVerse(verse.number));
                    }
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          verses.length == 1
                              ? 'Versículo eliminado de favoritos'
                              : 'Versículos eliminados de favoritos',
                        ),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  },
                  icon: Icon(
                    isFavorite
                        ? Icons.bookmark_remove_rounded
                        : Icons.bookmark_add_rounded,
                    size: 18,
                    color: isFavorite ? scheme.error : scheme.primary,
                  ),
                  label: Text(isFavorite ? 'Quitar' : 'Guardar'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 12,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(
                      ClipboardData(text: '$text\n\n— $label ($translation)'),
                    );
                    if (!context.mounted) return;
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          verses.length == 1
                              ? 'Versículo copiado'
                              : 'Versículos copiados',
                        ),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  },
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: const Text('Copiar'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 12,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: () async {
                    Navigator.of(context).pop();
                    await SharePlus.instance.share(
                      ShareParams(text: sharePassage(text, references)),
                    );
                  },
                  icon: const Icon(Icons.share_rounded, size: 18),
                  label: const Text('Compartir'),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 12,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              TextButton.icon(
                onPressed: () => chooseUnderline(context, references),
                icon: const Icon(Icons.format_underlined_rounded),
                label: const Text('Subrayar'),
              ),
              TextButton.icon(
                onPressed: () => chooseVerseNote(context, references),
                icon: const Icon(Icons.sticky_note_2_outlined),
                label: const Text('Nota personal'),
              ),
              TextButton.icon(
                onPressed: () => openStudyEditor(context, passages: references),
                icon: const Icon(Icons.edit_note_rounded),
                label: const Text('Añadir al cuaderno'),
              ),
              TextButton.icon(
                onPressed: () => dictionaryFromVerse(context, {
                  for (final v in verses) reference.withVerse(v.number): v.text,
                }),
                icon: const Icon(Icons.abc_rounded),
                label: const Text('Diccionario'),
              ),
              TextButton.icon(
                onPressed: () => editTags(context, references),
                icon: const Icon(Icons.sell_outlined),
                label: const Text('Etiquetas'),
              ),
              TextButton.icon(
                onPressed: () => crossReferences(context, references),
                icon: const Icon(Icons.link),
                label: const Text('Referencias cruzadas'),
              ),
              TextButton.icon(
                onPressed: () => saveStudyChange(
                  context,
                  () => study.setMemory(references, !memorizing),
                ),
                icon: Icon(
                  memorizing
                      ? Icons.check_circle_outline
                      : Icons.style_outlined,
                ),
                label: Text(memorizing ? 'Quitar del repaso' : 'Memorizar'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
