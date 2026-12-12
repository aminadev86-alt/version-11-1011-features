import 'dart:async';

import 'package:avatar_glow/avatar_glow.dart';
import 'package:flutter_locales/flutter_locales.dart';
import 'package:flutter/material.dart';
import '../model/content_title_identity.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../model/phone_poster_decoration.dart';
import '../model/searchmodel.dart' as search;
import '../provider/findprovider.dart';
import '../routes/routes_constant.dart';
import '../shimmer/shimmerutils.dart';
import '../utils/adhelper.dart';
import '../utils/color.dart';
import '../utils/constant.dart';
import '../utils/phone_layout.dart';
import '../utils/dimens.dart';
import '../utils/loadingoverlay.dart';
import '../utils/utils.dart';
import '../widget/myimage.dart';
import '../widget/mynetworkimg.dart';
import '../widget/mytext.dart';
import '../widget/nodata.dart';
import '../widget/phone_poster_badge.dart';

/// A separate provider keeps the catalogue route from replacing global Search.
class ScopedCatalogueSearch extends StatelessWidget {
  const ScopedCatalogueSearch({super.key, required this.scope});

  final search.CatalogueSearchContext scope;

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (_) => FindProvider(),
    child: Find(viewFrom: '', scope: scope),
  );
}

class Find extends StatefulWidget {
  final String viewFrom;
  final search.CatalogueSearchContext? scope;
  const Find({super.key, required this.viewFrom, this.scope});

  @override
  State<Find> createState() => FindState();
}

class FindState extends State<Find> {
  late FindProvider findProvider;
  final SpeechToText _speechToText = SpeechToText();
  bool _speechStarting = false;
  final nestedScrollController = ScrollController();
  final searchController = TextEditingController();
  Timer? _searchDebounce;
  int _contentType = 0;
  search.CatalogueSearchMatch _match = search.CatalogueSearchMatch.title;

  Future<void> _search(String query, int page) =>
      findProvider.getSearchContent(query, page, scope: widget.scope, match: _match);

  final _recentQueries = <String>[];
  bool get _posterFirst => !kIsWeb && !Constant.isTV && (PhoneLayouts.classicPolish || PhoneLayouts.posterFirst);

  void _queueSearch() {
    _searchDebounce?.cancel();
    findProvider.invalidatePendingSearch();
    setState(() {}); // Update the clear/microphone button as the query changes.
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) getTabData();
    });
  }

  /* Pagination START *********** */
  Future<void> _nestedScrollListener() async {
    if (!nestedScrollController.hasClients) return;
    if (nestedScrollController.offset >=
            nestedScrollController.position.maxScrollExtent &&
        !nestedScrollController.position.outOfRange &&
        (findProvider.isMorePage ?? false) &&
        !findProvider.loadMore &&
        !findProvider.loadingSearch) {
      findProvider.setLoadMore(true);
      _fetchNewPageData(findProvider.currentPage ?? 0);
    }
  }

  Future<void> _fetchNewPageData(int? nextPage) async {
    printLog("_fetchNewPageData nextPage  ========> $nextPage");
    printLog(
      "_fetchNewPageData isMorePage  ======> ${findProvider.isMorePage}",
    );
    printLog(
      "_fetchNewPageData currentPage ======> ${findProvider.currentPage}",
    );
    printLog("_fetchNewPageData totalPage   ======> ${findProvider.totalPage}");

    await _search(
      searchController.text.toString(),
      (nextPage ?? 0) + 1,
    );
    printLog(
      "searchDataList length ==> ${findProvider.searchDataList?.length}",
    );
    Future.delayed(Duration.zero).then((value) {
      if (!mounted) return;
      setState(() {});
    });
  }
  /* ************* Pagination END */

  @override
  void initState() {
    super.initState();
    nestedScrollController.addListener(_nestedScrollListener);
    findProvider = Provider.of<FindProvider>(context, listen: false);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _getData();
    });
  }

  Future<void> _getData() async {
    if (!mounted) return;
    await _search("", 1);
    Future.delayed(Duration.zero).then((value) {
      if (!mounted) return;
      setState(() {});
    });
  }

  /* Search Data by Type START *********** */
  Future<void> getTabData() async {
    if (!mounted) return;
    // Invalidate the previous response before scrolling or starting a new one.
    findProvider.invalidatePendingSearch();
    final query = searchController.text.trim();
    if (nestedScrollController.hasClients) {
      await nestedScrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 100),
        curve: Curves.linear,
      );
    }
    if (!mounted || query != searchController.text.trim()) return;
    await _search(query, 1);
  }
  /* ************* Search Data by Type END */

  /* Speech To Text START *********** */
  Future<void> _startListening() async {
    if (_speechStarting || findProvider.isListening) return;
    _speechStarting = true;
    try {
      // Initialization can request Android's microphone permission. It belongs
      // to the explicit microphone action, never opening or typing in Search.
      final available = await _speechToText.initialize();
      if (!mounted) return;
      findProvider.setSpeechStatus(available);
      if (!mounted) return;
      if (!available) {
        Utils.showSnackbar(context, "info", "speechnotavailable", true);
        return;
      }
      await findProvider.setSpeechListening(true);
      if (!mounted) return;
      await _speechToText.listen(onResult: _onSpeechResult);
    } catch (error) {
      printLog("Voice search failed: ${error.runtimeType}");
      if (!mounted) return;
      await findProvider.setSpeechListening(false);
      if (mounted) Utils.showSnackbar(context, "info", "speechnotavailable", true);
      return;
    } finally {
      _speechStarting = false;
    }
    Future.delayed(const Duration(seconds: 10), () {
      if (mounted && findProvider.isListening &&
          searchController.text.toString().isEmpty) {
        Utils.showSnackbar(context, "info", "speechnotavailable", true);
        _stopListening();
      }
    });
  }

  void _stopListening() async {
    printLog("<============== _stopListening ==============>");
    await _speechToText.stop();
    if (!mounted) return;
    findProvider.setSpeechLastWord("");
    await findProvider.setSpeechListening(false);
  }

  void _onSpeechResult(SpeechRecognitionResult result) async {
    if (!mounted) return;
    printLog("<============== _onSpeechResult ==============>");
    printLog("recognizedWords ========> ${result.recognizedWords}");
    findProvider.setSpeechLastWord(result.recognizedWords);
    printLog("_lastWords =============> ${findProvider.lastWords}");
    if (findProvider.lastWords.isNotEmpty) {
      searchController.text = findProvider.lastWords.toString();
      await findProvider.setSpeechListening(false);
      if (!mounted) return;
      _searchDebounce?.cancel();
      getTabData();
    }
  }
  /* *********** Speech To Text END */

  @override
  void dispose() {
    _searchDebounce?.cancel();
    nestedScrollController.dispose();
    unawaited(_speechToText.cancel());
    searchController.dispose();
    findProvider.clearProvider();
    if (widget.scope == null) LoadingOverlay().hide();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: PhoneLayouts.selected,
      builder: (context, _, child) => (_posterFirst || widget.scope != null)
          ? _buildPosterSearch()
          : _buildClassicSearch(),
    );
  }

  Widget _buildClassicSearch() {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: appBgColor,
      body: SafeArea(
        child: Consumer<FindProvider>(
          builder: (context, findProvider, child) {
            return Stack(
              alignment: Alignment.topCenter,
              children: [
                _buildSearchData(),
                /* Type List */
                _buildPage(),
              ],
            );
          },
        ),
      ),
    );
  }

  void _runPosterQuery(String value, {bool remember = true}) {
    final query = value.trim();
    _searchDebounce?.cancel();
    if (remember && query.isNotEmpty) {
      _recentQueries.removeWhere((item) => item.toLowerCase() == query.toLowerCase());
      _recentQueries.insert(0, query);
      if (_recentQueries.length > 5) _recentQueries.removeLast();
    }
    searchController.text = query;
    searchController.selection = TextSelection.collapsed(offset: query.length);
    setState(() {});
    getTabData();
  }

  int _resultType(search.Result item) =>
      item.subVideoType == Constant.movieContentType ||
          item.subVideoType == Constant.showContentType
      ? item.subVideoType!
      : (item.videoType ?? 0);

  Widget _buildPosterSearch() {
    return Scaffold(
      backgroundColor: const Color(0xFF0B1118),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.topRight,
            radius: 1.15,
            colors: [Color(0xFF203848), Color(0xFF101923), Color(0xFF090D14)],
          ),
        ),
        child: SafeArea(
        child: Consumer<FindProvider>(
          builder: (context, provider, child) {
            final query = searchController.text.trim();
            final current = query == provider.activeQuery;
            final results = current
                ? (provider.searchDataList ?? const <search.Result>[])
                    .where((item) => _contentType == 0 || _resultType(item) == _contentType)
                    .toList(growable: false)
                : const <search.Result>[];
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 5),
                  child: Row(children: [
                    if (widget.scope != null || widget.viewFrom == RoutesConstant.homePage)
                      IconButton(
                        tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                        icon: const Icon(Icons.chevron_left, size: 14),
                        onPressed: () => Navigator.maybePop(context),
                      ),
                    Expanded(child: Text(widget.scope?.title ?? 'Search',
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 21, color: titleTextColor, fontWeight: FontWeight.w800,
                      ),
                    )),
                  ]),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                  child: TextField(
                    controller: searchController,
                    textInputAction: TextInputAction.search,
                    onChanged: (_) => _queueSearch(),
                    onSubmitted: (value) {
                      FocusScope.of(context).unfocus();
                      _runPosterQuery(value);
                    },
                    style: const TextStyle(color: titleTextColor),
                    decoration: InputDecoration(
                      hintText: widget.scope == null ? 'Search the catalogue' : switch (_match) {
                        search.CatalogueSearchMatch.title => 'Search titles',
                        search.CatalogueSearchMatch.vj => 'Search VJ names',
                        search.CatalogueSearchMatch.genre => 'Search genres',
                      },
                      prefixIcon: const Icon(Icons.search, color: colorPrimary),
                      filled: true,
                      fillColor: const Color(0xFF16212D),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                      suffixIcon: query.isNotEmpty
                          ? IconButton(
                              tooltip: 'Clear search',
                              onPressed: () => _runPosterQuery('', remember: false),
                              icon: const Icon(Icons.close),
                            )
                          : IconButton(
                              tooltip: provider.isListening ? 'Stop listening' : 'Voice search',
                              onPressed: () {
                                if (provider.isListening) {
                                  _stopListening();
                                } else {
                                  _startListening();
                                }
                              },
                              icon: Icon(provider.isListening ? Icons.stop_circle : Icons.mic_none,
                                  color: colorPrimary),
                            ),
                    ),
                  ),
                ),
                Expanded(
                  child: LayoutBuilder(builder: (context, constraints) {
                    final compact = constraints.maxHeight < 340;
                    final columns = constraints.maxWidth >= 640 ? 3 : 2;
                    final width = (constraints.maxWidth - 32 - (columns - 1) * 12) / columns;
                    final height = width * 1.5;
                    return RefreshIndicator(
                      onRefresh: getTabData,
                      child: CustomScrollView(
                        controller: nestedScrollController,
                        physics: const AlwaysScrollableScrollPhysics(),
                        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                        slivers: [
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                            sliver: SliverToBoxAdapter(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (query.isEmpty && _recentQueries.isNotEmpty && !compact) ...[
                                    const Text('Recent searches', style: TextStyle(
                                      color: titleTextColor, fontWeight: FontWeight.w700,
                                    )),
                                    Wrap(spacing: 8, children: [
                                      for (final recent in _recentQueries)
                                        ActionChip(label: Text(recent),
                                          onPressed: () => _runPosterQuery(recent)),
                                    ]),
                                  ],
                                  if (widget.scope case final scope?)
                                    Wrap(spacing: 8, children: [
                                      for (final match in [search.CatalogueSearchMatch.title, scope.secondaryMatch])
                                        ChoiceChip(
                                          label: Text(switch (match) {
                                            search.CatalogueSearchMatch.title => 'Title',
                                            search.CatalogueSearchMatch.vj => 'VJ',
                                            search.CatalogueSearchMatch.genre => 'Genre',
                                          }),
                                          selected: _match == match,
                                          onSelected: (selected) {
                                            if (!selected) return;
                                            setState(() => _match = match);
                                            getTabData();
                                          },
                                        ),
                                    ]),
                                  if (query.isEmpty && widget.scope == null && !compact) ...[
                                    const Text('Explore genres', style: TextStyle(
                                      color: titleTextColor, fontWeight: FontWeight.w700,
                                    )),
                                    Wrap(spacing: 8, children: [
                                      for (final genre in ['Action', 'Drama', 'Comedy'])
                                        ActionChip(label: Text(genre),
                                          onPressed: () => _runPosterQuery(genre)),
                                    ]),
                                  ],
                                  if (!compact) Wrap(spacing: 8, children: [
                                    for (final type in [
                                      (0, 'All'),
                                      (Constant.movieContentType, 'Movies'),
                                      (Constant.showContentType, 'Series'),
                                    ])
                                      ChoiceChip(
                                        label: Text(type.$2),
                                        selected: _contentType == type.$1,
                                        onSelected: (_) => setState(() => _contentType = type.$1),
                                      ),
                                  ]),
                                  const SizedBox(height: 9),
                                  Text(query.isEmpty ? 'Discover' : 'Results',
                                    style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700,
                                      color: titleTextColor)),
                                ],
                              ),
                            ),
                          ),
                          if (!current || provider.loadingSearch)
                            const SliverToBoxAdapter(child: LinearProgressIndicator())
                          else if (provider.searchFailed)
                            SliverToBoxAdapter(child: ListTile(
                              title: const Text('Could not load titles', style: TextStyle(color: titleTextColor)),
                              subtitle: const Text('Check your connection and try again.', style: TextStyle(color: descTextColor)),
                              trailing: TextButton(onPressed: getTabData, child: const Text('Retry')),
                            ))
                          else if (results.isEmpty)
                            SliverToBoxAdapter(child: ListTile(
                              title: Text(_contentType == 0 ? 'No titles found' : 'No matching titles on this page', style: const TextStyle(color: titleTextColor)),
                              subtitle: const Text('Try another spelling or a shorter search.', style: TextStyle(color: descTextColor)),
                               trailing: TextButton(onPressed: getTabData, child: const Text('Retry')),
                            ))
                          else
                            SliverPadding(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              sliver: SliverGrid.builder(
                                itemCount: results.length,
                                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: columns, crossAxisSpacing: 12,
                                  mainAxisSpacing: 12, mainAxisExtent: height + 60,
                                ),
                                itemBuilder: (context, index) => _buildPosterResult(results[index], width, height),
                              ),
                            ),
                          if (provider.loadMore)
                            const SliverToBoxAdapter(child: Padding(
                              padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator()),
                            ))
                          else if (current && provider.isMorePage == true && !provider.loadingSearch)
                            SliverToBoxAdapter(child: Center(child: TextButton(
                              onPressed: () {
                                provider.setLoadMore(true);
                                _fetchNewPageData(provider.currentPage);
                              },
                              child: const Text('Load more titles'),
                            ))),
                          const SliverToBoxAdapter(child: SizedBox(height: 20)),
                        ],
                      ),
                    );
                  }),
                ),
              ],
            );
          },
        ),
        ),
      ),
    );
  }

  Widget _buildPosterResult(search.Result item, double width, double height) {
    final title = ContentTitleIdentity.parse(item.name ?? '',explicitPart:item.contentPart).title;
    final url = phonePosterUrl(item.thumbnail, item.portraitImg, item.landscape);
    return Semantics(
      button: true,
      label: title,
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: () {
          final query = searchController.text.trim();
          if (query.isNotEmpty) {
            _recentQueries.removeWhere((value) => value.toLowerCase() == query.toLowerCase());
            _recentQueries.insert(0, query);
            if (_recentQueries.length > 5) _recentQueries.removeLast();
          }
          Utils.openDetails(
            context: context,
            videoId: item.id ?? 0,
            subVideoType: item.subVideoType ?? 0,
            videoType: item.videoType ?? 0,
            typeId: item.typeId ?? 0,
            newPage: RoutesConstant.contentDetailsPage,
            oldPage: '',
            reqText: '',
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: width, height: height,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(13),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (url.trim().isEmpty)
                      const ColoredBox(color: Color(0xFF16212D),
                        child: Center(child: Icon(Icons.movie_outlined, color: descTextColor)))
                    else
                      MyNetworkImage(imageUrl: url, width: width, height: height, fit: BoxFit.cover),
                    PhonePosterBadge(editorial: item.posterTag),
                    PhonePartMarker(title:item.name,explicitPart:item.contentPart,editorial:item.posterTag),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 5),
            Text(title, maxLines: 2, overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: titleTextColor, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }

  Widget _buildPage() {
    return Container(
      height: 120,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            appBgColor,
            appBgColor.withValues(alpha: 0.9),
            appBgColor.withValues(alpha: 0.8),
            appBgColor.withValues(alpha: 0.7),
            appBgColor.withValues(alpha: 0.6),
            appBgColor.withValues(alpha: 0.0),
          ],
        ),
      ),
      child: Column(
        children: [
          _buildSearchBox(),
          Container(
            alignment: Alignment.centerLeft,
            margin: const EdgeInsets.fromLTRB(20, 10, 20, 5),
            child: MyText(
              color: titleTextColor,
              text: "people_search_for",
              multilanguage: true,
              textalign: TextAlign.start,
              fontsizeNormal: 15,
              fontweight: FontWeight.w600,
              fontsizeWeb: 17,
              maxline: 1,
              overflow: TextOverflow.ellipsis,
              fontstyle: FontStyle.normal,
            ),
          ),
        ],
      ),
    );
  }

  /* Search View */
  Widget _buildSearchBox() {
    return Container(
      width: MediaQuery.of(context).size.width,
      height: 55,
      margin: const EdgeInsets.fromLTRB(20, 5, 20, 5),
      decoration: Utils.setBackground(white, 15),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          InkWell(
            onTap: () {
              if (widget.viewFrom == RoutesConstant.homePage) {
                Utils.exitPage(context);
              }
            },
            child: Container(
              width: 42,
              height: MediaQuery.of(context).size.width,
              alignment: Alignment.center,
              padding: const EdgeInsets.all(14),
              child: MyImage(
                imagePath: (widget.viewFrom == RoutesConstant.homePage)
                    ? "back.png"
                    : "ic_find.png",
                color: defaultIconColor,
                fit: BoxFit.contain,
              ),
            ),
          ),
          Expanded(
            child: Container(
              alignment: Alignment.center,
              child: TextField(
                onSubmitted: (value) {
                  _searchDebounce?.cancel();
                  getTabData();
                },
                onChanged: (value) {
                  if (mounted) _queueSearch();
                },
                textInputAction: TextInputAction.done,
                obscureText: false,
                controller: searchController,
                keyboardType: TextInputType.text,
                maxLines: 1,
                style: GoogleFonts.inter(
                  textStyle: const TextStyle(
                    color: black,
                    fontSize: 16,
                    overflow: TextOverflow.ellipsis,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  filled: true,
                  fillColor: transparent,
                  hintStyle: TextStyle(
                    color: descTextColor,
                    fontSize: 15,
                    overflow: TextOverflow.ellipsis,
                    fontWeight: FontWeight.w500,
                  ),
                  hintText: Locales.string(context, "search_here"),
                ),
              ),
            ),
          ),
          if (searchController.text.toString().isNotEmpty)
            InkWell(
              borderRadius: BorderRadius.circular(5),
              onTap: () async {
                printLog("Click on Clear!");
                searchController.clear();
                _searchDebounce?.cancel();
                setState(() {});
                getTabData();
              },
              child: Container(
                width: 42,
                padding: const EdgeInsets.all(13),
                alignment: Alignment.center,
                child: MyImage(
                  imagePath: "ic_close.png",
                  color: defaultIconColor,
                  fit: BoxFit.contain,
                ),
              ),
            )
          else
            InkWell(
              borderRadius: BorderRadius.circular(5),
              onTap: () async {
                printLog("Click on Microphone!");
                if (findProvider.isListening) {
                  _stopListening();
                } else {
                  await _startListening();
                }
              },
              child: findProvider.isListening
                  ? AvatarGlow(
                      glowColor: colorPrimary,
                      glowShape: BoxShape.circle,
                      duration: const Duration(milliseconds: 2000),
                      repeat: true,
                      glowCount: 3,
                      child: Material(
                        elevation: 5,
                        color: transparent,
                        shape: const CircleBorder(),
                        child: Container(
                          width: 42,
                          padding: const EdgeInsets.all(15),
                          color: transparent,
                          alignment: Alignment.center,
                          child: MyImage(
                            imagePath: "ic_voice.png",
                            color: defaultIconColor,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                    )
                  : Container(
                      width: 42,
                      padding: const EdgeInsets.all(15),
                      alignment: Alignment.center,
                      child: MyImage(
                        imagePath: "ic_voice.png",
                        color: defaultIconColor,
                        fit: BoxFit.contain,
                      ),
                    ),
            ),
        ],
      ),
    );
  }

  /* Search Data */
  Widget _buildSearchData() {
    if (findProvider.loadingSearch && !findProvider.loadMore) {
      return ShimmerUtils.buildFindShimmer(context);
    }
    if (findProvider.searchDataList == null ||
        (findProvider.searchDataList?.length ?? 0) == 0) {
      return const NoData(title: 'no_search_title', subTitle: 'no_search_desc');
    }
    return Container(
      width: MediaQuery.of(context).size.width,
      constraints: const BoxConstraints.expand(),
      padding: const EdgeInsets.fromLTRB(0, 105, 0, 0),
      child: RefreshIndicator(
        backgroundColor: white,
        color: complimentryColor,
        displacement: 80,
        onRefresh: () async {
          await Future.delayed(const Duration(milliseconds: 1500)).then((
            value,
          ) {
            if (!mounted) return;
            _getData();
            getTabData();
          });
        },
        child: SingleChildScrollView(
          controller: nestedScrollController,
          padding: const EdgeInsets.fromLTRB(3, 8, 3, 15),
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
              /* Banner Ad */
              SmartBannerAd(isSpacing: true, bottomSpace: 10),
              StaggeredGrid.count(
                crossAxisCount: 6, // Keep this Fix
                mainAxisSpacing: 4,
                crossAxisSpacing: 4,
                children: Utils.buildGroupedTiles(
                  dataCount: findProvider.searchDataList?.length ?? 0,
                  contentItem: _buildVideoContent,
                ),
              ),
              /* Pagination loader */
              if (findProvider.loadMore)
                Container(
                  height: 80,
                  padding: const EdgeInsets.all(20),
                  alignment: Alignment.center,
                  child: Utils.pageLoader(),
                )
              else
                const SizedBox.shrink(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVideoContent({required int position}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(Dimens.cardRadiusMedium),
      child: InkWell(
        borderRadius: BorderRadius.circular(Dimens.cardRadiusMedium),
        onTap: () {
          printLog("Clicked on position ==> $position");
          Utils.openDetails(
            context: context,
            videoId: findProvider.searchDataList?[position].id ?? 0,
            subVideoType:
                findProvider.searchDataList?[position].subVideoType ?? 0,
            videoType: findProvider.searchDataList?[position].videoType ?? 0,
            typeId: findProvider.searchDataList?[position].typeId ?? 0,
            newPage:
                ((findProvider.searchDataList?[position].subVideoType ?? 0) ==
                        2 ||
                    (findProvider.searchDataList?[position].videoType ?? 0) ==
                        2)
                ? RoutesConstant.contentDetailsPage
                : RoutesConstant.contentDetailsPage,
            oldPage: '',
            reqText: '',
          );
        },
        child: Stack(
          alignment: AlignmentDirectional.topStart,
          children: [
            Container(
              alignment: Alignment.center,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(Dimens.cardRadius),
                clipBehavior: Clip.antiAliasWithSaveLayer,
                child: MyNetworkImage(
                  imageUrl:
                      findProvider.searchDataList?[position].thumbnail
                          .toString() ??
                      "",
                  fit: BoxFit.cover,
                  height: MediaQuery.of(context).size.height,
                  width: MediaQuery.of(context).size.width,
                ),
              ),
            ),
            Positioned.fill(
              child: PhonePosterBadge(
                editorial: findProvider.searchDataList?[position].posterTag,
              ),
            ),
            Positioned.fill(child:PhonePartMarker(title:findProvider.searchDataList?[position].name,explicitPart:findProvider.searchDataList?[position].contentPart,editorial:findProvider.searchDataList?[position].posterTag)),
          ],
        ),
      ),
    );
  }
}
