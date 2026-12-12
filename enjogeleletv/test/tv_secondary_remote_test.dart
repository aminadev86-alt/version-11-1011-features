import 'package:enjogerere/pages/tvwatchlist.dart';
import 'package:enjogerere/provider/watchlistprovider.dart';
import 'package:enjogerere/provider/homeprovider.dart';
import 'package:enjogerere/model/watchlistmodel.dart';
import 'package:enjogerere/utils/constant.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sidebarx/sidebarx.dart';
import 'support/tv_visual_fixture.dart';
class LocalWatchlist extends WatchlistProvider {
  LocalWatchlist(int count){watchlistModel=WatchlistModel(status:200,result:[for(var i=0;i<count;i++)Result(id:i,videoType:1,name:'Title $i')]);}
  @override Future<void> getWatchlist({bool isLoadMore=false})async{}
}
void main(){
  TestWidgetsFlutterBinding.ensureInitialized();setupTVFixtureMocks();setUpAll(initTVFixtures);tearDownAll(disposeTVFixtures);
  for(final count in [0,12]){
    testWidgets('Watchlist remote movement and toolbox return with $count titles',(t)async{
      Constant.isTV=true;t.view.physicalSize=const Size(960,540);t.view.devicePixelRatio=1;
      addTearDown((){t.view.resetPhysicalSize();t.view.resetDevicePixelRatio();});
      final home=FixtureHome(),list=LocalWatchlist(count),controller=SidebarXController(selectedIndex:0);
      await t.pumpWidget(MultiProvider(providers:[ChangeNotifierProvider<HomeProvider>.value(value:home),ChangeNotifierProvider<WatchlistProvider>.value(value:list)],child:MaterialApp(home:TVWatchList(controller:controller))));
      await t.pumpAndSettle();final node=FocusManager.instance.primaryFocus;
      if(count>0){
        final anchor=t.getRect(find.byKey(const ValueKey('tv-catalogue-fixed-anchor')));
        for(var i=0;i<7;i++){await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);await t.pumpAndSettle();}
        expect(FocusManager.instance.primaryFocus,same(node));expect(t.getRect(find.byKey(const ValueKey('tv-catalogue-card-1:7:7'))).left,closeTo(anchor.left,1));
      }
      await t.sendKeyEvent(LogicalKeyboardKey.escape);await t.pumpAndSettle();expect(home.isSidebarExpanded,0);
      home.setSidebarExpanded(1);await t.pumpAndSettle();expect(FocusManager.instance.primaryFocus,same(node));
      await t.sendKeyEvent(LogicalKeyboardKey.goBack,physicalKey:PhysicalKeyboardKey.escape);await t.pumpAndSettle();expect(home.isSidebarExpanded,0);
      expect(t.takeException(),isNull);await t.pumpWidget(const SizedBox());await t.pump();list.dispose();home.dispose();controller.dispose();
    });
  }
}
