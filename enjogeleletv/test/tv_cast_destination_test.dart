import 'dart:async';
import 'package:enjogerere/model/contentdetailmodel.dart' show Cast;
import 'package:enjogerere/model/videobyidmodel.dart' as credits;
import 'package:enjogerere/widget/tv_cast_destination.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sidebarx/sidebarx.dart';
import 'support/tv_visual_fixture.dart';
void main(){
  TestWidgetsFlutterBinding.ensureInitialized();setupTVFixtureMocks();
  setUpAll(initTVFixtures);tearDownAll(disposeTVFixtures);
  testWidgets('cast selection discards stale filmography and shows integrated credits',(t)async{
    t.view.physicalSize=const Size(960,540);t.view.devicePixelRatio=1;
    addTearDown((){t.view.resetPhysicalSize();t.view.resetDevicePixelRatio();});
    final sidebar=SidebarXController(selectedIndex:0);
    final first=Completer<credits.VideoByIdModel>();
    await t.pumpWidget(MaterialApp(home:Scaffold(body:RepaintBoundary(key:const ValueKey('cast-capture'),child:TvCastDestination(
      controller:sidebar,people:[Cast(id:1,name:'Person One'),Cast(id:2,name:'Person Two')],
      loader:(id,page)async=>id==1?first.future:credits.VideoByIdModel(status:200,morePage:false,result:[credits.Result(id:22,videoType:1,name:'Selected film',description:'Selected film synopsis')]),
    )))));
    await t.pump();expect(find.text('Person Two'),findsOneWidget);expect(find.byIcon(Icons.person),findsNWidgets(2));await t.tap(find.bySemanticsLabel('Person Two'));await t.pump(const Duration(milliseconds:200));await t.pump();
    expect(find.text('Selected film'),findsNothing);expect(find.bySemanticsLabel('Selected film'),findsOneWidget);expect(find.text('Selected film synopsis'),findsOneWidget);expect(find.byKey(const ValueKey('tv-catalogue-card-1:22:0')),findsOneWidget);
    first.complete(credits.VideoByIdModel(status:200,result:[credits.Result(id:11,name:'Stale film')]));await t.pumpAndSettle();
    expect(find.text('Stale film'),findsNothing);
    expect(find.byKey(const ValueKey('tv-catalogue-card-1:11:0')),findsNothing);
    expect(find.byKey(const ValueKey('tv-catalogue-card-1:22:0')),findsOneWidget);
    expect(find.text('Selected film synopsis'),findsOneWidget);
    await expectLater(find.byKey(const ValueKey('cast-capture')),matchesGoldenFile('visual_evidence/cast-integrated-filmography-960x540.png'));
    expect(t.takeException(),isNull);await t.pumpWidget(const SizedBox());sidebar.dispose();
  });
}
