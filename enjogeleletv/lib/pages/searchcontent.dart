import 'package:enjogerere/widget/tv_dwell_focus.dart';
import 'package:enjogerere/utils/tv_anchor_scroll.dart';
import 'package:enjogerere/utils/tv_browse_presentation.dart';
import 'package:enjogerere/services/tv_presentation.dart';
import 'package:enjogerere/provider/sectiondataprovider.dart';
import 'package:enjogerere/pages/tvvideosbyid.dart';
import 'package:enjogerere/widget/tv_catalogue_grid.dart';
import 'package:enjogerere/services/tv_search_history.dart';
import 'package:enjogerere/widget/tv_focus_hero.dart';
import 'package:enjogerere/utils/tv_images.dart';
import 'package:enjogerere/provider/homeprovider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:enjogerere/utils/tv_remote_keys.dart';
import 'dart:async';

import 'package:enjogerere/model/searchmodel.dart';
import 'package:enjogerere/pages/tvmoviedetails.dart';
import 'package:enjogerere/pages/tvshowdetails.dart';
import 'package:enjogerere/provider/searchprovider.dart';
import 'package:enjogerere/utils/constant.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:sidebarx/sidebarx.dart';
import 'package:enjogerere/pages/home.dart';

const _searchBlue = Color(0xFF91BDFF);
const _searchBackground = Color(0xff080f18);

// ─────────────────────────────────────────────────────────────────────────────
// Search uses landscape artwork and a compact remote keyboard.
// ─────────────────────────────────────────────────────────────────────────────

// ─────────────────────────────────────────────────────────────────────────────
// ZONE  — which area owns D-pad focus
// ─────────────────────────────────────────────────────────────────────────────

enum _Zone { home, input, keyboard, suggestions, categories, grid }

// ─────────────────────────────────────────────────────────────────────────────

/// Remove repeated API records by stable content identity, not poster or name.
/// Separate parts and VJ variations retain their independent catalogue IDs.
List<Result> tvUniqueSearchResults(Iterable<Result> source) {
  final seen=<String>{};
  return [for(final item in source)
    if(item.id==null||seen.add('${item.videoType}:${item.id}'))item];
}

class SearchContent extends StatefulWidget {
  final SidebarXController controller;
  const SearchContent({super.key, required this.controller});

  @override
  State<SearchContent> createState() => _SearchContentState();
}

class _SearchContentState extends State<SearchContent> {
  // ── Text ────────────────────────────────────────────────────────────────────
  final TextEditingController _searchCtrl = TextEditingController();

  // ── Scroll ──────────────────────────────────────────────────────────────────

  // ── Focus nodes — one per zone ──────────────────────────────────────────────
  final FocusNode _inputFocus = FocusNode();
  final FocusNode _keyboardFocus = FocusNode();
  final FocusNode _gridFocus = FocusNode();
  final FocusNode _categoryFocus = FocusNode();
  final FocusNode _suggestionFocus = FocusNode();
  final FocusNode _homeFocus = FocusNode();
  int _suggestionIndex = 0, _categoryIndex = 0;
  final _historyStore = TvSearchHistory();
  final _idleScroll = TvAnchorScroll();
  List<String> _history = [], _prompts = [];
  String? _loadedScope, _loadingScope, _promptsScope;
  int _initialGeneration = 0;
  bool _deleteHistory = false;
  String get _scope =>
      '${Constant.userID ?? 'guest'}:${Constant.userIsKid == true ? 'kids' : 'adult'}';
  List<_SearchChoice> get _choices {
    final query = _searchCtrl.text.trim().toLowerCase();
    final history = _loadedScope == _scope ? _history : <String>[];
    final presentation = TvPresentationScope.of(context);
    final groups = <String, List<_SearchChoice>>{
      'history': [
        for (final term in history
            .where((q) => query.isEmpty || q.toLowerCase().contains(query)))
          _SearchChoice(term, history: true),
        if (history.isNotEmpty && query.isEmpty)
          const _SearchChoice('Clear search history', clear: true),
      ],
      'editorial': [
        for (final term in (_promptsScope == _scope ? _prompts : <String>[])
            .where((q) => query.isEmpty || q.toLowerCase().contains(query)))
          _SearchChoice(term)
      ],
    };
    return [
      for (final group
          in presentation?.order('search') ?? ['history', 'editorial'])
        if (presentation?.visible('search.$group') ?? true)
          ...(groups[group] ?? <_SearchChoice>[])
    ];
  }

  Future<void> _loadInitial() async {
    final scope = _scope, epoch = ++_initialGeneration;
    _loadingScope = scope;
    List<String> history = [], prompts = [];
    try {
      history = await _historyStore.read(scope);
    } catch (_) {}
    if (!mounted || scope != _scope || epoch != _initialGeneration) return;
    setState(() {
      _history = history;
      _loadedScope = scope;
    });
    try {
      prompts =
          await _provider.discoveryLoader().timeout(const Duration(seconds: 8));
    } catch (_) {}
    if (!mounted || scope != _scope || epoch != _initialGeneration) return;
    setState(() {
      _history = history;
      _prompts = prompts;
      _promptsScope = scope;
      _loadedScope = scope;
      _loadingScope = null;
      _suggestionIndex = 0;
      _deleteHistory = false;
    });
  }

  Future<void> _remember(String query) async {
    final scope = _scope;
    try {
      await _historyStore.remember(scope, query);
      final values = await _historyStore.read(scope);
      if (mounted && scope == _scope)
        setState(() {
          _history = values;
          _loadedScope = scope;
        });
    } catch (_) {}
  }

  Future<void> _choose(_SearchChoice choice) async {
    if (choice.clear || (_deleteHistory && choice.history)) {
      final scope = _scope;
      try {
        if (choice.clear)
          await _historyStore.clear(scope);
        else
          await _historyStore.remove(scope, choice.label);
        final values = await _historyStore.read(scope);
        if (mounted && scope == _scope)
          setState(() {
            _history = values;
            _deleteHistory = false;
            _suggestionIndex = 0;
          });
      } catch (_) {}
      if (mounted && _choices.isEmpty) _returnKeyboard();
      return;
    }
    _searchCtrl.text = choice.label;
    setState(() => _deleteHistory = false);
    await _doSearch(choice.label);
  }

  // ── Active zone ─────────────────────────────────────────────────────────────
  _Zone _zone = _Zone.keyboard;

  // ── Keyboard cursor ─────────────────────────────────────────────────────────
  int _kRow = 0;
  int _kCol = 0;

  // Three landscape character rows, plus one clearly separated action row.
  static const _kRows = [
    ['a', 'b', 'c', 'd', 'e', 'f'],
    ['g', 'h', 'i', 'j', 'k', 'l'],
    ['m', 'n', 'o', 'p', 'q', 'r'],
    ['s', 't', 'u', 'v', 'w', 'x'],
    ['y', 'z', '1', '2', '3', '4'],
    ['5', '6', '7', '8', '9', '0'],
    ['SPACE', '⌫', 'CLEAR'],
  ];

  double _keyHeight = 32;
  bool _openingDetails = false;
  int _lastResult = 0;

  // ── Search debounce ─────────────────────────────────────────────────────────
  Timer? _debounce,_startupFocus;
  late SearchProvider _provider;
  HomeProvider? _home;bool _restoreQueued=false;
  void _restoreRemote() {
    if (!mounted || _restoreQueued ||
        _home?.isSidebarExpanded != 1 ||
        _home?.contentFocusNode.hasPrimaryFocus != true) return;
    _restoreQueued=true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _restoreQueued=false;
      if (!mounted || _home?.contentFocusNode.hasPrimaryFocus != true ||
          _home?.isSidebarExpanded != 1 ||
          ModalRoute.of(context)?.isCurrent == false) return;
      switch (_zone) {
        case _Zone.home:
          _homeFocus.requestFocus();
        case _Zone.input:
          _inputFocus.requestFocus();
        case _Zone.grid:
          _gridFocus.requestFocus();
        case _Zone.categories:
          _categoryFocus.requestFocus();
        case _Zone.suggestions:
          _suggestionFocus.requestFocus();
        default:
          _keyboardFocus.requestFocus();
      }
    });
  }

  // ─────────────────────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    _provider = context.read<SearchProvider>();
    try {
      _home = context.read<HomeProvider>();
      _home!.addListener(_restoreRemote);
    } catch (_) {}

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _provider.initsearch();
      _loadInitial();
      _startupFocus=Timer(const Duration(milliseconds: 80), () {
        if (mounted && ModalRoute.of(context)?.isCurrent != false && ![_homeFocus,_inputFocus,_gridFocus,_categoryFocus,_suggestionFocus].any((node)=>node.hasFocus))
          _keyboardFocus.requestFocus();
      });
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _startupFocus?.cancel();
    _provider.releasePage();
    _home?.removeListener(_restoreRemote);
    ++_initialGeneration;
    _idleScroll.dispose();
    TvImagePreloader.cancel(this);
    _inputFocus.dispose();
    _keyboardFocus.dispose();
    _gridFocus.dispose();
    _suggestionFocus.dispose();
    _homeFocus.dispose();
    _searchCtrl.dispose();
    _categoryFocus.dispose();
    super.dispose();
  }

  // ─── Keyboard helpers ────────────────────────────────────────────────────────

  int _rowLen(int row) => _kRows[row].length;
  void _moveKeyboardRow(int delta) {
    final next = (_kRow + delta).clamp(0, _kRows.length - 1);
    final column = ((_kCol + .5) * _rowLen(next) / _rowLen(_kRow)).floor();
    setState(() {
      _kCol = column.clamp(0, _rowLen(next) - 1);
      _kRow = next;
    });
  }

  void _triggerKey(String key) {
    if (key == '⌫') {
      if (_searchCtrl.text.isNotEmpty) {
        setState(() {
          _searchCtrl.text = _searchCtrl.text.characters.skipLast(1).toString();
        });
        _scheduleSearch(_searchCtrl.text);
      }
      return;
    }
    if (key == 'CLEAR') {
      setState(() => _searchCtrl.text = '');
      _scheduleSearch('');
      return;
    }
    if (key == 'SPACE') {
      setState(() => _searchCtrl.text += ' ');
      _scheduleSearch(_searchCtrl.text);
      return;
    }
    // Regular character
    setState(() => _searchCtrl.text += key);
    _scheduleSearch(_searchCtrl.text);
  }

  void _scheduleSearch(String value) {
    _lastResult = 0;
    _suggestionIndex = 0;
    _deleteHistory = false;
    if (_zone != _Zone.keyboard) setState(() => _zone = _Zone.keyboard);
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _provider.prepareQuery(value);
    _debounce = Timer(
      const Duration(milliseconds: 280),
      () {
        if (mounted &&
            !_openingDetails &&
            ModalRoute.of(context)?.isCurrent != false) _provider.search(value);
      },
    );
  }

  Future<void> _doSearch(String value) async {
    _debounce?.cancel();
    unawaited(_remember(value));
    final scope = _scope;
    await _provider.search(value);
    if (!mounted ||
        scope != _scope ||
        _openingDetails ||
        ModalRoute.of(context)?.isCurrent == false ||
        _searchCtrl.text.trim() != value.trim()) return;
    final list = _provider.searchModel.result ?? [];
    if (list.isNotEmpty) {
      _provider.setfocusIndex(0);
      setState(() => _zone = _Zone.grid);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _gridFocus.requestFocus();
      });
    }
  }

  // ─── D-pad handler: KEYBOARD zone ────────────────────────────────────────────

  KeyEventResult _handleKeyboardKey(FocusNode node, KeyEvent event) {
    if (_inputFocus.hasFocus) return KeyEventResult.ignored;
    if (ModalRoute.of(context)?.isCurrent == false)
      return KeyEventResult.ignored;
    if (event is! KeyDownEvent && event is! KeyRepeatEvent)
      return KeyEventResult.ignored;
    if (event is KeyRepeatEvent && !isTvArrow(event.logicalKey))
      return KeyEventResult.handled;
    final key = event.logicalKey;
    if (event is KeyDownEvent &&
        event.character != null &&
        event.character!.isNotEmpty &&
        event.character!.runes.every((r) => r >= 32 && r != 127) &&
        !HardwareKeyboard.instance.isControlPressed &&
        !HardwareKeyboard.instance.isAltPressed &&
        !HardwareKeyboard.instance.isMetaPressed) {
      _triggerKey(event.character!);
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.backspace) {
      _triggerKey('⌫');
      return KeyEventResult.handled;
    }
    if (isTvActivate(key)) {
      _triggerKey(_kRows[_kRow][_kCol]);
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowRight) {
      if (_kCol < _rowLen(_kRow) - 1) {
        setState(() {
          _kCol++;
        });
      } else {
        if (_searchCtrl.text.trim().isEmpty && _hasCategories) {
          setState(() => _zone = _Zone.categories);
          _categoryFocus.requestFocus();
          return KeyEventResult.handled;
        }
        final list = _provider.searchModel.result ?? [];
        if (_provider.lastQuery.length < 2 && _choices.isNotEmpty) {
          setState(() {
            _zone = _Zone.suggestions;
            _suggestionIndex = 0;
            _deleteHistory = false;
          });
          _suggestionFocus.requestFocus();
          return KeyEventResult.handled;
        }
        if (list.isEmpty && _provider.error != null) {
          setState(() => _zone = _Zone.grid);
          _gridFocus.requestFocus();
        }
        if (list.isNotEmpty) {
          unawaited(_remember(_searchCtrl.text));
          _provider.setfocusIndex(_lastResult.clamp(0, list.length - 1));
          setState(() => _zone = _Zone.grid);
          _gridFocus.requestFocus();
        }
      }
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowLeft) {
      if (_kCol > 0) {
        setState(() {
          _kCol--;
        });
        return KeyEventResult.handled;
      }
      setState(() => _zone = _Zone.home);
      _homeFocus.requestFocus();
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowDown) {
      if (_kRow < _kRows.length - 1) {
        _moveKeyboardRow(1);
      } else {
        _enterContent();
      }
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowUp) {
      if (_kRow == 0) {
        setState(() => _zone = _Zone.input);
        _inputFocus.requestFocus();
        return KeyEventResult.handled;
      }
      if (_kRow > 0) {
        _moveKeyboardRow(-1);
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }

    if (key == LogicalKeyboardKey.goBack || key == LogicalKeyboardKey.escape) {
      if (_searchCtrl.text.isNotEmpty) {
        _searchCtrl.clear();
        _scheduleSearch('');
        setState(() {});
      } else {
        setState(() => _zone = _Zone.home);
        _homeFocus.requestFocus();
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  KeyEventResult _handleGridKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent || ModalRoute.of(context)?.isCurrent == false)
      return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.arrowLeft ||
        event.logicalKey == LogicalKeyboardKey.arrowUp ||
        event.logicalKey == LogicalKeyboardKey.goBack ||
        event.logicalKey == LogicalKeyboardKey.escape) {
      _returnKeyboard();
      return KeyEventResult.handled;
    }
    if (isTvConfirm(event.logicalKey)) {
      _doSearch(_searchCtrl.text);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _returnKeyboard() {
    _lastResult = _provider.focusIndex < 0 ? 0 : _provider.focusIndex;
    setState(() => _zone = _Zone.keyboard);
    _keyboardFocus.requestFocus();
  }

  void _enterContent() {
    if (_searchCtrl.text.trim().isEmpty) {
      if (_hasCategories) {
        setState(() => _zone = _Zone.categories);
        _categoryFocus.requestFocus();
      } else if (_choices.isNotEmpty) {
        setState(() => _zone = _Zone.suggestions);
        _suggestionFocus.requestFocus();
      }
    } else if ((_provider.searchModel.result?.isNotEmpty ?? false) ||
        _provider.error != null) {
      setState(() => _zone = _Zone.grid);
      _gridFocus.requestFocus();
    }
  }

  bool get _hasCategories {
    try {
      return context.read<SectionDataProvider>().sectionListModel.result?.any(
              (r) =>
                  r.videoType == Constant.genresType ||
                  r.videoType == Constant.languageType) ==
          true;
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<SearchProvider>();
    if ((_promptsScope != null || _loadingScope != null) &&
        _promptsScope != _scope &&
        _loadingScope != _scope)
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _loadingScope != _scope) _loadInitial();
      });
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (_zone == _Zone.home) {
          _goHome();
        } else if (_zone != _Zone.keyboard) {
          _returnKeyboard();
        } else if (_searchCtrl.text.isNotEmpty) {
          _searchCtrl.clear();
          _scheduleSearch('');
          setState(() {});
        } else {
          setState(() => _zone = _Zone.home);
          _homeFocus.requestFocus();
        }
      },
      child: Scaffold(
        backgroundColor: tvUiColor(context, 'background', _searchBackground),
        resizeToAvoidBottomInset: false,
        body: Stack(fit: StackFit.expand, children: [
          TvArtworkBackdrop(image: _backgroundFor(p)),
          SafeArea(child: LayoutBuilder(builder: (context, constraints) {
            final scale = (constraints.maxHeight / 540).clamp(0.7, 2.0);
            _keyHeight = 32 * scale;
            return Padding(
              padding: EdgeInsets.fromLTRB(
                  72 * scale, 38 * scale, 20 * scale, 14 * scale),
              child:
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(
                  key: const ValueKey('search-keyboard-column'),
                  width: constraints.maxWidth * 0.23,
                  child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Focus(
                              key: const ValueKey('search-home-focus'),
                              focusNode: _homeFocus,
                              onKeyEvent: (_, event) {
                                if (ModalRoute.of(context)?.isCurrent == false)
                                  return KeyEventResult.ignored;
                                if (event is KeyDownEvent &&
                                    (isTvConfirm(event.logicalKey))) {
                                  _goHome();
                                  return KeyEventResult.handled;
                                }
                                if (event is KeyDownEvent &&
                                    (event.logicalKey ==
                                            LogicalKeyboardKey.arrowUp ||
                                        event.logicalKey ==
                                            LogicalKeyboardKey.arrowDown ||
                                        event.logicalKey ==
                                            LogicalKeyboardKey.arrowRight)) {
                                  setState(() => _zone = _Zone.input);
                                  _inputFocus.requestFocus();
                                  return KeyEventResult.handled;
                                }
                                if (event is KeyDownEvent &&
                                    isTvArrow(event.logicalKey))
                                  return KeyEventResult.handled;
                                return KeyEventResult.ignored;
                              },
                              onFocusChange: (_) {
                                if (mounted) setState(() {});
                              },
                              child: GestureDetector(
                                onTap: _goHome,
                                child: Semantics(
                                    button: true,
                                    label: 'Back',
                                    child: TvDwellFocus(
                                        focused: _homeFocus.hasFocus,
                                        child: Container(
                                          padding: const EdgeInsets.all(4),
                                          decoration: BoxDecoration(
                                              color: Colors.transparent,
                                              borderRadius: BorderRadius.zero),
                                          child: Icon(Icons.arrow_back_rounded,
                                              size: 14,
                                              color: _homeFocus.hasFocus
                                                  ? Colors.white
                                                  : Colors.white54),
                                        ))),
                              ),
                            ),
                            const SizedBox(height: 8),
                            _buildSearchDisplay(),
                            SizedBox(height: 6 * scale),
                            Focus(
                              key: const ValueKey('search-keyboard-focus'),
                              focusNode: _keyboardFocus,
                              onKeyEvent: _handleKeyboardKey,
                              skipTraversal: true,
                              onFocusChange: (_) {
                                if (mounted) setState(() {});
                              },
                              child: _buildKeyboard(),
                            ),
                            SizedBox(height: 9 * scale),
                            SizedBox(height: 7 * scale),
                          ])),
                ),
                SizedBox(width: 24 * scale),
                Expanded(
                    child: _searchCtrl.text.trim().isEmpty
                        ? _discovery(p, scale)
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                                Text('Top results',
                                    style: tvUiTextStyle(context,'search.results',GoogleFonts.inter(
                                        color: Colors.white60, fontSize: 13))),
                                const SizedBox(height: 12),
                                Expanded(
                                    child: (p.searchModel.result?.isEmpty ??
                                            true)
                                        ? Focus(
                                            focusNode: _gridFocus,
                                            onKeyEvent: _handleGridKey,
                                            child: _searchResult())
                                        : TvCatalogueGrid(
                                            presentationPage: 'search_results',
                                            externalBackdrop: true,
                                            columns: 3,
                                            boundedRows: true,
                                            dwellGlow: true,
                                            heroOnFocusOnly: true,
                                            focusNode: _gridFocus,
                                            onIndexChanged: (i) {
                                              p.setfocusIndex(i);
                                              setState(() {});
                                            },
                                            onExitUp: _returnKeyboard,
                                            onExitBack: _returnKeyboard,
                                            onExitLeft: () {
                                              setState(
                                                  () => _zone = _Zone.keyboard);
                                              _keyboardFocus.requestFocus();
                                            },
                                            items: [
                                              for (final item
                                                  in tvUniqueSearchResults(p.searchModel.result ??
                                                      <Result>[]))
                                                TvGridItem(
                                                    id:
                                                        '${item.videoType}:${item.id}',
                                                    title: item.name ?? '',titleLogo:item.tvMetadata.titleLogo,metadata:item.tvMetadata,
                                                    vjName:
                                                        item.tvMetadata.vjName,
                                                    image: tvFirstArtwork([
                                                      item.tvMetadata.posterArtwork,
                                                      item.landscape,
                                                      item.thumbnail
                                                    ]),
                                                    fallbackImage: tvFirstArtwork([item.thumbnail,item.landscape]),
                                                    description:
                                                        item.description ?? '',
                                                    onPressed: () =>
                                                        _openDetails(item))
                                            ],
                                            onEnd: () => p.search(p.lastQuery,
                                                isLoadMore: true))),
                                if (p.loading) const LinearProgressIndicator(),
                              ])),
              ]),
            );
          })),
        ]),
      ),
    );
  }

  String _backgroundFor(SearchProvider p) {
    final items = p.searchModel.result ?? <Result>[];
    if (_searchCtrl.text.trim().isNotEmpty && items.isNotEmpty) {
      final item = items[p.focusIndex.clamp(0, items.length - 1)];
      return tvFirstArtwork([item.landscape, item.thumbnail]);
    }
    if (_zone == _Zone.categories) {
      try {
        final rows =
            context.read<SectionDataProvider>().sectionListModel.result ?? [];
        final images = [
          for (final row in rows)
            if (row.videoType == Constant.genresType ||
                row.videoType == Constant.languageType)
              for (final item in row.data ?? [])
                TvBrowsePresentation.forItem(item, row.videoType).image
        ];
        if (images.isNotEmpty)
          return images[_categoryIndex.clamp(0, images.length - 1)];
      } catch (_) {}
    }
    return '';
  }

  Widget _discovery(SearchProvider p, double scale) {
    SectionDataProvider? sections;
    try {
      sections = context.watch<SectionDataProvider>();
    } catch (_) {}
    final categories = [
      for (final row in sections?.sectionListModel.result ?? [])
        if (row.videoType == Constant.genresType ||
            row.videoType == Constant.languageType)
          row
    ];
    if (categories.isEmpty) return _buildSuggestions(p, scale);
    final rail = TvCatalogueGrid(
        key: const ValueKey('search-categories'),
        focusNode: _categoryFocus,
        showHero: false,
        dwellGlow: true,
        heroOnFocusOnly: true,
        externalBackdrop: true,
        onIndexChanged: (i) {
          setState(() => _categoryIndex = i);
        },
        onExitLeft: _returnKeyboard,
        onExitUp: _returnKeyboard,
        onExitBack: _returnKeyboard,
        onExitDown: () {
          if (_choices.isNotEmpty) {
            setState(() => _zone = _Zone.suggestions);
            _suggestionFocus.requestFocus();
          }
        },
        items: [
          for (final row in categories)
            for (final item in row.data ?? [])
              TvGridItem(
                  id: '${row.videoType}:${item.id}',tagSection:'${row.id}',
                  title: item.name ?? '',titleLogo:item.tvMetadata.titleLogo,metadata:item.tvMetadata,
                  image:
                      TvBrowsePresentation.forItem(item, row.videoType).image,
                  containArtwork:false,
                  description: TvBrowsePresentation.forItem(item, row.videoType)
                      .description,
                  onPressed: () async {
                    await Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => TVVideosByID(
                                item.id ?? 0,
                                row.typeId ?? 0,
                                item.name ?? '',
                                item.id ?? 0,
                                row.videoType == Constant.genresType
                                    ? 'ByCategory'
                                    : 'ByLanguage',
                                controller: widget.controller)));
                    if (mounted) {
                      setState(() => _zone = _Zone.categories);
                      _categoryFocus.requestFocus();
                    }
                  })
        ]);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Categories',
          style: tvUiTextStyle(context,'search.categories',GoogleFonts.inter(color: Colors.white60, fontSize: 13))),
      SizedBox(height: 190 * scale, child: rail),
      if (_choices.isNotEmpty) Expanded(child: _buildSuggestions(p, scale)),
    ]);
  }

  Widget _buildSuggestions(SearchProvider p, double scale) {
    final choices = _choices;
    if (choices.isEmpty) return const Align(alignment:Alignment.topLeft,child:Padding(padding:EdgeInsets.only(top:12),child:Text('Find a movie, series or VJ using the keyboard.',style:TextStyle(color:Colors.white60,fontSize:14))));
    return Focus(
        key: const ValueKey('search-history-focus'),
        focusNode: _suggestionFocus,
        skipTraversal: true,
        onKeyEvent: (_, event) {
          if (ModalRoute.of(context)?.isCurrent == false)
            return KeyEventResult.ignored;
          if (event is! KeyDownEvent && event is! KeyRepeatEvent)
            return KeyEventResult.ignored;
          final key = event.logicalKey;
          if (event is KeyRepeatEvent && !isTvArrow(key))
            return KeyEventResult.handled;
          final index = _suggestionIndex.clamp(0, choices.length - 1);
          if (isTvConfirm(key)) {
            _choose(choices[index]);
          } else if (key == LogicalKeyboardKey.arrowDown ||
              key == LogicalKeyboardKey.arrowUp) {
            if (key == LogicalKeyboardKey.arrowUp && index == 0) {
              if (_hasCategories) {
                setState(() => _zone = _Zone.categories);
                _categoryFocus.requestFocus();
              } else {
                _returnKeyboard();
              }
              return KeyEventResult.handled;
            }
            setState(() {
              _suggestionIndex =
                  (index + (key == LogicalKeyboardKey.arrowDown ? 1 : -1))
                      .clamp(0, choices.length - 1);
              _deleteHistory = false;
            });
            _idleScroll.align(_suggestionIndex * 56.0,
                reducedMotion: MediaQuery.disableAnimationsOf(context));
          } else if (key == LogicalKeyboardKey.arrowRight &&
              choices[index].history) {
            setState(() => _deleteHistory = true);
          } else if (key == LogicalKeyboardKey.arrowLeft && _deleteHistory) {
            setState(() => _deleteHistory = false);
          } else if (key == LogicalKeyboardKey.arrowLeft ||
              key == LogicalKeyboardKey.goBack ||
              key == LogicalKeyboardKey.escape) {
            setState(() => _zone = _Zone.keyboard);
            _keyboardFocus.requestFocus();
          } else {
            return KeyEventResult.ignored;
          }
          return KeyEventResult.handled;
        },
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Wrap(spacing: 24, children: [
                if (choices.any((c) => c.history))
                  Text('Recent searches',
                      style: tvUiTextStyle(context,'search.history',GoogleFonts.inter(
                          color: Colors.white54,
                          fontSize: 12,
                          fontWeight: FontWeight.w500))),
                if (choices.any((c) => !c.history && !c.clear))
                  Text('Explore',
                      style: tvUiTextStyle(context,'search.history',GoogleFonts.inter(
                          color: Colors.white54,
                          fontSize: 12,
                          fontWeight: FontWeight.w500)))
              ])),
          Expanded(
              child: Stack(children: [
            Positioned.fill(
                child: ListView.builder(
                    controller: _idleScroll,
                    physics: const NeverScrollableScrollPhysics(),
                    itemExtent: 56,
                    padding: EdgeInsets.only(
                        bottom: MediaQuery.sizeOf(context).height),
                    itemCount: choices.length,
                    itemBuilder: (context, i) {
                      final choice = choices[i],
                          selected = _zone == _Zone.suggestions &&
                              _suggestionFocus.hasFocus &&
                              _suggestionIndex == i;
                      return Semantics(
                          button: true,
                          label: choice.label,
                          focused: selected,
                          child: GestureDetector(
                              onTap: () => _choose(choice),
                              child: TvDwellFocus(
                                  focused: selected,
                                  identity: '${choice.label}:$_deleteHistory',
                                  child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8),
                                      child: Row(children: [
                                        Icon(
                                            choice.clear
                                                ? Icons.delete_outline
                                                : choice.history
                                                    ? Icons.history
                                                    : Icons.north_east_rounded,
                                            color: selected
                                                ? Colors.white
                                                : Colors.white54,
                                            size: 17),
                                        const SizedBox(width: 10),
                                        Expanded(
                                            child: Text(choice.label,
                                                softWrap: true,
                                                maxLines: 2,
                                                style: tvUiTextStyle(context,'search.history',GoogleFonts.inter(
                                                    color: selected
                                                        ? Colors.white
                                                        : const Color(
                                                            0xffbec9d5),
                                                    fontSize: 12,
                                                    fontWeight: selected
                                                        ? FontWeight.w600
                                                        : FontWeight.w400)))),
                                        if (choice.history)
                                          Semantics(
                                              button: true,
                                              label:
                                                  'Remove ${choice.label} from history',
                                              child: GestureDetector(
                                                  onTap: () {
                                                    _deleteHistory = true;
                                                    _choose(choice);
                                                  },
                                                  child: Padding(
                                                      padding:
                                                          const EdgeInsets.all(
                                                              8),
                                                      child: Icon(Icons.close,
                                                          size: 18,
                                                          color: selected &&
                                                                  _deleteHistory
                                                              ? Colors.white
                                                              : Colors
                                                                  .white38)))),
                                      ])))));
                    })),
            if (_zone == _Zone.suggestions)
              const Positioned(
                  left: 0,
                  right: 0,
                  top: 54,
                  height: 1,
                  child: ColoredBox(color: Colors.white70))
          ])),
        ]));
  }

  Widget _buildSearchDisplay() {
    return Focus(
      key: const ValueKey('search-input-focus'),
      focusNode: _inputFocus,
      onFocusChange: (_) {
        if (mounted) setState(() {});
      },
      onKeyEvent: (_, event) {
        if (ModalRoute.of(context)?.isCurrent == false ||
            event is! KeyDownEvent) return KeyEventResult.ignored;
        final key = event.logicalKey;
        if (isTvConfirm(key) ||
            key == LogicalKeyboardKey.arrowDown) {
          _returnKeyboard();
          return KeyEventResult.handled;
        }
        if (key == LogicalKeyboardKey.arrowUp ||
            key == LogicalKeyboardKey.arrowLeft) {
          setState(() => _zone = _Zone.home);
          _homeFocus.requestFocus();
          return KeyEventResult.handled;
        }
        if (key == LogicalKeyboardKey.arrowRight) {
          _enterContent();
          return KeyEventResult.handled;
        }
        if (event.character?.isNotEmpty == true) {
          _triggerKey(event.character!);
          _returnKeyboard();
          return KeyEventResult.handled;
        }
        if (key == LogicalKeyboardKey.backspace) {
          _triggerKey('⌫');
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: TvDwellFocus(
          focused: _inputFocus.hasFocus,
          child: TextField(
            key: const ValueKey('search-input'),
            readOnly: true,
            showCursor: true,
            onTap: _returnKeyboard,
            controller: _searchCtrl,
            canRequestFocus: false,
            textInputAction: TextInputAction.search,
            style: tvUiTextStyle(context,'search.input',GoogleFonts.inter(
                color: Colors.white,
                fontSize: _keyHeight * .55,
                fontWeight: FontWeight.w600)),
            decoration: InputDecoration(
                border: const UnderlineInputBorder(borderSide: BorderSide(color: Colors.white38)),
                enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Colors.white38)),
                isDense: true,
                contentPadding:
                    const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
                hintText: 'Search titles or VJs',
                hintStyle: tvUiTextStyle(context,'search.input',GoogleFonts.inter(color: Colors.white54,fontSize: _keyHeight * .48))),
          )),
    );
  }

  Widget _buildKeyboard() {
    return Column(mainAxisSize: MainAxisSize.min, children: [
      for (var row = 0; row < _kRows.length; row++)
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(children: [
            for (var col = 0; col < _kRows[row].length; col++)
              Expanded(child: _buildKey(row, col)),
          ]),
        ),
    ]);
  }

  Widget _buildKey(int row, int col) {
    final label = _kRows[row][col];
    final focused = _keyboardFocus.hasFocus &&
        _zone == _Zone.keyboard &&
        _kRow == row &&
        _kCol == col;
    final action = row == _kRows.length - 1;
    final name = label == '⌫'
        ? 'Delete character'
        : label == 'SPACE'
            ? 'Space'
            : label == 'CLEAR'
                ? 'Clear search'
                : label;
    return Semantics(
      button: true,
      label: name,
      focused: focused,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () {
          setState(() {
            _kRow = row;
            _kCol = col;
            _zone = _Zone.keyboard;
          });
          _keyboardFocus.requestFocus();
          _triggerKey(label);
        },
        child: TvDwellFocus(
            focused: focused,
            identity: label,
            child: AnimatedContainer(
              key: ValueKey('search-key-$label'),
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 100),
              height: _keyHeight,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: focused
                    ? _searchBlue
                    : action
                        ? const Color(0xFF232735)
                        : const Color(0xff1b2939),
                borderRadius: BorderRadius.circular(6),
              ),
              child: label == 'SPACE' || label == '⌫'
                  ? Icon(
                      label == 'SPACE'
                          ? Icons.space_bar
                          : Icons.backspace_outlined,
                      size: _keyHeight * 0.55,
                      color: focused ? _searchBackground : Colors.white70)
                  : Text(label == 'CLEAR' ? 'Clear' : label.toUpperCase(),
                      style: tvUiTextStyle(context,'search.keyboard',GoogleFonts.inter(
                        color: focused ? _searchBackground : Colors.white70,
                        fontSize: _keyHeight * (action ? 0.43 : 0.55),
                        fontWeight: focused ? FontWeight.w700 : FontWeight.w500,
                      ))),
            )),
      ),
    );
  }

  Widget _message(String title, String detail, {bool retry = false}) {
    return Center(
        child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(title,
            textAlign: TextAlign.center,
            style: tvUiTextStyle(context,'search.messages',GoogleFonts.inter(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w600))),
        const SizedBox(height: 12),
        Text(detail,
            textAlign: TextAlign.center,
            style: tvUiTextStyle(context,'search.messages',GoogleFonts.inter(color: Colors.white60, fontSize: 15))),
        if (retry)
          Padding(
              padding: const EdgeInsets.only(top: 18),
              child: TextButton(
                onPressed: () => _doSearch(_searchCtrl.text),
                style: TextButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  foregroundColor: Colors.white,
                  side: BorderSide.none,
                ),
                child: Text('Try again',
                    style: tvUiTextStyle(context,'search.messages',GoogleFonts.inter(
                        color: Colors.white,
                        decoration: _zone == _Zone.grid
                            ? TextDecoration.underline
                            : TextDecoration.none))),
              )),
      ]),
    ));
  }

  Widget _searchResult() {
    final p = context.watch<SearchProvider>();
    final list = p.searchModel.result ?? [];
    if (p.lastQuery.length < 2) {
      return const SizedBox.shrink();
    }
    if (p.error != null && list.isEmpty) {
      return _message(
          'Search is unavailable', 'Check your connection and try again.',
          retry: true);
    }
    if (!p.loading && list.isEmpty) {
      return _message('No matches for “${p.lastQuery}”',
          'Try another title, a VJ name, or fewer words.');
    }
    return const Center(
        child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2)));
  }

  void _goHome() {
    try {
      final home = context.read<HomeProvider>();
      home.setSelectedTab(home.homePageIndex);
      widget.controller.selectIndex(home.homePageIndex);
      home.setSidebarExpanded(1);
      home.setContentFocusNode();
    } catch (_) {
      Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const Home(pageName: '')),
          (_) => false);
    }
  }

  // ─── Navigation ──────────────────────────────────────────────────────────────

  Future<void> _openDetails(Result item) async {
    if (!mounted || _openingDetails) return;
    final previousZone = _zone;
    unawaited(_remember(_searchCtrl.text));
    TvImagePreloader.warm(this, context, [
      TvImageSpec(tvFirstArtwork([item.landscape, item.thumbnail]),
          const Size(1280, 720))
    ]);

    final int videoType = item.videoType ?? 0;
    final int subType = item.subVideoType ?? 0;

    final bool isWrapped = videoType == Constant.genresType ||
        videoType == Constant.languageType ||
        videoType == Constant.upcomingContentType ||
        videoType == Constant.channelContentType ||
        videoType == Constant.continueWatchType;

    Widget? page;
    if (isWrapped && subType == 1) {
      page = TVMovieDetails(
        item.id ?? 0,
        subType,
        videoType,
        item.typeId ?? 0,
        controller: widget.controller,
        title: item.name,
        thumbnail: item.thumbnail,
        landscape: item.landscape,
      );
    } else if (isWrapped && subType == 2) {
      page = TVShowDetails(
        item.id ?? 0,
        subType,
        videoType,
        item.typeId ?? 0,
        controller: widget.controller,
        title: item.name,
        thumbnail: item.thumbnail,
        landscape: item.landscape,
      );
    } else if (videoType == Constant.showContentType) {
      page = TVShowDetails(
        item.id ?? 0,
        subType,
        videoType,
        item.typeId ?? 0,
        controller: widget.controller,
        title: item.name,
        thumbnail: item.thumbnail,
        landscape: item.landscape,
      );
    } else if (videoType == Constant.movieContentType) {
      page = TVMovieDetails(
        item.id ?? 0,
        subType,
        videoType,
        item.typeId ?? 0,
        controller: widget.controller,
        title: item.name,
        thumbnail: item.thumbnail,
        landscape: item.landscape,
      );
    }

    if (page != null) {
      _openingDetails = true;
      _debounce?.cancel();
      SystemChannels.textInput.invokeMethod<void>('TextInput.hide');
      try {
        await Navigator.push(context, MaterialPageRoute(builder: (_) => page!));
      } finally {
        _openingDetails = false;
      }
    }

    // Restore focus after returning
    if (mounted) {
      final p = context.read<SearchProvider>();
      Future.delayed(const Duration(milliseconds: 120), () {
        if (!mounted || ModalRoute.of(context)?.isCurrent == false) return;
        if (previousZone == _Zone.suggestions) {
          setState(() => _zone = _Zone.suggestions);
          _suggestionFocus.requestFocus();
        } else if (p.focusIndex >= 0) {
          setState(() => _zone = _Zone.grid);
          _gridFocus.requestFocus();
        } else {
          setState(() => _zone = _Zone.keyboard);
          _keyboardFocus.requestFocus();
        }
      });
    }
  }
}

class _SearchChoice {
  final String label;
  final bool history, clear;
  const _SearchChoice(this.label, {this.history = false, this.clear = false});
}
