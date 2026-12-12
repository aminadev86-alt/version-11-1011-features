import 'dart:ui' as ui;
import 'package:flutter/foundation.dart' show SynchronousFuture;
import 'package:flutter/material.dart';
import 'package:enjogerere/utils/tv_images.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:enjogerere/model/tv_tile_metadata.dart';
import 'package:enjogerere/model/contentdetailmodel.dart' show Cast;
import 'package:enjogerere/widget/tv_details_cast.dart';
import 'package:enjogerere/widget/tv_catalogue_grid.dart';
import 'package:enjogerere/widget/tv_detail_scene.dart';
import 'package:enjogerere/widget/tv_action_button.dart';
import 'package:enjogerere/widget/tv_cast_portrait.dart';
import 'support/tv_visual_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setupTVFixtureMocks();
  setUpAll(initTVFixtures);tearDownAll(disposeTVFixtures);
  test('number-only episode labels are suppressed but real names survive',(){
    for(final title in ['Episode 1','EP. 12','2','E7','']) {
      expect(tvMeaningfulEpisodeTitle(title),isEmpty);
    }
    expect(tvMeaningfulEpisodeTitle('The Freelancer'),'The Freelancer');
    expect(tvMeaningfulEpisodeTitle('Episode 1: The Pilot'),'Episode 1: The Pilot');
  });
  test('series identity survives collection and search result wrapping',(){
    expect(TvTileMetadata.fromContentJson({'id':42,'video_type':3,'sub_video_type':2}).titleLogo,contains('/designed-title/series/42.png'));
    expect(TvTileMetadata.fromContentJson({'id':42,'video_type':2,'title_logo_url':'https://example.com/art.png'}).titleLogo,'https://example.com/art.png');
  });
  testWidgets('primary title stays fixed while details sections scroll',(t)async{
    t.view.physicalSize=const Size(960,540);t.view.devicePixelRatio=1;
    addTearDown((){t.view.resetPhysicalSize();t.view.resetDevicePixelRatio();});
    const logoUrl='https://fixture.invalid/stationary-series-logo.png';
    final recorder=ui.PictureRecorder();
    final canvas=Canvas(recorder);
    canvas.drawRect(const Rect.fromLTWH(0,0,320,80),Paint()..color=Colors.white);
    final picture=recorder.endRecording();
    final logo=await t.runAsync(()=>picture.toImage(320,80));
    picture.dispose();
    final provider=tvImageProvider(logoUrl,width:249.6,height:59.4,dpr:1);
    final cacheKey=await provider.obtainKey(ImageConfiguration.empty);
    PaintingBinding.instance.imageCache.putIfAbsent(cacheKey,()=>OneFrameImageStreamCompleter(SynchronousFuture(ImageInfo(image:logo!))));
    addTearDown((){PaintingBinding.instance.imageCache.evict(cacheKey);});
    await t.pumpWidget(MaterialApp(home:Scaffold(body:TvDetailScene(
      title:'Fixture series',titleLogo:logoUrl,description:'Synopsis',artwork:'',metadata:'',previewEnabled:false,
      onBack:(){},actions:[TvActionButton(label:'Play',onPressed:(){})],
      sections:[const SizedBox(height:950),TvActionButton(label:'Cast',onPressed:(){})]))));
    await t.pumpAndSettle();
    expect(find.text('Fixture series'),findsNothing);
    final title=find.byKey(const ValueKey('Fixture series|https://fixture.invalid/stationary-series-logo.png'));
    expect(title,findsOneWidget);
    final before=t.getRect(title);
    await t.drag(find.byKey(const PageStorageKey('tv-detail-scroll')),const Offset(0,-600));
    await t.pumpAndSettle();
    expect(t.getRect(title),before);
    expect(find.text('Fixture series'),findsNothing);
    expect(t.takeException(),isNull);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('details cast uses photos and exact actor index',(t)async{
    int selected=-1;
    await t.pumpWidget(MaterialApp(home:Scaffold(body:TvDetailsCast(
      people:[Cast(id:1,name:'First'),Cast(id:2,name:'Second')],
      onSelect:(i)=>selected=i))));
    expect(find.byType(TvCastPortrait),findsNWidgets(2));
    await t.tap(find.bySemanticsLabel('Second'));await t.pump();
    expect(selected,1);
    expect(t.takeException(),isNull);
  });
}
