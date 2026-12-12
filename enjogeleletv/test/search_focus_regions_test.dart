import 'package:enjogerere/model/searchmodel.dart' as search;
import 'package:enjogerere/model/sectionlistmodel.dart' as sections;
import 'package:enjogerere/pages/searchcontent.dart';
import 'package:enjogerere/provider/searchprovider.dart';
import 'package:enjogerere/provider/sectiondataprovider.dart';
import 'package:enjogerere/services/tv_search_history.dart';
import 'package:enjogerere/utils/constant.dart';
import 'package:enjogerere/widget/tv_catalogue_grid.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sidebarx/sidebarx.dart';
import 'support/tv_visual_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setupTVFixtureMocks();
  setUpAll(initTVFixtures);
  tearDownAll(disposeTVFixtures);
  testWidgets(
      'Home input keyboard categories and history have explicit remote boundaries',
      (t) async {
    t.view.physicalSize = const Size(1280, 720);
    t.view.devicePixelRatio = 1;
    addTearDown(() {
      t.view.resetPhysicalSize();
      t.view.resetDevicePixelRatio();
      Constant.userID = null;
    });
    Constant.userID = '42';
    Constant.userIsKid = false;
    await TvSearchHistory().remember('42:adult', 'Spider Man');
    final provider = SearchProvider.withLoader(
        (_, __) async => search.SearchModel(status: 200, result: []));
    final category = SectionDataProvider()
      ..sectionListModel = sections.SectionListModel.fromJson({
        'status': 200,
        'result': [
          {
            'video_type': Constant.genresType,
            'title': 'Categories',
            'data': [
              {'id': 1, 'name': 'Action', 'thumbnail': '', 'landscape': ''}
            ]
          }
        ]
      });
    final sidebar = SidebarXController(selectedIndex: 0);
    await t.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider<SearchProvider>.value(value: provider),
          ChangeNotifierProvider<SectionDataProvider>.value(value: category)
        ],
        child: MaterialApp(
            home: RepaintBoundary(
                key: const ValueKey('search-regions-capture'),
                child: SearchContent(controller: sidebar)))));
    await t.pumpAndSettle();
    bool focused(String key) =>
        t.widget<Focus>(find.byKey(ValueKey(key))).focusNode!.hasFocus;
    expect(find.text('Categories'), findsOneWidget);
    expect(find.text('Recent searches'), findsOneWidget);
    final keyboard =
        t.getSize(find.byKey(const ValueKey('search-keyboard-column')));
    expect(keyboard.width, closeTo(1280 * .23, 1));
    expect(keyboard.height, lessThan(720 * .75));
    expect(t.getSize(find.byKey(const ValueKey('search-key-a'))).height, greaterThan(36));
    expect(focused('search-keyboard-focus'), isTrue);
    await t.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await t.pump();
    expect(focused('search-input-focus'), isTrue);
    await t.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await t.pump();
    expect(focused('search-home-focus'), isTrue);
    await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await t.pump();
    expect(focused('search-input-focus'), isTrue);
    await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await t.pump();
    expect(focused('search-keyboard-focus'), isTrue);
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pump();
    expect(find.text('Categories'), findsNothing);
    expect(find.text('Recent searches'), findsNothing);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    expect(find.text('Categories'), findsOneWidget);
    for (var i = 0; i < 6; i++) {
      await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await t.pump();
    }
    expect(
        t
            .widget<TvCatalogueGrid>(
                find.byKey(const ValueKey('search-categories')))
            .focusNode!
            .hasFocus,
        isTrue);
    await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await t.pump();
    expect(focused('search-history-focus'), isTrue);
    // Up from the first history row returns to Categories, not an unrelated action.
    await t.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await t.pump();
    expect(
        t
            .widget<TvCatalogueGrid>(
                find.byKey(const ValueKey('search-categories')))
            .focusNode!
            .hasFocus,
        isTrue);
    await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await t.pump();
    await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await t.pump();
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pumpAndSettle();
    expect(find.text('Clear search history'), findsNothing);
    expect(focused('search-keyboard-focus'), isTrue);
    await expectLater(find.byKey(const ValueKey('search-regions-capture')),
        matchesGoldenFile('visual_evidence/search-regions-1280x720.png'));
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    await t.pump();
    provider.dispose();
    category.dispose();
    sidebar.dispose();
  });
}
