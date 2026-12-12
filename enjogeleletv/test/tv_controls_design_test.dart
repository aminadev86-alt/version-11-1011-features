import 'package:enjogerere/model/contentdetailmodel.dart';
import 'package:enjogerere/model/tv_tile_metadata.dart';
import 'package:enjogerere/widget/tv_action_button.dart';
import 'package:enjogerere/widget/tv_content_badges.dart';
import 'package:enjogerere/widget/tv_detail_scene.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support/tv_visual_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();setupTVFixtureMocks();
  setUpAll(initTVFixtures);tearDownAll(disposeTVFixtures);
  test('availability badges require explicit verified data and survive details caching', () {
    expect(TvTileMetadata.fromJson({'new_movie':true}).newMovie,isFalse);
    expect(TvTileMetadata.fromJson({'full_episodes':true}).fullEpisodes,isFalse);
    final detail=Result.fromJson({'id':1,'tv_ui':{'new_movie':true,'new_movie_verified':true,
      'full_episodes':true,'full_episodes_verified':true}});
    final roundTrip=Result.fromJson(detail.toJson()).tvMetadata;
    expect(roundTrip.newMovie,isTrue);expect(roundTrip.fullEpisodes,isTrue);
  });
  for(final size in [const Size(960,540),const Size(1280,720)]) {
    testWidgets('premium actions stay horizontal and details sections flow vertically at $size', (t) async {
      t.view.physicalSize=size;t.view.devicePixelRatio=1;
      addTearDown(() {t.view.resetPhysicalSize();t.view.resetDevicePixelRatio();});
      final play=FocusNode(),restart=FocusNode();var activated=0;
      await t.pumpWidget(RepaintBoundary(key:const ValueKey('premium-controls'),child:MaterialApp(
        debugShowCheckedModeBanner:false,home:Scaffold(backgroundColor:const Color(0xff080f18),body:TvDetailScene(
          title:'THE LAST LIGHT',description:'One choice changes everything. Follow the complete story, one episode at a time.',
          artwork:'',metadata:'2026  ·  Drama  ·  Audio: Luganda',previewEnabled:false,onBack:(){},
          badges:const TvContentBadges(metadata:TvTileMetadata(fullEpisodes:true),showLanguage:false),
          actions:[TvActionButton(iconOnly:true,label:'Play episode',icon:Icons.play_arrow_rounded,primary:true,autofocus:true,
            focusNode:play,onPressed:()=>activated++),
            TvActionButton(iconOnly:true,label:'Start over',icon:Icons.replay_rounded,focusNode:restart,onPressed:(){}),
            TvActionButton(iconOnly:true,label:'Watchlist',icon:Icons.add_rounded,onPressed:(){}),
            TvActionButton(iconOnly:true,label:'More like this',icon:Icons.video_library_outlined,onPressed:(){})],
          sections:[TvActionButton(iconOnly:true,label:'More Like This',icon:Icons.grid_view_rounded,compact:true,onPressed:(){}),TvActionButton(iconOnly:true,label:'Cast',icon:Icons.people_outline,compact:true,onPressed:(){})],
        )))));
      await t.pumpAndSettle();
      final primary=find.byWidgetPredicate((w)=>w is TvActionButton&&w.label=='Play episode');
      final secondary=find.byWidgetPredicate((w)=>w is TvActionButton&&w.label=='Start over');
      expect(t.getRect(primary).top,closeTo(t.getRect(secondary).top,.1));
      expect(t.getSize(primary).height,greaterThanOrEqualTo(40));
      expect(t.getSize(secondary).height,greaterThanOrEqualTo(40));
      for(final text in t.widgetList<Text>(find.descendant(of:find.byType(TvActionButton),matching:find.byType(Text)))) {
        expect(text.maxLines,2);expect(text.softWrap,isTrue);
      }
      for(final panel in t.widgetList<AnimatedContainer>(find.descendant(of:find.byType(TvActionButton),matching:find.byType(AnimatedContainer)))) {
        expect((panel.decoration! as BoxDecoration).boxShadow,isNull);
      }
      final cast=find.byWidgetPredicate((w)=>w is TvActionButton&&w.label=='Cast');
      final related=find.byWidgetPredicate((w)=>w is TvActionButton&&w.label=='More Like This');
      expect(t.getRect(cast).left,closeTo(t.getRect(related).left,1));
      expect(t.getRect(cast).top,greaterThanOrEqualTo(t.getRect(related).bottom));
      expect(t.getRect(cast).left,greaterThanOrEqualTo(72));
      expect(find.text('Back'),findsNothing);
      expect(find.byIcon(Icons.arrow_back_rounded),findsNothing);
      expect(play.hasFocus,isTrue);
      await t.sendKeyEvent(LogicalKeyboardKey.select);await t.pump();expect(activated,1);
      await expectLater(find.byKey(const ValueKey('premium-controls')),
        matchesGoldenFile('visual_evidence/premium-details-${size.width.toInt()}x${size.height.toInt()}.png'));
      await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);await t.pumpAndSettle();
      expect(restart.hasFocus,isTrue);
      await t.pumpWidget(const SizedBox());await t.pump();play.dispose();restart.dispose();
      expect(t.takeException(),isNull);
    });
  }
  testWidgets('quiet status chips have readable labels and never take remote focus', (t) async {
    await t.pumpWidget(const MaterialApp(home:Scaffold(backgroundColor:Color(0xff080f18),
      body:Center(child:RepaintBoundary(key:ValueKey('chip-capture'),child:Padding(padding:EdgeInsets.all(28),
        child:Wrap(spacing:16,runSpacing:16,children:[
          TvStatusBadge(label:'New movie',accent:true),TvStatusBadge(label:'Full episodes',accent:true),
          TvStatusBadge(label:'Luganda'),TvStatusBadge(label:'Subscription'),
        ])))))));
    await t.pumpAndSettle();
    expect(find.byType(FocusableActionDetector),findsNothing);
    await expectLater(find.byKey(const ValueKey('chip-capture')),matchesGoldenFile('visual_evidence/premium-status-chips.png'));
    await t.pumpWidget(const SizedBox());await t.pump();
  });
}
