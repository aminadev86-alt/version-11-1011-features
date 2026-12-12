import 'package:enjogerere/model/searchmodel.dart';
import 'package:enjogerere/pages/searchcontent.dart';
import 'package:enjogerere/provider/searchprovider.dart';
import 'package:enjogerere/services/tv_search_history.dart';
import 'package:enjogerere/utils/constant.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sidebarx/sidebarx.dart';
import 'support/tv_visual_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();setupTVFixtureMocks();
  setUpAll(initTVFixtures);tearDownAll(disposeTVFixtures);
  testWidgets('idle search separates personal history and admin editorial prompts', (t) async {
    t.view.physicalSize=const Size(1280,720);t.view.devicePixelRatio=1;
    addTearDown((){t.view.resetPhysicalSize();t.view.resetDevicePixelRatio();});
    Constant.userID='42';Constant.userIsKid=false;
    await TvSearchHistory().remember('42:adult','My previous search');
    final provider=SearchProvider.withLoader((_,__)async=>SearchModel(status:200,result:[]),
      discoveryLoader:()async=>['New movies','Full episodes']);
    final sidebar=SidebarXController(selectedIndex:0);
    await t.pumpWidget(ChangeNotifierProvider<SearchProvider>.value(value:provider,
      child:MaterialApp(debugShowCheckedModeBanner:false,home:RepaintBoundary(key:const ValueKey('search-idle-capture'),child:SearchContent(controller:sidebar)))));
    await t.pumpAndSettle();
    expect(find.text('Recent searches'),findsOneWidget);
    expect(find.text('My previous search'),findsOneWidget);
    expect(find.text('Explore'),findsOneWidget);
    expect(find.text('New movies'),findsOneWidget);
    expect(find.textContaining('Trending'),findsNothing);
    await expectLater(find.byKey(const ValueKey('search-idle-capture')),matchesGoldenFile('visual_evidence/search-curated-history-1280x720.png'));
    expect(t.takeException(),isNull);
    await t.pumpWidget(const SizedBox());await t.pump();provider.dispose();sidebar.dispose();
    Constant.userID=null;Constant.userIsKid=false;
  });
}
