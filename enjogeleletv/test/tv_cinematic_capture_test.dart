import 'package:enjogerere/utils/constant.dart';
// Actual Home/SideMenu/TVHome renders and remote input, using synthetic fixtures.
// These tests do not replace real account, authorization, image transport or TV performance checks.
import 'dart:async';
import 'package:enjogerere/pages/home.dart';
import 'package:enjogerere/pages/tvhome.dart';
import 'package:enjogerere/model/sectiontypemodel.dart' as tabs;
import 'package:enjogerere/model/tv_tile_metadata.dart';
import 'package:enjogerere/utils/tv_images.dart';
import 'package:enjogerere/widget/tv_title_artwork.dart';
import 'package:flutter/foundation.dart';
import 'package:enjogerere/utils/tv_browse_memory.dart';
import 'package:enjogerere/widget/landscapelist.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support/tv_visual_fixture.dart';

Future<void> key(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 200));
  await tester.pumpAndSettle();
}

Future<void> enterContent(WidgetTester tester, TVFixture fixture) async {
  // Loaded TV pages now enter their first shelf immediately.
  if(fixture.home.homeFocusedIndex<0)await key(tester,LogicalKeyboardKey.arrowDown);
  await tester.pumpAndSettle();
}

Future<void> capture(WidgetTester tester, String name) async {
  expect(tester.takeException(), isNull);
  await expectLater(find.byKey(const ValueKey('tv-capture')),
      matchesGoldenFile('visual_evidence/$name.png'));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();setupTVFixtureMocks();
  setUpAll(initTVFixtures);tearDownAll(disposeTVFixtures);
  testWidgets('Home preserves full synopsis and Back leaves reading before navigation',(tester)async{
    final fixture=TVFixture();addTearDown(()=>fixture.dispose(tester));await fixture.mount(tester);
    final full=List.filled(45,'A complete synopsis remains available to the viewer.').join(' ');
    fixture.sections.sectionListModel.result!.first.data!.first.description=full;
    fixture.sections.notifyListeners();await tester.pump();await tester.pump(const Duration(milliseconds:200));await tester.pumpAndSettle();
    final description=tester.widget<Text>(find.byKey(const ValueKey('tv-scene-description')));
    expect(description.data,full);expect(description.maxLines,isNull);expect(description.overflow,isNot(TextOverflow.ellipsis));
    final before=fixture.home.homeFocusedIndex;
    await key(tester,LogicalKeyboardKey.arrowUp);
    await key(tester,LogicalKeyboardKey.arrowDown);
    await key(tester,LogicalKeyboardKey.escape);
    expect(fixture.home.homeFocusedIndex,anyOf(before,-1));expect(find.text('Exit Enjogerere?'),findsNothing);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Continue Watching offers remote removal without changing content on Cancel',(tester)async{
    final fixture=TVFixture();addTearDown(()=>fixture.dispose(tester));await fixture.mount(tester);
    fixture.sections.sectionListModel.result!.first.videoType=Constant.continueWatchType;
    fixture.sections.notifyListeners();await tester.pumpAndSettle();
    await enterContent(tester,fixture);
    final before=fixture.sections.sectionListModel.result!.first.data!.length;
    await key(tester,LogicalKeyboardKey.contextMenu);
    expect(find.text('Remove from Continue Watching?'),findsOneWidget);
    await tester.tap(find.text('Cancel'));await tester.pumpAndSettle();
    expect(fixture.sections.sectionListModel.result!.first.data!.length,before);
    expect(fixture.home.homeFocusedIndex,0);
  });
  testWidgets('category collections are removed from Home browsing',(tester)async{
    final fixture=TVFixture();addTearDown(()=>fixture.dispose(tester));await fixture.mount(tester);
    fixture.sections.sectionListModel.result!.first.videoType=Constant.genresType;
    fixture.sections.notifyListeners();await tester.pumpAndSettle();
    await enterContent(tester,fixture);
    expect(fixture.home.homeFocusedIndex,isNot(0));
    expect(find.byKey(const ValueKey('shelf-1')),findsNothing);
  });

  test(
      'selection follows IDs after insertion and reordering, clamps after removal',
      () {
    final memory = TvBrowseMemory();
    memory.remember('a', [10, 11, 12], 1);
    expect(memory.restore('a', [99, 12, 10, 11]), 3);
    expect(memory.restore('a', [12]), 0);
    expect(memory.restore('a', []), -1);
    expect(memory.restore('another', [80, 81]), 0);
  });
  test(
      'mixed cards preserve target type and identity, collections preserve navigation',
      () {
    expect(tvBrowseVideoType(1, 2), 2);
    expect(tvBrowseVideoType(101, 1), 1);
    expect(tvBrowseVideoType(103, null), 1);
    expect(tvBrowseVideoType(3, 1), 3);
    final memory = TvBrowseMemory();
    memory.remember('mixed', ['1:5', '2:5'], 1);
    expect(memory.restore('mixed', ['2:5', '1:5']), 0);
  });
    testWidgets('high-contrast glass remains opaque and remote focus returns', (tester) async {
    final fixture = TVFixture();
    addTearDown(() => fixture.dispose(tester));
    await fixture.mount(tester, highContrast: true);
    await enterContent(tester,fixture);
    await key(tester, LogicalKeyboardKey.arrowLeft);
    expect(fixture.home.isSidebarExpanded, 0);
    expect(tester.widgetList<BackdropFilter>(find.byType(BackdropFilter))
        .every((filter) => !filter.enabled), isTrue);
    await capture(tester, 'glass-high-contrast-navigation-1280x720');
    await key(tester, LogicalKeyboardKey.arrowRight);
    expect(fixture.home.isSidebarExpanded, 1);
    expect(fixture.home.homeFocusedIndex, 0);
    expect(fixture.home.sectionItemFocusedIndex, 0);
  });
  for (final size in [const Size(960, 540), const Size(1280, 720)]) {
  testWidgets('guest hero only with full navigation at $size',
        (tester) async {
      final fixture = TVFixture(signedIn: false);
      addTearDown(() => fixture.dispose(tester));
      await fixture.mount(tester, size: size);
      expect(find.text('Sign in to watch'), findsOneWidget);
      expect(find.text('Tonight on Enjogerere'), findsNothing);
      await key(tester, LogicalKeyboardKey.arrowDown);
      expect(fixture.home.homeFocusedIndex, -1);
      await capture(
          tester, 'guest-${size.width.toInt()}x${size.height.toInt()}');
      await key(tester, LogicalKeyboardKey.arrowLeft);
      expect(fixture.home.isSidebarExpanded, 0);
      await key(tester, LogicalKeyboardKey.arrowRight);
      expect(fixture.home.isSidebarExpanded, 1);
    });
    testWidgets(
        'cinematic shelves, repeat input, focus bounds and row memory at $size',
        (tester) async {
      final fixture = TVFixture();
      addTearDown(() => fixture.dispose(tester));
      await fixture.mount(tester, size: size);
      await capture(
          tester, 'signed-in-${size.width.toInt()}x${size.height.toInt()}');
      final rowFinder = find.byKey(const ValueKey('shelf-1'));
      final before = tester.getSize(rowFinder);
      await enterContent(tester,fixture);
      expect(fixture.home.homeFocusedIndex, 0);
      expect(tester.getSize(rowFinder), before);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowRight);
      for (var i = 0; i < 8; i++) {
        await tester.sendKeyRepeatEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump(const Duration(milliseconds: 40));
      }
      await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      await tester.pumpAndSettle();
      expect(fixture.home.sectionItemFocusedIndex, 9);
      final anchorAfter = tester.getRect(find.byKey(const ValueKey('tv-card-1-9')));
      expect(anchorAfter.left, closeTo(40+8+20, 3));
      expect(tester.getSize(rowFinder), before);
      final focusedCard = find.byWidgetPredicate((widget) =>
          widget is Semantics &&
          widget.properties.focused == true &&
          widget.properties.label == 'Story 10');
      final bounds = tester.getRect(focusedCard).inflate(4);
      expect(bounds.left, greaterThanOrEqualTo(size.width * .05));
      expect(bounds.right, lessThanOrEqualTo(size.width * .95));
      expect(bounds.top, greaterThanOrEqualTo(size.height * .30));
      expect(bounds.bottom, lessThanOrEqualTo(size.height * .95));
      await capture(tester,
          'focused-landscape-${size.width.toInt()}x${size.height.toInt()}');
      await key(tester, LogicalKeyboardKey.arrowDown);
      expect(fixture.home.homeFocusedIndex, 3); // skip empty and unknown rows
      expect(find.text('Unknown component'), findsNothing);
      await capture(tester,
          'focused-posters-${size.width.toInt()}x${size.height.toInt()}');
      await key(tester, LogicalKeyboardKey.arrowUp);
      expect(fixture.home.sectionItemFocusedIndex, 9);
      final returnedAnchor = tester.getRect(find.byKey(const ValueKey('tv-card-1-9')));
      expect(returnedAnchor.left, closeTo(40+8+20, 3));
      final savedId = fixture.sections.sectionListModel.result![0].data![9].id;
      final row = fixture.sections.sectionListModel.result![0];
      row.data = row.data!.reversed.toList();
      fixture.sections.notifyListeners();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      expect(row.data![fixture.home.sectionItemFocusedIndex].id, savedId);
    });
  }
  testWidgets(
      'navigation overlay preserves origin and dialog Back restores browse focus',
      (tester) async {
    final fixture = TVFixture();
    addTearDown(() => fixture.dispose(tester));
    await fixture.mount(tester);
    await enterContent(tester,fixture);
    final titleBefore =
        tester.getRect(find.byKey(const ValueKey('tv-scene-description')));
    final railBefore=tester.getRect(find.byType(LandscapeList).first);
    await key(tester, LogicalKeyboardKey.arrowLeft);
    expect(fixture.home.isSidebarExpanded, 0);
    await key(tester, LogicalKeyboardKey.arrowDown);
    await capture(tester, 'expanded-navigation-1280x720');
    final shadow=tester.getRect(find.byKey(const ValueKey('tv-navigation-glass')));
    expect(shadow.top,0);expect(shadow.bottom,720);
    expect(tester.getRect(find.byType(LandscapeList).first),railBefore);
    expect(find.byKey(const ValueKey('tv-scene-description')),findsNothing);
    await key(tester, LogicalKeyboardKey.arrowRight);
    expect(fixture.home.selectedIndex, 0);
    expect(tester.getRect(find.byKey(const ValueKey('tv-scene-description'))).left,closeTo(titleBefore.left,1));
    expect(fixture.home.homeFocusedIndex, 0);
    await key(tester, LogicalKeyboardKey.arrowRight);
    expect(fixture.home.sectionItemFocusedIndex, 1);
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 450));
    expect(fixture.home.isSidebarExpanded,1);
    expect(find.text('No'),findsNothing);
    expect(fixture.home.showBanner,isTrue);
    expect(fixture.home.homeFocusedIndex,-1);
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    expect(fixture.home.isSidebarExpanded,2);
    expect(find.text('No'),findsOneWidget);
    await key(tester,LogicalKeyboardKey.escape);
    expect(fixture.home.homeFocusedIndex,-1);

  });
  testWidgets(
      'covered route cannot lose or steal the selected item and scroll offset',
      (tester) async {
    final fixture = TVFixture();
    addTearDown(() => fixture.dispose(tester));
    await fixture.mount(tester);
    await enterContent(tester,fixture);
    for (var i = 0; i < 10; i++) {
      await key(tester, LogicalKeyboardKey.arrowRight);
    }
    final list = find
        .descendant(
            of: find.byType(LandscapeList).first,
            matching: find.byType(Scrollable))
        .first;
    final offset = tester.state<ScrollableState>(list).position.pixels;
    final focus = FocusNode(debugLabel: 'route probe');
    addTearDown(focus.dispose);
    final navigator = Navigator.of(tester.element(find.byType(Home)));
    navigator.push(MaterialPageRoute<void>(
        builder: (_) => Scaffold(
            body: Focus(
                focusNode: focus,
                autofocus: true,
                child: const Text('Route probe')))));
    await tester.pumpAndSettle();
    fixture.sections.notifyListeners();
    await tester.pump(const Duration(milliseconds: 200));
    expect(focus.hasFocus, isTrue);
    expect(fixture.home.sectionItemFocusedIndex, 10);
    navigator.pop();
    await tester.pumpAndSettle();
    expect(tester.state<ScrollableState>(list).position.pixels,
        closeTo(offset, .5));
    await key(tester, LogicalKeyboardKey.arrowRight);
    expect(fixture.home.sectionItemFocusedIndex, 11);
  });
  testWidgets('held input cannot duplicate an in-flight shelf page',
      (tester) async {
    final fixture = TVFixture();
    addTearDown(() => fixture.dispose(tester));
    await fixture.mount(tester);
    final row = fixture.sections.sectionListModel.result![0];
    row.hasMore = true;
    fixture.sections.pendingDetail = Completer<void>();
    await enterContent(tester,fixture);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowRight);
    for (var i = 0; i < 35; i++) {
      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump(const Duration(milliseconds: 20));
    }
    await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    await tester.pumpAndSettle();
    expect(fixture.home.sectionItemFocusedIndex, 11);
    expect(fixture.sections.detailCalls, 1);
    fixture.sections.pendingDetail!.complete();
    await tester.pump();
  });
  testWidgets(
      'removing the focused shelf reveals a valid focus; empty catalogue returns to hero',
      (tester) async {
    final fixture = TVFixture();
    addTearDown(() => fixture.dispose(tester));
    await fixture.mount(tester);
    await enterContent(tester,fixture);
    await key(tester, LogicalKeyboardKey.arrowDown);
    expect(fixture.home.homeFocusedIndex, 3);
    fixture.sections.sectionListModel.result!.removeWhere((row) => row.id == 4);
    fixture.sections.notifyListeners();
    await tester.pump();
    await tester.pumpAndSettle();
    expect(fixture.home.homeFocusedIndex, 0);
    final firstCard = find.byWidgetPredicate((w) =>
        w is Semantics &&
        w.properties.focused == true &&
        w.properties.label == 'Story 1');
    expect(tester.getRect(firstCard).top, greaterThanOrEqualTo(216));
    fixture.sections.sectionListModel.result = [];
    fixture.sections.notifyListeners();
    await tester.pump();
    await tester.pumpAndSettle();
    expect(fixture.home.homeFocusedIndex, -1);
    expect(fixture.home.showBanner, isTrue);
  });
  testWidgets('remote reaches tabs only by pressing Up from the hero header', (tester) async {
    final fixture = TVFixture();
    fixture.home.sectionTypeModel.result!.add(
      tabs.Result.fromJson({'id': 4, 'name': 'TV Shows', 'type': 1}),
    );
    addTearDown(() => fixture.dispose(tester));
    await fixture.mount(tester);
    final browse = find.byType(TVHome);
    Finder tab(String label) => find.descendant(of: browse, matching: find.text(label));
    void expectTabFocused(String label) {
      expect(find.ancestor(of: tab(label), matching: find.byWidgetPredicate(
        (widget) => widget is Semantics && widget.properties.focused == true &&
            widget.properties.label == label,
      )), findsOneWidget);
    }
    expect(fixture.home.homeFocusedIndex, 0);
    expect(fixture.home.tvHeaderFocused, isFalse);
    await key(tester, LogicalKeyboardKey.arrowUp);
    expect(fixture.home.homeFocusedIndex, 0);
    expect(fixture.home.tvHeaderFocused, isFalse);

    await key(tester, LogicalKeyboardKey.escape);
    expect(fixture.home.homeFocusedIndex, -1);
    expect(fixture.home.showBanner, isTrue);
    expect(fixture.home.tvHeaderFocused, isFalse);
    expect(find.text('No'), findsNothing);
    expect(FocusManager.instance.primaryFocus?.debugLabel, 'TV browse');

    await key(tester, LogicalKeyboardKey.arrowUp);
    expectTabFocused('Home');
    await key(tester, LogicalKeyboardKey.arrowRight);
    expectTabFocused('Movies');
    await key(tester, LogicalKeyboardKey.arrowRight);
    expectTabFocused('TV Shows');
    await key(tester, LogicalKeyboardKey.arrowLeft);
    expectTabFocused('Movies');

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(fixture.home.tvHeaderFocused, isFalse);
    expect(fixture.home.homeFocusedIndex, -1);
    await key(tester, LogicalKeyboardKey.arrowUp);
    expectTabFocused('Home');
    await key(tester, LogicalKeyboardKey.arrowDown);
    expect(fixture.home.homeFocusedIndex, 0);
    expect(fixture.home.tvHeaderFocused, isFalse);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(fixture.home.homeFocusedIndex, -1);
    expect(fixture.home.tvHeaderFocused, isFalse);
    await key(tester, LogicalKeyboardKey.arrowDown);
    expect(fixture.home.homeFocusedIndex, 0);
    expect(FocusManager.instance.primaryFocus?.debugLabel, 'TV browse');
    expect(tester.takeException(), isNull);
  });

  for (final (label, id) in [
    ('Movies', 3),
    ('TV Shows', 4),
  ]) {
    testWidgets('$label shelf Back returns to the hero without focusing tabs', (tester) async {
      final fixture = TVFixture();
      fixture.home.sectionTypeModel.result!.add(
        tabs.Result.fromJson({'id': 4, 'name': 'TV Shows', 'type': 1}),
      );
      addTearDown(() => fixture.dispose(tester));
      await fixture.mount(tester);
      await tester.tap(find.descendant(of: find.byType(TVHome), matching: find.text(label)));
      await tester.pumpAndSettle();
      await enterContent(tester, fixture);
      expect(fixture.sections.lastRequestedType, id);
      await key(tester, LogicalKeyboardKey.arrowDown);
      expect(fixture.home.homeFocusedIndex, 3);
      if (label == 'Movies') {
        await key(tester, LogicalKeyboardKey.escape);
      } else {
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
      }
      expect(fixture.home.homeFocusedIndex, -1);
      expect(fixture.home.showBanner, isTrue);
      expect(fixture.home.tvHeaderFocused, isFalse);
      expect(FocusManager.instance.primaryFocus?.debugLabel, 'TV browse');
      expect(tester.takeException(), isNull);
    });
  }

  for (final size in [const Size(960, 540), const Size(1280, 720)]) {
    testWidgets('second shelf reclaims the header and reverse scrolling restores it at $size', (tester) async {
      final fixture = TVFixture();
      addTearDown(() => fixture.dispose(tester));
      const logo = 'https://fixture.invalid/title.png';
      final sections = fixture.sections.sectionListModel.result!;
      for (final row in [sections.first, sections.last]) {
        for (final item in row.data!) {
          item.tvMetadata = TvTileMetadata(
            titleLogo: logo,
            posterArtwork: item.tvMetadata.posterArtwork,
          );
        }
      }
      final image = tvImageProvider(logo,
          width: size.width * .26, height: size.height * .11, dpr: 1);
      final imageKey = await image.obtainKey(ImageConfiguration.empty);
      PaintingBinding.instance.imageCache.putIfAbsent(imageKey,
          () => OneFrameImageStreamCompleter(SynchronousFuture(
              ImageInfo(image: artwork.clone()))));
      await fixture.mount(tester, size: size);
      final browse = find.byType(TVHome);
      final title = find.byType(TvTitleArtwork);
      final synopsis = find.byKey(const ValueKey('tv-scene-description'));
      final cover = find.byKey(const ValueKey('tv-hero-clear-cover'));
      final movies = find.descendant(of: browse, matching: find.text('Movies'));
      final first = find.text('Tonight on Enjogerere');
      final second = find.text('Discover more');
      final anchor = find.byKey(const ValueKey('tv-home-fixed-anchor'));
      void expectRenderedArtwork(Finder parent) {
        final images = tester.widgetList<RawImage>(
            find.descendant(of: parent, matching: find.byType(RawImage)));
        expect(images.any((image) => image.image != null), isTrue);
      }
      expect(fixture.home.homeFocusedIndex, 0);
      expect(fixture.home.tvHeaderFocused, isFalse);
      expect(movies, findsOneWidget);
      expect(FocusManager.instance.primaryFocus?.debugLabel, 'TV browse');
      expectRenderedArtwork(cover);
      expectRenderedArtwork(title);
      final firstTop = tester.getTopLeft(first).dy;
      final initialTitle = tester.getRect(title);
      final initialSynopsis = tester.getRect(synopsis);
      final initialAnchor = tester.getRect(anchor);
      expect(initialTitle.bottom, lessThanOrEqualTo(initialSynopsis.top));
      expect(initialSynopsis.bottom, lessThan(firstTop));
      expect(tester.takeException(), isNull);

      await key(tester, LogicalKeyboardKey.arrowRight);
      expect(fixture.home.sectionItemFocusedIndex, 1);
      await key(tester, LogicalKeyboardKey.arrowRight);
      expect(fixture.home.sectionItemFocusedIndex, 2);
      await key(tester, LogicalKeyboardKey.arrowLeft);
      expect(fixture.home.sectionItemFocusedIndex, 1);
      await key(tester, LogicalKeyboardKey.arrowDown);
      expect(fixture.home.homeFocusedIndex, 3);
      expect(fixture.home.sectionItemFocusedIndex, 0);
      expect(fixture.home.tvHeaderFocused, isFalse);
      expect(FocusManager.instance.primaryFocus?.debugLabel, 'TV browse');
      expect(movies, findsNothing);
      expect(synopsis, findsNothing);
      expect(find.text('Featured titles need a refresh'), findsNothing);
      expectRenderedArtwork(cover);
      expectRenderedArtwork(title);
      expect(tester.getTopLeft(title).dy, lessThan(initialTitle.top));
      expect(tester.getBottomLeft(title).dy, lessThan(tester.getTopLeft(second).dy));
      expect(tester.getTopLeft(second).dy, lessThan(firstTop));
      expect(tester.getTopLeft(anchor).dy, greaterThan(tester.getTopLeft(second).dy));
      expect(tester.takeException(), isNull);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      expect(movies, findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpAndSettle();
      expect(fixture.home.homeFocusedIndex, 0);
      expect(fixture.home.sectionItemFocusedIndex, 1);
      expect(fixture.home.tvHeaderFocused, isFalse);
      expect(FocusManager.instance.primaryFocus?.debugLabel, 'TV browse');
      expect(movies, findsOneWidget);
      expect(tester.getRect(title), initialTitle);
      expect(tester.getRect(synopsis), initialSynopsis);
      expect(tester.getRect(anchor), initialAnchor);
      expect(tester.getTopLeft(first).dy, closeTo(firstTop, 1));
      expectRenderedArtwork(cover);
      expectRenderedArtwork(title);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('loaded home remains legible with enlarged text', (tester) async {
    final fixture = TVFixture();
    addTearDown(() => fixture.dispose(tester));
    await fixture.mount(tester, size: const Size(960, 540), textScale: 1.35);
    await capture(tester, 'signed-in-large-text-960x540');
    await enterContent(tester,fixture);
    await capture(tester, 'focused-large-text-960x540');
  });
  testWidgets(
      'empty home remains reachable; enlarged text and reduced motion render safely',
      (tester) async {
    final fixture = TVFixture(empty: true);
    addTearDown(() => fixture.dispose(tester));
    await fixture.mount(tester,
        size: const Size(960, 540), textScale: 1.35, reducedMotion: true);
    expect(find.text('Retry').hitTestable(), findsOneWidget);
    await enterContent(tester,fixture);
    expect(fixture.home.showBanner, isTrue);
    await capture(tester, 'empty-home-large-text-960x540');
    await key(tester, LogicalKeyboardKey.arrowLeft);
    expect(fixture.home.isSidebarExpanded, 0);
    await key(tester, LogicalKeyboardKey.escape);
    expect(fixture.home.isSidebarExpanded, 1);
  });
}

