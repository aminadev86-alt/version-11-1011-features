import 'dart:io';
import 'package:enjogerere/services/tv_presentation.dart';
import 'package:enjogerere/utils/tv_preview_session.dart';
import 'package:enjogerere/utils/tv_route_observer.dart';
import 'dart:async';
import 'dart:ui' as ui;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:enjogerere/model/sectionbannermodel.dart' as banner;
import 'package:enjogerere/model/sectionlistmodel.dart' as shelf;
import 'package:enjogerere/model/sectiontypemodel.dart' as tabs;
import 'package:enjogerere/pages/home.dart';
import 'package:enjogerere/provider/generalprovider.dart';
import 'package:enjogerere/provider/homeprovider.dart';
import 'package:enjogerere/provider/sectiondataprovider.dart';
import 'package:enjogerere/utils/constant.dart';
import 'package:enjogerere/utils/tv_shelf_layout.dart';
import 'package:enjogerere/utils/tv_images.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show SynchronousFuture;
import 'package:flutter/services.dart';
import 'package:flutter_locales/flutter_locales.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart' show GoogleFonts;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

late ui.Image artwork;
Directory? fixtureCacheDirectory;
final List<LocalizationsDelegate<dynamic>> fixtureDelegates = [];

/// Load real application translations outside FakeAsync. This keeps fresh test
/// mounts synchronous without replacing any customer-visible translation text.
class ReadyLocaleDelegate extends LocalizationsDelegate<dynamic> {
  final LocalizationsDelegate<dynamic> source;
  final dynamic resource;
  ReadyLocaleDelegate(this.source, this.resource);
  @override
  Type get type => source.type;
  @override
  bool isSupported(Locale locale) => source.isSupported(locale);
  @override
  Future<dynamic> load(Locale locale) => SynchronousFuture<dynamic>(resource);
  @override
  bool shouldReload(LocalizationsDelegate<dynamic> old) => false;
}

Future<void> initTVFixtures() async {
  fixtureCacheDirectory=await Directory.systemTemp.createTemp('tv-ui-artwork-');
  SharedPreferences.setMockInitialValues({'userIsKid': '0'});
  await Firebase.initializeApp();
  await Locales.init(['en']);
  for (final delegate in Locales.delegates) {
    fixtureDelegates.add(
        ReadyLocaleDelegate(delegate, await delegate.load(const Locale('en'))));
  }
  GoogleFonts.config.allowRuntimeFetching = false;
  for (final weight in [
    FontWeight.w400,
    FontWeight.w500,
    FontWeight.w600,
    FontWeight.w700,
    FontWeight.w800,
    FontWeight.w900
  ]) {
    GoogleFonts.inter(fontWeight: weight);
  }
  await GoogleFonts.pendingFonts();
  final copy=FontLoader('TvSans');
  for(final weight in ['Regular','Medium','SemiBold']){copy.addFont(rootBundle.load('assets/fonts/condensed/TvSans-$weight.ttf'));}
  await copy.load();
  final icons = FontLoader('MaterialIcons')
    ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  await icons.load();
  for (final name in [
    'OneSignal',
    'OneSignal#notifications',
    'OneSignal#user'
  ]) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(MethodChannel(name), (call) async => null);
  }
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  const bounds = Rect.fromLTWH(0, 0, 1280, 720);
  canvas.drawRect(
      bounds,
      Paint()
        ..shader = const LinearGradient(colors: [
          Color(0xff07131b),
          Color(0xff224d52),
          Color(0xffb57a40)
        ]).createShader(bounds));
  canvas.drawCircle(
      const Offset(1000, 225), 115, Paint()..color = const Color(0xfff3bd78));
  canvas.drawPath(
      Path()
        ..moveTo(450, 720)
        ..lineTo(820, 280)
        ..lineTo(1080, 720)
        ..close(),
      Paint()..color = const Color(0xff16313b));
  canvas.drawPath(
      Path()
        ..moveTo(750, 720)
        ..lineTo(1150, 350)
        ..lineTo(1400, 720)
        ..close(),
      Paint()..color = const Color(0xff10242d));
  canvas.drawCircle(
      const Offset(1025, 425), 24, Paint()..color = const Color(0xff070d13));
  canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(1002, 449, 46, 140), const Radius.circular(12)),
      Paint()..color = const Color(0xff070d13));
  final picture = recorder.endRecording();
  artwork = await picture.toImage(1280, 720);
  picture.dispose();
}

void setupTVFixtureMocks() {
  setupFirebaseCoreMocks();
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
    const MethodChannel('plugins.flutter.io/path_provider'),(call)async=>fixtureCacheDirectory?.path);

}

void disposeTVFixtures() {
  artwork.dispose();
}

class FixtureHome extends HomeProvider {
  @override Future<bool> restoreSectionType()async=>false;
  @override
  Future<void> getSectionType() async {
    loading = false;
    notifyListeners();
  }
}

class FixtureGeneral extends GeneralProvider {
  @override
  Future<void> getGeneralsetting() async {}
}

class FixtureSections extends SectionDataProvider {
  int? lastRequestedType;
  @override
  Future<void> loadCatalogue(dynamic typeId, dynamic isHomePage,
      {bool includeShelves = true}) async {
    lastRequestedType = typeId as int?;
    await getSectionBanner(typeId, isHomePage);
    if (includeShelves) await getSectionList(typeId, isHomePage);
  }

  int nextPageCalls = 0, detailCalls = 0;
  Completer<void>? pendingDetail;
  @override
  Future<void> getSectionBanner(dynamic id, dynamic isHome,
      {int? requestGeneration}) async {
    loadingBanner = false;
  }

  @override
  Future<void> getSectionList(dynamic id, dynamic isHome,
      {bool isLoadMore = false, int? requestGeneration}) async {
    if (isLoadMore) nextPageCalls++;
    loadingSectionInitial = false;
    loadingSectionMore = false;
  }

  @override
  Future<void> getSectionDetailList({required int sectionId}) async {
    detailCalls++;
    if (pendingDetail != null) await pendingDetail!.future;
    final row = sectionListModel.result!.firstWhere((r) => r.id == sectionId);
    row.hasMore = false;
    notifyListeners();
  }
}

class TVFixture {
  late final FixtureHome home;
  late final FixtureSections sections;
  late final FixtureGeneral general;
  final bool signedIn;
  TVFixture({this.signedIn = true, bool empty = false}) {
    Constant.isTV = true;
    Constant.userID = signedIn ? 'visual-fixture-user' : null;
    SharedPreferences.setMockInitialValues(
        {'userIsKid': '0', if (signedIn) 'userid': 'visual-fixture-user'});
    home = FixtureHome()
      ..selectedIndex = 0
      ..homePageIndex = 0
      ..sectionTypeModel = tabs.SectionTypeModel.fromJson({
        'status': 200,
        'result': [
          {'id': 0, 'name': 'Home', 'type': 0},
          {'id': -3, 'name': 'Search', 'type': -3},
          {'id': 3, 'name': 'Movies', 'type': 1},
          {'id': -6, 'name': signedIn ? 'Settings' : 'Login', 'type': -6},
        ]
      });
    home.controller.selectIndex(0);
    sections = FixtureSections()
      ..sectionBannerModel = banner.SectionBannerModel.fromJson({
        'status': 200,
        'result': empty
            ? []
            : [
                {
                  'id': 1,
                  'name': 'THE LAST LIGHT',
                  'description':
                      'A journey beyond the familiar. One choice changes everything.',
                  'landscape': 'https://fixture.invalid/hero.png',
                  'thumbnail': 'https://fixture.invalid/poster.png',
                  'tv_ui':{'poster_url':'https://fixture.invalid/poster.png'},
                  'video_type': 1,
                  'type_id': 0,
                  'is_premium': 0,
                  'is_rent': 0
                }
              ]
      })
      ..sectionListModel = shelf.SectionListModel.fromJson({
        'status': 200,
        'current_page': 1,
        'more_page': false,
        'result': empty
            ? []
            : [
                _row(1, 'Tonight on Enjogerere', 'landscape', 1, 12),
                _row(2, 'Empty row', 'landscape', 1, 0),
                _row(3, 'Unknown component', 'landscape', 999, 2),
                _row(4, 'Discover more', 'potrait', 1, 8),
              ]
      });
    general = FixtureGeneral();
  }
  static Map<String, dynamic> _row(
          int id, String title, String layout, int type, int count) =>
      {
        'id': id,
        'title': title,
        'video_type': type,
        'type_id': 0,
        'screen_layout': layout,
        'more_page': false,
        'data': [
          for (var i = 0; i < count; i++)
            {
              'id': id * 100 + i,
              'name': 'Story ${i + 1}',
              'description':
                  'An unforgettable journey. Every story has a turning point.',
              'video_type': 1,
              'type_id': 0,
              'thumbnail': 'https://fixture.invalid/poster.png',
                  'tv_ui':{'poster_url':'https://fixture.invalid/poster.png'},
              'landscape': 'https://fixture.invalid/hero.png'
            }
        ]
      };
  Future<void> mount(WidgetTester tester,
      {Size size = const Size(1280, 720),
      double textScale = 1,
      bool reducedMotion = false,
      bool highContrast = false,TvPresentationController? presentation}) async {
    TvPreviewSession.resetIdleSchedulerForTests();
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    for (final url in ['hero.png', 'poster.png']) {
      for (final dimensions in [
        [size.width.toInt().clamp(1, 1280), size.height.toInt().clamp(1, 720)],
        [224, 126],
        [320,180],[640,360],[1280,720],
        [TvShelfLayout.landscapeFor(size.width).width.round(), TvShelfLayout.landscapeFor(size.width).height.round()],
        [150, 225]
      ]) {
        final provider = tvImageProvider('https://fixture.invalid/$url',
            width:dimensions[0].toDouble(),height:dimensions[1].toDouble(),dpr:1);
        final key = await provider.obtainKey(ImageConfiguration.empty);
        PaintingBinding.instance.imageCache.putIfAbsent(
            key,
            () => OneFrameImageStreamCompleter(
                SynchronousFuture(ImageInfo(image: artwork.clone()))));
      }
    }
    await tester.pumpWidget(RepaintBoundary(
        key: const ValueKey('tv-capture'),
        child: MultiProvider(
            providers: [
              ChangeNotifierProvider<HomeProvider>.value(value: home),
              ChangeNotifierProvider<SectionDataProvider>.value(
                  value: sections),
              ChangeNotifierProvider<GeneralProvider>.value(value: general),
            ],
            child: MaterialApp(
                debugShowCheckedModeBanner: false,
                navigatorObservers: [routeObserver],
                locale: const Locale('en'),
                localizationsDelegates: fixtureDelegates,
                supportedLocales: Locales.supportedLocales,
                builder: (context, child) => MediaQuery(
                    data: MediaQuery.of(context).copyWith(
                        textScaler: TextScaler.linear(textScale),
                        disableAnimations: reducedMotion,
                        highContrast: highContrast),
                    child:presentation==null?child!:TvPresentationScope(notifier:presentation,child:child!)),
                home: const Home(pageName: 'Home')))));
    // Allow asynchronous localization delegates to finish before interacting.
    // Fake time alone cannot complete rootBundle I/O across a fresh app mount.
    for (var frame = 0;
        frame < 10 && find.byType(Home).evaluate().isEmpty;
        frame++) {
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 30));
      });
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.byType(Home), findsOneWidget,
        reason: 'Full application shell must be mounted before remote input');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pumpAndSettle();
  }

  Future<void> dispose(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    home.dispose();
    sections.dispose();
    general.dispose();
    home.controller.dispose();
    home.sidebarFocusNode.dispose();
    home.contentFocusNode.dispose();
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  }
}

