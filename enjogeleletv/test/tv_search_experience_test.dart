import 'package:enjogerere/widget/tv_focus_hero.dart';
import 'package:enjogerere/widget/tv_catalogue_grid.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';

import 'package:enjogerere/model/searchmodel.dart';
import 'package:enjogerere/pages/searchcontent.dart';
import 'package:enjogerere/provider/searchprovider.dart';
import 'package:enjogerere/provider/tv_search_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sidebarx/sidebarx.dart';

SearchModel result({bool more = false, int page = 1}) => SearchModel(
  status: 200, currentPage: page, morePage: more,
  result: [Result(id: page, videoType: 1, name: 'Example title')],
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    GoogleFonts.config.allowRuntimeFetching=false;
    for(final weight in [FontWeight.w400,FontWeight.w500,FontWeight.w600,FontWeight.w700]) {
      GoogleFonts.inter(fontWeight:weight);
    }
    await GoogleFonts.pendingFonts();
    final text = FontLoader('SearchTestFont')
      ..addFont(rootBundle.load('assets/fonts/Inter-Regular.ttf'));
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await text.load();
    await icons.load();
  });
  test('editing invalidates a response before debounce dispatch', () async {
    final pending = Completer<SearchModel>();
    final controller = TvSearchController(load: (_, __) => pending.future);
    final request = controller.search('old');
    controller.prepareQuery('new');
    pending.complete(result());
    await request;
    expect(controller.lastQuery, 'new');
    expect(controller.searchModel.result, isNull);
    expect(controller.loading, isTrue);
    controller.prepareQuery('');
    expect(controller.loading, isFalse);
    expect(controller.hasMore, isFalse);
    controller.dispose();
  });

  test('an unsuccessful page retains results and can be retried', () async {
    var calls = 0;
    final controller = TvSearchController(load: (_, page) async {
      calls++;
      if (calls == 2) return SearchModel(status: 503);
      return result(more: page == 1, page: page);
    });
    await controller.search('title');
    await controller.search('title', isLoadMore: true);
    expect(controller.error, isNotNull);
    expect(controller.searchModel.result!.single.id, 1);
    expect(controller.hasMore, isTrue);
    await controller.search('title', isLoadMore: true);
    expect(controller.error, isNull);
    expect(controller.searchModel.result!.map((item) => item.id), [1, 2]);
    controller.dispose();
  });

  test('empty matches and transport failures are distinct', () async {
    var fail = true;
    final controller = TvSearchController(load: (_, __) async {
      if (fail) throw StateError('offline');
      return SearchModel(status: 200, result: [], morePage: false);
    });
    await controller.search('title');
    expect(controller.error, isNotNull);
    fail = false;
    await controller.search('title');
    expect(controller.error, isNull);
    expect(controller.searchModel.result, isEmpty);
    controller.dispose();
  });

  for (final size in [const Size(960, 540), const Size(1280, 720)]) {
    testWidgets('compact remote keyboard at $size', (tester) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      var calls = 0;
      final provider = SearchProvider.withLoader((_, __) async {
        calls++;
        return SearchModel(status: 200, result: [], morePage: false);
      });
      final sidebar = SidebarXController(selectedIndex: 0);
      await tester.pumpWidget(ChangeNotifierProvider<SearchProvider>.value(
        value: provider,
        child: RepaintBoundary(key: const ValueKey('search-capture'), child: MaterialApp(debugShowCheckedModeBanner:false,theme: ThemeData(fontFamily: 'SearchTestFont'), home: SearchContent(controller: sidebar))),
      ));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump();
      expect(tester.getSize(find.byKey(const ValueKey('search-keyboard-column'))).width,
        lessThan(size.width * .5));
      expect(tester.getTopLeft(find.byKey(const ValueKey('search-key-a'))).dy,
        tester.getTopLeft(find.byKey(const ValueKey('search-key-f'))).dy);
      expect(tester.widget<TextField>(find.byKey(const ValueKey('search-input'))).readOnly, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump();
      expect(calls, 1);
      expect(find.text('No matches for “ab”'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('search-key-CLEAR')));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump();
      expect(calls, 1);
      expect(find.text('Find your next watch'), findsNothing);
      await tester.pumpAndSettle();
      await expectLater(find.byKey(const ValueKey('search-capture')), matchesGoldenFile('visual_evidence/search-empty-${size.width.toInt()}x${size.height.toInt()}.png'));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      provider.dispose();
      sidebar.dispose();
    });
  }
  testWidgets('landscape results use three columns and preserve remote position', (tester) async {
    await tester.binding.setSurfaceSize(const Size(960, 540));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final provider = SearchProvider.withLoader((_, __) async => SearchModel(
      status: 200, morePage: false, result: [
        for (var i = 0; i < 7; i++) Result(id: i, videoType: 1, name: 'Title $i'),
      ],
    ));
    final sidebar = SidebarXController(selectedIndex: 0);
    await tester.pumpWidget(ChangeNotifierProvider<SearchProvider>.value(
      value: provider,
      child: RepaintBoundary(key: const ValueKey('search-capture'), child: MaterialApp(debugShowCheckedModeBanner:false,theme: ThemeData(fontFamily: 'SearchTestFont'), home: SearchContent(controller: sidebar))),
    ));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.byType(TvCatalogueGrid),findsOneWidget);
    for(var i=0;i<6;i++){await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);await tester.pump();}
    await tester.pumpAndSettle();
    for(var i=0;i<2;i++){await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);await tester.pumpAndSettle();}
    expect(provider.focusIndex,6);
    expect(find.text('Top results'),findsOneWidget);
    expect(tester.getRect(find.byType(TvArtworkBackdrop)),const Rect.fromLTWH(0,0,960,540));
    final frame=tester.getRect(find.byKey(const ValueKey('tv-catalogue-fixed-anchor')));
    expect(tester.getRect(find.byKey(const ValueKey('tv-catalogue-card-1:6:6'))).left,closeTo(frame.left,1));
    await expectLater(find.byKey(const ValueKey('search-capture')),
      matchesGoldenFile('visual_evidence/search-landscape-placeholder-960x540.png'));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    provider.dispose();
    sidebar.dispose();
  });

  testWidgets('remote can focus and activate Retry without editing the query', (tester) async {
    await tester.binding.setSurfaceSize(const Size(960, 540));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var calls = 0;
    final provider = SearchProvider.withLoader((_, __) async {
      if (++calls == 1) throw StateError('offline');
      return SearchModel(status: 200, result: [], morePage: false);
    });
    final sidebar = SidebarXController(selectedIndex: 0);
    await tester.pumpWidget(ChangeNotifierProvider<SearchProvider>.value(
      value: provider, child: MaterialApp(debugShowCheckedModeBanner:false,theme: ThemeData(fontFamily: 'SearchTestFont'), home: SearchContent(controller: sidebar)),
    ));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.text('Search is unavailable'), findsOneWidget);
    for (var i = 0; i < 6; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
    }
    expect(calls, 1, reason: 'Moving focus must not issue a retry');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(find.text('No matches for “aa”'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    provider.dispose();
    sidebar.dispose();
  });

}
