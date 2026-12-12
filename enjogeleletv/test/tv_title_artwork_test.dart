import 'dart:ui' as ui;
import 'package:enjogerere/model/contentdetailmodel.dart' as detail;
import 'package:enjogerere/model/sectionbannermodel.dart' as banner;
import 'package:enjogerere/model/tv_tile_metadata.dart';
import 'package:enjogerere/utils/tv_images.dart';
import 'package:enjogerere/widget/tv_action_button.dart';
import 'package:enjogerere/widget/tv_detail_scene.dart';
import 'package:enjogerere/widget/tv_title_artwork.dart';
import 'package:enjogerere/widget/tv_poster_title_artwork.dart';
import 'package:flutter/foundation.dart' show SynchronousFuture;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'support/tv_visual_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();setupTVFixtureMocks();
  late ui.Image logo;
  setUpAll(() async {
    await initTVFixtures();
    final recorder=ui.PictureRecorder();final canvas=Canvas(recorder);
    final painter=TextPainter(text:TextSpan(text:'The Last Light',style:GoogleFonts.inter(
      color:Colors.white,fontSize:74,fontWeight:FontWeight.w500)),
      maxLines:1,textDirection:TextDirection.ltr)..layout(maxWidth:640);
    expect(painter.didExceedMaxLines,isFalse,reason:'The fixture must use the loaded proportional font, not test block glyphs.');
    painter.paint(canvas,const Offset(0,15));painter.dispose();
    final picture=recorder.endRecording();logo=await picture.toImage(640,128);picture.dispose();
  });
  tearDownAll(() {logo.dispose();disposeTVFixtures();});
  test('legacy generated lettering and poster compositor URLs are discarded',(){
    final old=TvTileMetadata.fromJson({'title_logo_url':'https://roman.enjogerere.com/api/title-artwork/movie/7.png',
      'poster_url':'https://roman.enjogerere.com/api/tv-poster/movie/7/landscape.jpg'});
    expect(old.titleLogo,isNull);expect(old.posterArtwork,isNull);
    final designed=TvTileMetadata.fromJson({'title_logo_url':'https://image.tmdb.org/t/p/w500/official.png'});
    expect(designed.titleLogo,'https://image.tmdb.org/t/p/w500/official.png');
    expect(TvTileMetadata.fromContentJson({'id':7,'video_type':1}).posterArtwork,isNull);
  });
  test('title-logo URLs are optional secure metadata and persist through hero/details caching', () {
    for(final value in ['http://example.com/a.png','https://user:secret@example.com/a.png','/a.png','']) {
      expect(TvTileMetadata.fromJson({'title_logo_url':value}).titleLogo,isNull);
    }
    final payload={'id':1,'tv_ui':{'title_logo_url':'https://images.example.com/logo.webp'}};
    final d=detail.Result.fromJson(payload);final b=banner.Result.fromJson(payload);
    expect(detail.Result.fromJson(d.toJson()).tvMetadata.titleLogo,'https://images.example.com/logo.webp');
    expect(banner.Result.fromJson(b.toJson()).tvMetadata.titleLogo,d.tvMetadata.titleLogo);
  });
  test('catalogue identities always resolve image title artwork', () {
    expect(TvTileMetadata.fromContentJson({'id':7,'video_type':1}).titleLogo,contains('/designed-title/movie/7.png?art=designed2'));
    expect(TvTileMetadata.fromContentJson({'id':7,'video_type':2}).titleLogo,contains('/designed-title/series/7.png?art=designed2'));
    expect(TvTileMetadata.fromContentJson({'id':7,'video_type':2,'tv_ui':{'title_logo_url':'https://images.example.com/custom.png'}}).titleLogo,'https://images.example.com/custom.png');
    expect(TvTileMetadata.fromContentJson({'id':0,'video_type':2}).titleLogo,isNull);
    expect(TvTileMetadata.fromContentJson({'id':7,'video_type':1,'updated_at':'2026-10-30 03:12:00'}).titleLogo,contains('?v=2026-10-30'));

  });
  test('artwork decode keys are shared and remain bounded', () {
    expect(tvDecodeSize(220,124,1),tvDecodeSize(320,180,1));
    expect(tvDecodeSize(1920,1080,3),const Size(1280,720));
    expect(tvFirstArtwork(['',null,'wide.jpg','poster.jpg']),'wide.jpg');
  });
  testWidgets('missing title artwork never creates text inside a finite hero', (t) async {
    const title='An unusually long movie title with several words that must remain visible without cutting the final chapter';
    await t.pumpWidget(const MaterialApp(home:Scaffold(body:SizedBox(width:420,height:110,
      child:TvTitleArtwork(title:title)))));
    await t.pumpAndSettle();
    expect(find.text(title),findsNothing);
    expect(find.byType(Image),findsNothing);
    expect(t.takeException(),isNull);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('poster restores authentic logo without ordinary text or generated artwork', (t) async {
    t.view.devicePixelRatio=1;
    addTearDown(t.view.resetDevicePixelRatio);
    const url='https://fixture.invalid/official-poster-logo.png';
    final provider=tvImageProvider(url,width:200*.88,height:112*.33,dpr:1);
    final key=await provider.obtainKey(ImageConfiguration.empty);
    PaintingBinding.instance.imageCache.putIfAbsent(key,()=>OneFrameImageStreamCompleter(
      SynchronousFuture(ImageInfo(image:logo.clone()))));
    Widget page(String? source,{String? fallback})=>MaterialApp(home:Scaffold(body:Center(
      child:SizedBox(width:200,height:112,child:Stack(fit:StackFit.expand,children:[
        const ColoredBox(color:Colors.black),
        TvPosterTitleArtwork(url:source,fallback:fallback),
      ])))));
    await t.pumpWidget(page(url));await t.pumpAndSettle();
    final art=find.byKey(const ValueKey('tv-poster-logo:https://fixture.invalid/official-poster-logo.png'));
    expect(art,findsOneWidget);
    expect(t.widget<Image>(art).fit,BoxFit.contain);
    expect(t.getRect(art).width,lessThanOrEqualTo(176));
    expect(find.text('The Last Light'),findsNothing);
    await t.pumpWidget(page('https://fixture.invalid/title-artwork/movie/7.png',fallback:url));await t.pumpAndSettle();
    expect(art,findsOneWidget);
    await t.pumpWidget(page('https://fixture.invalid/title-artwork/movie/7.png'));await t.pumpAndSettle();
    expect(find.byType(Image),findsNothing);
    expect(find.text('The Last Light'),findsNothing);
    expect(t.takeException(),isNull);
    await t.pumpWidget(const SizedBox());await t.pump();
    PaintingBinding.instance.imageCache.evict(key);
  });
  for(final size in [const Size(960,540),const Size(1280,720)]) {
    testWidgets('title artwork is bounded and missing artwork never shows ordinary title text at $size', (t) async {
      t.view.physicalSize=size;t.view.devicePixelRatio=1;
      addTearDown(() {t.view.resetPhysicalSize();t.view.resetDevicePixelRatio();});
      const url='https://fixture.invalid/title-logo.png';
      final width=(size.width*.26).clamp(200.0,340.0),height=(size.height*.11).clamp(56.0,88.0);
      final provider=tvImageProvider(url,width:width,height:height,dpr:1);
      final key=await provider.obtainKey(ImageConfiguration.empty);
      PaintingBinding.instance.imageCache.putIfAbsent(key,()=>OneFrameImageStreamCompleter(
        SynchronousFuture(ImageInfo(image:logo.clone()))));
      Widget page(String? logoUrl) => RepaintBoundary(key:const ValueKey('title-capture'),child:MaterialApp(
        debugShowCheckedModeBanner:false,home:Scaffold(backgroundColor:const Color(0xff080f18),body:TvDetailScene(
          title:'The Last Light',titleLogo:logoUrl,artwork:'',metadata:'2026  ·  Drama  ·  Audio: Luganda',
          description:'One choice changes everything. A story worth discovering.',previewEnabled:false,onBack:(){},
          actions:[TvActionButton(label:'Play',primary:true,icon:Icons.play_arrow_rounded,onPressed:(){}),
            TvActionButton(label:'Watchlist',icon:Icons.add_rounded,onPressed:(){})],
          sections:[TvActionButton(label:'More like this',compact:true,onPressed:(){}),TvActionButton(label:'Cast',compact:true,onPressed:(){})]))));
      await t.pumpWidget(page(url));await t.pumpAndSettle();
      final image=find.byKey(const ValueKey('The Last Light|https://fixture.invalid/title-logo.png'));
      expect(t.widget<Image>(image).fit,BoxFit.contain);
      final bounds=t.getRect(image);expect(bounds.width,lessThanOrEqualTo(340));expect(bounds.height,lessThanOrEqualTo(88));
      expect(t.widget<Image>(image).gaplessPlayback,isFalse);
      await expectLater(find.byKey(const ValueKey('title-capture')),matchesGoldenFile('visual_evidence/title-logo-${size.width.toInt()}x${size.height.toInt()}.png'));
      await t.pumpWidget(page(null));await t.pumpAndSettle();
      expect(image,findsNothing);
      expect(find.text('The Last Light'),findsNothing);
      expect(find.byKey(const ValueKey('tv-detail-title')),findsNothing);
      expect(find.text('Play'),findsOneWidget);
      expect(find.text('One choice changes everything. A story worth discovering.'),findsOneWidget);
      await expectLater(find.byKey(const ValueKey('title-capture')),matchesGoldenFile('visual_evidence/title-fallback-${size.width.toInt()}x${size.height.toInt()}.png'));
      expect(t.takeException(),isNull);await t.pumpWidget(const SizedBox());await t.pump();
      PaintingBinding.instance.imageCache.clear();PaintingBinding.instance.imageCache.clearLiveImages();
    });
  }
}
