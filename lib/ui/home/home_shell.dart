import 'package:biblia/ui/home/library_menu.dart';
import 'package:biblia/data/models/bible_reference.dart';
import 'package:biblia/state/reading_controller.dart';
import 'package:biblia/ui/favorites/favorites_screen.dart';
import 'package:biblia/ui/reading/reading_screen.dart';
import 'package:biblia/ui/search/search_screen.dart';
import 'package:biblia/ui/study/notebook_screen.dart';
import 'package:biblia/ui/study/words_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  static const _sections = [
    (Icons.menu_book_outlined, 'Lectura'),
    (Icons.search_rounded, 'Buscar'),
    (Icons.bookmark_border_rounded, 'Favoritos'),
    (Icons.abc_rounded, 'Palabras'),
    (Icons.edit_note_outlined, 'Cuaderno'),
  ];
  int _selectedIndex = 0;
  final Set<int> _visitedTabs = <int>{0};
  bool _focusReading = false;

  void _select(int index) {
    FocusManager.instance.primaryFocus?.unfocus();
    if (_selectedIndex == index) return;
    setState(() {
      _visitedTabs.add(index);
      _selectedIndex = index;
    });
  }

  // Reserve space for the widest selected label so switching tabs never
  // changes the layout. Icon-only destinations keep tooltips and semantics.
  bool _labelsFit(BuildContext context, double width) {
    final style = NavigationBarTheme.of(context).labelTextStyle!
        .resolve({WidgetState.selected});
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    );
    try {
      for (final (_, label) in _sections) {
        painter.text = TextSpan(text: label, style: style);
        painter.layout();
        if (painter.width + 10 > width / _sections.length ||
            painter.height > 22) {
          return false;
        }
      }
      return true;
    } finally {
      painter.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _selectedIndex == 0 && !_focusReading,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (!didPop && (_selectedIndex != 0 || _focusReading)) {
          setState(() {
            _selectedIndex = 0;
            _focusReading = false;
          });
        }
      },
      child: Scaffold(
        drawerEnableOpenDragGesture: false,
        drawer: _focusReading
            ? null
            : LibraryMenu(
                dictionary: () => _select(3),
                focus: () {
                  _select(0);
                  setState(() => _focusReading = true);
                },
                open: _openReference,
              ),
        body: IndexedStack(
          index: _selectedIndex,
          children: <Widget>[
            ReadingScreen(
              focusMode: _focusReading,
              onToggleFocus: () =>
                  setState(() => _focusReading = !_focusReading),
            ),
            if (_visitedTabs.contains(1))
              SearchScreen(onOpenReference: _openReference)
            else
              const SizedBox.shrink(),
            if (_visitedTabs.contains(2))
              FavoritesScreen(onOpenReference: _openReference)
            else
              const SizedBox.shrink(),
            if (_visitedTabs.contains(3))
              WordsScreen(onOpenReference: _openReference)
            else
              const SizedBox.shrink(),
            if (_visitedTabs.contains(4))
              NotebookScreen(onOpenReference: _openReference)
            else
              const SizedBox.shrink(),
          ],
        ),
        bottomNavigationBar: _focusReading
            ? null
            : SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: LayoutBuilder(
                      builder: (context, constraints) => NavigationBar(
                        labelBehavior: _labelsFit(context, constraints.maxWidth)
                            ? NavigationDestinationLabelBehavior.alwaysShow
                            : NavigationDestinationLabelBehavior.alwaysHide,
                        animationDuration:
                            MediaQuery.disableAnimationsOf(context)
                            ? Duration.zero
                            : const Duration(milliseconds: 240),
                        selectedIndex: _selectedIndex,
                        onDestinationSelected: _select,
                        destinations: [
                          for (final (index, section) in _sections.indexed)
                            NavigationDestination(
                              icon: AnimatedScale(
                                scale: index == _selectedIndex ? 1.16 : 1,
                                duration:
                                    MediaQuery.disableAnimationsOf(context)
                                    ? Duration.zero
                                    : const Duration(milliseconds: 240),
                                curve: Curves.easeOutBack,
                                child: AnimatedSlide(
                                  offset: index == _selectedIndex
                                      ? const Offset(0, -0.06)
                                      : Offset.zero,
                                  duration:
                                      MediaQuery.disableAnimationsOf(context)
                                      ? Duration.zero
                                      : const Duration(milliseconds: 200),
                                  curve: Curves.easeOutCubic,
                                  child: Icon(
                                    section.$1,
                                    size: index == 3 ? 30 : 23,
                                  ),
                                ),
                              ),

                              label: section.$2,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  void _openReference(
    BibleReference reference, {
    Iterable<int> additionalVerses = const [],
  }) {
    if (!mounted) return;
    final ReadingController reading = context.read<ReadingController>();
    if (!reading.openReference(reference, additionalVerses: additionalVerses)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${reference.chapterLabel} no está disponible en el texto actual.',
          ),
        ),
      );
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _selectedIndex = 0);
  }
}
