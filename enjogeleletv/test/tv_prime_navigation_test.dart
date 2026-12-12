import 'package:enjogerere/model/contentdetailmodel.dart';
import 'package:enjogerere/model/episodebyseasonmodel.dart';
import 'package:enjogerere/provider/episodeprovider.dart';
import 'package:enjogerere/provider/showdetailsprovider.dart';
import 'package:enjogerere/utils/constant.dart';
import 'package:enjogerere/widget/episodebyseason.dart';
import 'package:enjogerere/widget/tv_catalogue_grid.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sidebarx/sidebarx.dart';
import 'support/tv_visual_fixture.dart';
class FixtureEpisodes extends EpisodeProvider {
  FixtureEpisodes() {
    loading=false;
    episodeBySeasonModel=EpisodeBySeasonModel.fromJson({'status':200,'result':[
      for(var i=0;i<20;i++) {'id':i+1,'show_id':71,'name':'A new beginning ${i+1}',
        'description':'An unexpected arrival changes the course of the story. The journey continues.',
        'landscape':'','stop_time':0,'video_duration':1800000}
    ]});
  }
  @override Future<void> getEpisodeBySeason(dynamic seasonId,showId) async {}
}
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();setupTVFixtureMocks();
  setUpAll(initTVFixtures);tearDownAll(disposeTVFixtures);
  testWidgets('actual TV episode rows reveal the whole remote selection', (t) async {
    Constant.isTV=true;Constant.userID='fixture';
    t.view.physicalSize=const Size(1280,720);t.view.devicePixelRatio=1;
    addTearDown((){t.view.resetPhysicalSize();t.view.resetDevicePixelRatio();});
    final episodes=FixtureEpisodes(),show=ShowDetailsProvider();
    final controller=SidebarXController(selectedIndex:0);
    final detail=ContentDetailModel.fromJson({'status':200,'result':[{'id':71,'name':'The Last Light','season':[{'id':1,'name':'Season 1'}]}]}).result!.single;
    await t.pumpWidget(RepaintBoundary(key:const ValueKey('episodes-capture'),child:MultiProvider(providers:[
      ChangeNotifierProvider<EpisodeProvider>.value(value:episodes),ChangeNotifierProvider<ShowDetailsProvider>.value(value:show),
    ],child:MaterialApp(debugShowCheckedModeBanner:false,locale:const Locale('en'),localizationsDelegates:fixtureDelegates,
      home:Scaffold(backgroundColor:const Color(0xff00050d),body:Padding(padding:const EdgeInsets.all(36),
        child:EpisodeBySeason(71,1,0,0,detail.season,detail,controller:controller)))))));
    await t.pumpAndSettle();
    await expectLater(find.byKey(const ValueKey('episodes-capture')),matchesGoldenFile('visual_evidence/prime-episodes-1280x720.png'));
    await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);await t.pumpAndSettle();
    for(var i=0;i<5;i++) {
      await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);await t.pump();await t.pump(const Duration(milliseconds:220));await t.pumpAndSettle();
    }
    final selected=find.byKey(const ValueKey('tv-catalogue-card-6:5'));
    expect(selected,findsOneWidget);
    final anchor=t.getRect(find.byKey(const ValueKey('tv-catalogue-fixed-anchor')));
    expect(t.getRect(selected).left,closeTo(anchor.left,1));
    expect(t.widget<TvCatalogueGrid>(find.byType(TvCatalogueGrid)).focusNode!.hasPrimaryFocus,isTrue);
    final bounds=t.getRect(selected);
    expect(bounds.top,greaterThanOrEqualTo(36));expect(bounds.bottom,lessThanOrEqualTo(684));
    expect(t.takeException(),isNull);
    await expectLater(find.byKey(const ValueKey('episodes-capture')),matchesGoldenFile('visual_evidence/prime-episodes-scrolled-1280x720.png'));
    await t.pumpWidget(const SizedBox());await t.pump();episodes.dispose();show.dispose();controller.dispose();
  });
}
