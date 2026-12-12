import 'package:enjogerere/widget/tv_focus_tile.dart';
import 'package:enjogerere/widget/tv_remote_slider.dart';
import 'dart:async';
import 'dart:io';
import 'package:hive/hive.dart';
import 'package:enjogerere/utils/hive_service.dart';
import 'package:enjogerere/model/contentdetailmodel.dart';
import 'package:enjogerere/model/sectiondetailmodel.dart' as related;
import 'package:enjogerere/model/sectionbannermodel.dart' as banner;
import 'package:enjogerere/model/sectionlistmodel.dart' as shelf;
import 'package:enjogerere/provider/sectiondataprovider.dart';
import 'package:enjogerere/webservice/apiservices.dart';
import 'package:enjogerere/utils/tv_images.dart';
import 'package:flutter/foundation.dart' show SynchronousFuture;
import 'package:enjogerere/pages/detailstabs.dart';
import 'package:enjogerere/pages/tvmoviedetails.dart';
import 'package:enjogerere/provider/homeprovider.dart';
import 'package:enjogerere/provider/videodetailsprovider.dart';
import 'package:enjogerere/utils/tv_player_route.dart';
import 'package:enjogerere/utils/tv_preview_session.dart';
import 'package:enjogerere/utils/tv_remote_keys.dart';
import 'package:enjogerere/utils/constant.dart';
import 'package:enjogerere/widget/tv_description.dart';
import 'package:enjogerere/utils/tv_route_observer.dart';
import 'package:enjogerere/utils/tv_preview_preferences.dart';
import 'package:enjogerere/widget/tv_preview.dart';
import 'package:enjogerere/widget/tv_action_button.dart';
import 'package:enjogerere/widget/tv_catalogue_grid.dart';
import 'package:enjogerere/widget/tv_dialog.dart';
import 'package:enjogerere/widget/tv_login_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sidebarx/sidebarx.dart';
import 'support/tv_visual_fixture.dart';

class FakePreview extends TvPreviewDriver {
  final List<String> log;
  final String name;
  final Completer<void>? initGate, releaseGate;
  bool released = false;
  FakePreview(this.name, this.log, {this.initGate, this.releaseGate});
  @override Future<void> initialize() async { log.add('$name:init'); await initGate?.future; }
  @override Future<void> playMuted() async { log.add('$name:playMuted'); }
  @override Future<void> release() async { released = true; log.add('$name:release'); await releaseGate?.future; }
  @override bool get ready => !released;
  @override Widget get surface => const ColoredBox(color: Colors.green);
}
class FixtureMovie extends VideoDetailsProvider {
  FixtureMovie() {
    loading = false;
    contentDetailModel = ContentDetailModel.fromJson({'status': 200, 'result': [{
      'id': 71, 'name': 'THE LAST LIGHT', 'description': 'A journey beyond the familiar. One choice changes everything.',
      'landscape': '', 'thumbnail': '', 'is_premium': 0, 'is_rent': 0,
      'cast': [for (int i=0; i<12; i++) {'id': i+1, 'name': 'Performer ${i+1}', 'type': 'Actor', 'image': ''}]
    }]});
  }
  @override Future<void> getContentDetails(dynamic a, b, c, d) async {}
  @override Future<void> getRelatedDetails(int a, int b, int c, int d) async {}
}
class DelayedCatalogueApi extends ApiService {
  final listRequests=<int>[];int bannerCalls=0;
  final oldBanner=Completer<banner.SectionBannerModel>();
  final newBanner=Completer<banner.SectionBannerModel>();
  @override Future<banner.SectionBannerModel> sectionBanner(dynamic id, isHome) {bannerCalls++;return id==1 ? oldBanner.future : newBanner.future;}
  @override Future<shelf.SectionListModel> sectionList(dynamic id, isHome, page) async {
    listRequests.add(id as int);
    return shelf.SectionListModel.fromJson({'status':200,'current_page':1,'more_page':false,'result':[{'id':id,'title':'Section $id','data':[]}]});
  }
}
class PendingShelfApi extends ApiService {
  final requested=Completer<void>();
  final response=Completer<shelf.SectionListModel>();
  @override Future<shelf.SectionListModel> sectionList(dynamic id,isHome,page) {
    requested.complete();return response.future;
  }
}
Future<void> press(WidgetTester t, LogicalKeyboardKey k) async {
  await t.sendKeyEvent(k,physicalKey:k==LogicalKeyboardKey.goBack ? PhysicalKeyboardKey.escape : null); await t.pump(); await t.pump(const Duration(milliseconds: 220)); await t.pumpAndSettle();
}
Future<void> mount(WidgetTester t, Widget child, {Size size=const Size(1280,720), double scale=1, bool reducedMotion=false}) async {
  t.view.physicalSize=size; t.view.devicePixelRatio=1;
  addTearDown(() {t.view.resetPhysicalSize(); t.view.resetDevicePixelRatio();});
  await t.pumpWidget(RepaintBoundary(key: const ValueKey('repair-capture'), child: MaterialApp(
    navigatorObservers:[routeObserver],
    debugShowCheckedModeBanner: false, locale: const Locale('en'), localizationsDelegates: fixtureDelegates,
    builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale), disableAnimations: reducedMotion), child: child!),
    home: child)));
  await t.pumpAndSettle();
}
Future<void> shot(WidgetTester t, String name) async {
  expect(t.takeException(), isNull);
  await expectLater(find.byKey(const ValueKey('repair-capture')), matchesGoldenFile('visual_evidence/$name.png'));
}
void uiTest(String name, Future<void> Function(WidgetTester) callback) =>
  testWidgets(name, (tester) async {
    TvPreviewSession.resetIdleSchedulerForTests();
    try { await callback(tester); }
    finally { await tester.pumpWidget(const SizedBox()); await tester.pump(); }
  }, timeout: const Timeout(Duration(seconds:25)));
void main() {
  TestWidgetsFlutterBinding.ensureInitialized(); setupTVFixtureMocks();
  late Directory cacheDirectory;
  setUpAll(() async {
    await initTVFixtures();
    cacheDirectory=await Directory.systemTemp.createTemp('tv-ux-hive-');
    Hive.init(cacheDirectory.path);await HiveService.instance.initialize();
  });
  tearDownAll(() async {disposeTVFixtures();await HiveService.instance.closeHomeCacheBox();await cacheDirectory.delete(recursive:true);});
  tearDown(TvPreviewSession.resetIdleSchedulerForTests);
  test('preview rejects cleartext, credentials and unsupported embedded sites', () {
    expect(tvPreviewUri('http://example.com/a.mp4',''), isNull);
    expect(tvPreviewUri('https://u:p@example.com/a.mp4',''), isNull);
    expect(tvPreviewUri('https://example.com/a','YouTube'), isNull);
    expect(tvPreviewUri('https://example.com/a.m3u8','hls')?.scheme, 'https');
  });
  test('stalled initialization never blocks Play cancellation or late-starts audio', () async {
    final log=<String>[]; final init=Completer<void>(); final s=TvPreviewSession();
    final start=s.start(() => FakePreview('one',log,initGate:init));
    await Future<void>.delayed(Duration.zero);
    await TvPreviewSession.stopAll().timeout(const Duration(seconds:1));
    expect(log, ['one:init','one:release']);
    init.complete(); await start; expect(log.contains('one:playMuted'), isFalse); s.dispose();
  });
  test('new preview waits for old native decoder release', () async {
    final log=<String>[]; final gate=Completer<void>(); final a=TvPreviewSession(),b=TvPreviewSession();
    await a.start(() => FakePreview('a',log,releaseGate:gate));
    final next=b.start(() => FakePreview('b',log));
    await Future<void>.delayed(Duration.zero);
    expect(log, ['a:init','a:playMuted','a:release']);
    gate.complete(); await next;
    expect(log, ['a:init','a:playMuted','a:release','b:init','b:playMuted']);
    await b.stop(); a.dispose(); b.dispose();
  });
  test('slower section response cannot overwrite the newest destination', () async {
    Constant.userID='fixture';
    final api=DelayedCatalogueApi(); final provider=SectionDataProvider(api:api);
    final older=provider.loadCatalogue(1,'2');
    await Future<void>.delayed(Duration.zero);
    expect(api.listRequests,contains(1),reason:'Shelves must not wait for the pending banner');
    final newer=provider.loadCatalogue(2,'2');
    api.newBanner.complete(banner.SectionBannerModel.fromJson({'status':200,'result':[{'id':2,'name':'New destination'}]}));
    await newer;
    api.oldBanner.complete(banner.SectionBannerModel.fromJson({'status':200,'result':[{'id':1,'name':'Old destination'}]}));
    await older;
    expect(provider.sectionBannerModel.result,anyOf(isNull,isEmpty));expect(api.bannerCalls,0);
    expect(provider.sectionListModel.result!.single.id,2);
    expect(provider.loadingBanner,isFalse);expect(provider.loadingSectionInitial,isFalse);provider.dispose();
  });
  uiTest('QR login is primary and phone number is unavailable', (t) async {
    await mount(t,TvLoginView(dialCode:'+256',number:'',code:'481392',valid:false,
      onCountry:(){},onContinue:(){},onBack:(){},onRefresh:(){},onDelete:(){},onClear:(){},onDigit:(_){}), reducedMotion:true);
    // Real bundled image I/O must finish before taking the login capture.
    await t.runAsync(() => precacheImage(
      const AssetImage('assets/images/phone-scanning-qr-still.png'),
      t.element(find.byKey(const ValueKey('tv-qr-scan-illustration')))));
    await t.pump();
    expect(find.byKey(const ValueKey('tv-activation-qr')),findsOneWidget);
    expect(find.text('Mobile number'),findsNothing);
    expect(find.byIcon(Icons.qr_code_scanner_rounded), findsNothing);
    final illustration=t.widget<Image>(find.byKey(const ValueKey('tv-qr-scan-illustration')));
    expect((illustration.image as AssetImage).assetName, 'assets/images/phone-scanning-qr-still.png');
    final picture=t.getSize(find.byKey(const ValueKey('tv-qr-scan-illustration')));
    expect(picture.width/picture.height,closeTo(16/9,.001));
    await shot(t,'prime-qr-login-1280x720');
    expect(find.byWidgetPredicate((w)=>w is TvActionButton&&w.label=='Use phone number'),findsNothing);
  });
  uiTest('long synopsis expands and collapses using remote OK', (t) async {
    await mount(t,Scaffold(body:SizedBox(width:420,child:SingleChildScrollView(child:TvDescription(text:List.filled(30,'A story unfolds across the city.').join(' '))))));
    final more=t.widget<TvFocusTile>(find.byWidgetPredicate((w)=>w is TvFocusTile&&w.label=='Expand description'));
    more.onPressed!();await t.pumpAndSettle();
    expect(t.widget<Text>(find.byKey(const ValueKey('tv-description'))).maxLines,isNull);
    expect(find.byIcon(Icons.expand_less),findsOneWidget);
    await shot(t,'prime-description-expanded');
  });
  test('guest shelf requests never reach the catalogue transport', () async {
    Constant.userID=null;
    final api=DelayedCatalogueApi();final provider=SectionDataProvider(api:api);
    await provider.getSectionList(1,'2');
    expect(api.listRequests,isEmpty);expect(provider.sectionListModel.result,isNull);provider.dispose();
  });
  test('a shelf response arriving after logout is discarded', () async {
    Constant.userID='signed-in';
    final api=PendingShelfApi();final provider=SectionDataProvider(api:api);
    final request=provider.getSectionList(1,'2');await api.requested.future;
    Constant.userID=null;
    api.response.complete(shelf.SectionListModel.fromJson({'status':200,'result':[{'id':99,'title':'Protected','data':[]}]}));
    await request;expect(provider.sectionListModel.result,isNull);provider.dispose();
  });
  test('remote accepts held arrows and excludes key-up', () {
    const data=PhysicalKeyboardKey.arrowDown;
    expect(tvRemotePress(const KeyRepeatEvent(physicalKey:data,logicalKey:LogicalKeyboardKey.arrowDown,timeStamp:Duration.zero)), isTrue);
    expect(tvRemotePress(const KeyUpEvent(physicalKey:data,logicalKey:LogicalKeyboardKey.arrowDown,timeStamp:Duration.zero)), isFalse);
  });
  uiTest('preview dwells, fades in and releases on route coverage', (t) async {
    final policy=TvPreviewPreferences.instance;
    policy.enabled=true;policy.lowMemoryDevice=false;policy.remoteAllowed=true;
    final log=<String>[];
    await mount(t,Scaffold(body:TvPreview(url:'https://fixture.invalid/trailer.mp4',driverFactory:(_)=>FakePreview('preview',log))));
    expect(log,isEmpty);await t.pump(const Duration(milliseconds:800));expect(log,isEmpty);
    await t.pump(const Duration(milliseconds:500));await t.pump();
    expect(log,['preview:init','preview:playMuted']);
    final fade=t.widget<AnimatedOpacity>(find.descendant(of:find.byType(TvPreview),matching:find.byType(AnimatedOpacity)));
    expect(fade.opacity,1);expect(fade.duration,const Duration(milliseconds:450));
    final nav=Navigator.of(t.element(find.byType(TvPreview)));
    nav.push(MaterialPageRoute<void>(builder:(_)=>const Scaffold(body:Text('Options'))));await t.pumpAndSettle();
    expect(log.last,'preview:release');
    await t.pumpWidget(const SizedBox());await t.pump();policy.lowMemoryDevice=true;
  });
  uiTest('low-memory device retains poster without creating preview decoder', (t) async {
    final policy=TvPreviewPreferences.instance;policy.enabled=true;policy.lowMemoryDevice=true;
    var created=0;
    await mount(t,Scaffold(body:TvPreview(url:'https://fixture.invalid/trailer.mp4',driverFactory:(_){created++;return FakePreview('preview',[]);})));await t.pump(const Duration(seconds:3));
    expect(created,0);await t.pumpWidget(const SizedBox());await t.pump();
  });
  uiTest('held OK activates only once without changing button bounds', (t) async {
    var calls=0;
    await mount(t, Scaffold(body: Center(child: TvActionButton(label:'Play', autofocus:true, onPressed:()=>calls++))));
    final before=t.getRect(find.byType(TvActionButton));
    await t.sendKeyDownEvent(LogicalKeyboardKey.select);
    for(var i=0;i<6;i++) {await t.sendKeyRepeatEvent(LogicalKeyboardKey.select);}
    await t.sendKeyUpEvent(LogicalKeyboardKey.select); await t.pump();
    expect(calls,1); expect(t.getRect(find.byType(TvActionButton)),before);
  });
  uiTest('picture sliders adjust horizontally and traverse vertically without traps', (t) async {
    var zoom=1.0,pan=0.0;
    final zoomFocus=FocusNode(),panFocus=FocusNode(),doneFocus=FocusNode();
    addTearDown(zoomFocus.dispose);addTearDown(panFocus.dispose);addTearDown(doneFocus.dispose);
    await mount(t,StatefulBuilder(builder:(context,setState)=>Scaffold(body:Column(children:[
      TvRemoteSlider(label:'Zoom',value:zoom,min:1,max:3,divisions:40,focusNode:zoomFocus,autofocus:true,onChanged:(v)=>setState(()=>zoom=v)),
      TvRemoteSlider(label:'Horizontal position',value:pan,min:-1,max:1,divisions:40,focusNode:panFocus,onChanged:(v)=>setState(()=>pan=v)),
      TvActionButton(label:'Done',focusNode:doneFocus,onPressed:(){})]))));
    await press(t,LogicalKeyboardKey.arrowRight);expect(zoom,closeTo(1.05,.001));
    await press(t,LogicalKeyboardKey.arrowDown);expect(panFocus.hasFocus,isTrue);
    await press(t,LogicalKeyboardKey.arrowLeft);expect(pan,closeTo(-.05,.001));
    await press(t,LogicalKeyboardKey.arrowDown);expect(doneFocus.hasFocus,isTrue);
    await press(t,LogicalKeyboardKey.arrowUp);expect(panFocus.hasFocus,isTrue);
    await press(t,LogicalKeyboardKey.select);expect(doneFocus.hasFocus,isTrue);
  });
  uiTest('native option rows ignore held OK repeats', (t) async {
    var calls=0;
    await mount(t,Scaffold(body:TvDialogShell(title:const Text('Audio tracks'),children:[
      ListTile(autofocus:true,title:const Text('Original audio'),onTap:()=>calls++)],
      actions:[TvActionButton(label:'Close',onPressed:(){})])));
    await t.sendKeyDownEvent(LogicalKeyboardKey.select);
    for(var i=0;i<5;i++) {await t.sendKeyRepeatEvent(LogicalKeyboardKey.select);}
    await t.sendKeyUpEvent(LogicalKeyboardKey.select);await t.pump();expect(calls,1);
  });
  uiTest('choice dialog reaches all options, selects and restores origin', (t) async {
    String? selected; final focus=FocusNode(); addTearDown(focus.dispose);
    await mount(t, Scaffold(body: Builder(builder:(context)=>Center(child: TvActionButton(label:'Quality',focusNode:focus,autofocus:true,
      onPressed:() async {selected=await showTvChoices<String>(context,title:'Playback quality',options:const [TvChoice('Auto','auto'),TvChoice('720p','720'),TvChoice('1080p','1080')]);})))));
    await press(t,LogicalKeyboardKey.select);
    await press(t,LogicalKeyboardKey.arrowDown); await press(t,LogicalKeyboardKey.arrowDown);
    await shot(t,'glass-quality-dialog-1280x720');
    await press(t,LogicalKeyboardKey.select);
    expect(selected,'1080'); expect(focus.hasFocus,isTrue);
    await press(t,LogicalKeyboardKey.select); await press(t,LogicalKeyboardKey.goBack);
    expect(find.text('Playback quality'),findsNothing); expect(focus.hasFocus,isTrue);
  });
  for(final size in [const Size(960,540),const Size(1280,720)]) {
    uiTest('Website QR activation stays available at $size', (t) async {
      await mount(t,TvLoginView(dialCode:'+256',number:'',code:'481392',valid:false,
        onCountry:(){},onContinue:(){},onBack:(){},onRefresh:(){},
        onDelete:(){},onClear:(){},onDigit:(_){}),size:size);
      expect(find.byKey(const ValueKey('tv-activation-qr')),findsOneWidget);
      expect(find.text('Mobile number'),findsNothing);
      expect(find.byWidgetPredicate((w)=>w is TvActionButton&&w.label=='Use phone number'),findsNothing);
      expect(t.takeException(),isNull);
    });
  }
  uiTest('Website QR remains available at 150 percent text', (t) async {
    await mount(t,TvLoginView(dialCode:'+256',number:'',code:'481392',valid:false,
      onCountry:(){},onContinue:(){},onBack:(){},onRefresh:(){},
      onDelete:(){},onClear:(){},onDigit:(_){}),size:const Size(960,540),scale:1.5);
    expect(find.byKey(const ValueKey('tv-activation-qr')),findsOneWidget);
    expect(find.text('Mobile number'),findsNothing);
    expect(t.takeException(),isNull);
  });
  uiTest('embedded trailers retain explicit playback instead of an ineligible preview toggle', (t) async {
    final policy=TvPreviewPreferences.instance;policy.enabled=true;policy.lowMemoryDevice=false;policy.remoteAllowed=true;
    final movie=FixtureMovie(),home=FixtureHome();final controller=SidebarXController(selectedIndex:0);
    movie.contentDetailModel.result!.first..trailerUrl='https://www.youtube.com/watch?v=fixture'..trailerType='youtube';
    await mount(t,ChangeNotifierProvider<HomeProvider>.value(value:home,child:TVMovieDetails(71,0,1,1,provider:movie,controller:controller)));
    expect(find.byWidgetPredicate((w)=>w is TvActionButton&&w.label=='Watch trailer'),findsOneWidget);expect(find.text('Stop preview'),findsNothing);
    await t.pumpWidget(const SizedBox());await t.pump();movie.dispose();home.dispose();controller.dispose();policy.lowMemoryDevice=true;
  });
  uiTest('actual Movie Details enables Play with missing artwork and no VJ tag', (t) async {
    final movie=FixtureMovie(),home=FixtureHome(); final controller=SidebarXController(selectedIndex:0);
    await mount(t,MultiProvider(providers:[ChangeNotifierProvider<HomeProvider>.value(value:home)],child:TVMovieDetails(71,0,1,1,provider:movie,controller:controller)));
    final play=t.widgetList<TvActionButton>(find.byType(TvActionButton)).firstWhere((b)=>b.label=='Play');
    expect(play.onPressed,isNotNull); expect(play.focusNode!.hasFocus,isTrue);
    expect(find.textContaining('VJ'),findsNothing);
    await shot(t,'glass-movie-details-cold-art-1280x720');
    final hero=tvImageProvider('https://fixture.invalid/hero.png',width:1280,height:720,dpr:1);
    final heroKey=await hero.obtainKey(ImageConfiguration.empty);
    PaintingBinding.instance.imageCache.putIfAbsent(heroKey,()=>OneFrameImageStreamCompleter(SynchronousFuture(ImageInfo(image:artwork.clone()))));
    movie.contentDetailModel.result!.first.landscape='https://fixture.invalid/hero.png';
    movie.notifyListeners();await t.pumpAndSettle();
    await shot(t,'glass-movie-details-warm-art-1280x720');
    await t.pumpWidget(const SizedBox()); await t.pump(); movie.dispose();home.dispose();controller.dispose();
    PaintingBinding.instance.imageCache.clear();PaintingBinding.instance.imageCache.clearLiveImages();
  });
  uiTest('Cast uses available height and grid selection survives route return', (t) async {
    var selected=-1;
    await mount(t,Scaffold(backgroundColor:const Color(0xff03071e),body:Padding(padding:const EdgeInsets.all(36),child:Column(children:[
      const Text('Cast',style:TextStyle(color:Colors.white,fontSize:26)),Expanded(child:TvCatalogueGrid(cast:true,items:[for(var i=0;i<16;i++) TvGridItem(id:'$i',title:'Performer ${i+1}',image:'',subtitle:'Actor',onPressed:()=>selected=i)]))]))));
    await press(t,LogicalKeyboardKey.tab); for(var i=0;i<5;i++)await press(t,LogicalKeyboardKey.arrowRight);

    await press(t,LogicalKeyboardKey.select); expect(selected,greaterThanOrEqualTo(5));
    expect(find.text('Performer ${selected+1}'),findsNothing);
    final before=FocusManager.instance.primaryFocus;
    final nav=Navigator.of(t.element(find.byType(TvCatalogueGrid)));
    nav.push(MaterialPageRoute<void>(builder:(_)=>const Scaffold(body:Text('Credit details'))));await t.pumpAndSettle();nav.pop();await t.pumpAndSettle();
    expect(FocusManager.instance.primaryFocus,before);
  });
  uiTest('actual Cast uses a remote grid with a reachable Back action', (t) async {
    final movie=FixtureMovie(),home=FixtureHome();final controller=SidebarXController(selectedIndex:0);
    await mount(t,MultiProvider(providers:[ChangeNotifierProvider<HomeProvider>.value(value:home),
      ChangeNotifierProvider<VideoDetailsProvider>.value(value:movie)],child:TabItems(pageId:1,tabId:2,videoId:71,subVideoType:0,videoType:1,typeId:1,controller:controller)));
    await press(t,LogicalKeyboardKey.arrowDown);await press(t,LogicalKeyboardKey.arrowDown);
    expect(find.byType(TvCatalogueGrid),findsOneWidget);expect(find.byWidgetPredicate((w)=>w is TvActionButton&&w.label=='Back'),findsOneWidget);
    await shot(t,'glass-cast-grid-1280x720');
    await t.pumpWidget(const SizedBox());await t.pump();movie.dispose();home.dispose();controller.dispose();
  });
  uiTest('actual More like this fills the screen with a remote grid', (t) async {
    final movie=FixtureMovie(),home=FixtureHome(); final controller=SidebarXController(selectedIndex:0);
    movie.morePage=false;
    movie.relatedList=related.SectionDetailModel.fromJson({'status':200,'result':[for(var i=0;i<18;i++) {
      'id':i+1,'video_type':1,'type_id':1,'name':'Story ${i+1}','thumbnail':'https://fixture.invalid/poster.png','tv_ui':{'poster_url':'https://fixture.invalid/poster.png'}
    }]}).result!;
    final heroImage=tvImageProvider('https://fixture.invalid/poster.png',width:1280,height:720,dpr:1);
    final heroImageKey=await heroImage.obtainKey(ImageConfiguration.empty);
    PaintingBinding.instance.imageCache.putIfAbsent(heroImageKey,()=>OneFrameImageStreamCompleter(SynchronousFuture(ImageInfo(image:artwork.clone()))));
    final image=tvImageProvider('https://fixture.invalid/poster.png',width:320,height:180,dpr:1);
    final imageKey=await image.obtainKey(ImageConfiguration.empty);
    PaintingBinding.instance.imageCache.putIfAbsent(imageKey,()=>OneFrameImageStreamCompleter(SynchronousFuture(ImageInfo(image:artwork.clone()))));
    await mount(t,MultiProvider(providers:[ChangeNotifierProvider<HomeProvider>.value(value:home),
      ChangeNotifierProvider<VideoDetailsProvider>.value(value:movie)],child:TabItems(pageId:1,tabId:1,videoId:71,subVideoType:0,videoType:1,typeId:1,controller:controller)));
    await press(t,LogicalKeyboardKey.arrowDown);
    expect(t.getRect(find.byKey(const ValueKey('tv-page-backdrop'))),const Rect.fromLTWH(0,0,1280,720));
    await shot(t,'glass-more-like-this-1280x720');
    expect(find.byType(TvCatalogueGrid),findsOneWidget);
    await t.pumpWidget(const SizedBox());await t.pump();movie.dispose();home.dispose();controller.dispose();
    PaintingBinding.instance.imageCache.clear();PaintingBinding.instance.imageCache.clearLiveImages();
  });
  uiTest('related cards remain entirely visible while navigating lower rows', (t) async {
    await mount(t,Scaffold(backgroundColor:const Color(0xff00050d),body:Padding(padding:const EdgeInsets.all(36),child:TvCatalogueGrid(items:[for(var i=0;i<36;i++)TvGridItem(id:'$i',title:'Title $i',image:'',onPressed:(){})]))));
    await press(t,LogicalKeyboardKey.tab);
    final initial=t.getRect(find.byKey(const ValueKey('tv-catalogue-card-0:0')));
    for(var i=0;i<5;i++)await press(t,LogicalKeyboardKey.arrowRight);
    final card=find.byKey(const ValueKey('tv-catalogue-card-5:5'));
    expect(t.getRect(card).left,closeTo(initial.left,1));
    final rect=t.getRect(card);
    expect(rect.top,greaterThanOrEqualTo(36));expect(rect.bottom,lessThanOrEqualTo(684));
    await shot(t,'prime-related-lower-row-focus');
  });
  uiTest('opaque zero-duration player handoff leaves no Details in painted output', (t) async {
    await mount(t,Scaffold(body:Builder(builder:(context)=>TvActionButton(label:'Details',autofocus:true,onPressed:()=>Navigator.push(context,TvPlayerRoute<void>(builder:(_)=>const Scaffold(backgroundColor:Colors.black,body:Center(child:Text('PLAYER',style:TextStyle(color:Colors.white))))))))));
    await press(t,LogicalKeyboardKey.select);
    expect(find.text('Details'),findsNothing);expect(find.text('PLAYER'),findsOneWidget);
    await shot(t,'player-opaque-handoff-1280x720');
  });
  uiTest('signed-in Movies section opens browsing', (t) async {
    final f=TVFixture(signedIn:true);addTearDown(()=>f.dispose(t));await f.mount(t);
    await press(t, LogicalKeyboardKey.goBack);
    expect(f.home.showBanner, isTrue);
    expect(f.home.tvHeaderFocused, isFalse);
    await press(t, LogicalKeyboardKey.arrowUp);
    expect(f.home.tvHeaderFocused, isTrue);
    await press(t, LogicalKeyboardKey.arrowRight);
    await press(t,LogicalKeyboardKey.select);
    expect(f.home.selectedIndex,2);expect(f.sections.lastRequestedType,3);
    expect(find.text('Tonight on Enjogerere'),findsOneWidget);
    expect(find.text('Sign in with your phone'),findsNothing);
  });
}

