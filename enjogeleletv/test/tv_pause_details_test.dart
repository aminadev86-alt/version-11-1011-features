import 'package:enjogerere/widget/tv_pause_details.dart';
import 'package:enjogerere/widget/tv_glass_surface.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support/tv_visual_fixture.dart';
void main(){
  TestWidgetsFlutterBinding.ensureInitialized();setupTVFixtureMocks();setUpAll(initTVFixtures);tearDownAll(disposeTVFixtures);
  for(final scale in [1.0,1.5]){
    testWidgets('artwork-only title pause stays compact and preserves control focus at $scale',(t)async{
      t.view.physicalSize=const Size(960,540);t.view.devicePixelRatio=1;addTearDown((){t.view.resetPhysicalSize();t.view.resetDevicePixelRatio();});
      final focus=FocusNode();
      await t.pumpWidget(MaterialApp(home:MediaQuery(data:MediaQueryData(size:const Size(960,540),textScaler:TextScaler.linear(scale)),child:Scaffold(body:RepaintBoundary(key:const ValueKey('pause-capture'),child:Stack(children:[const Positioned.fill(child:ColoredBox(color:Color(0xff101824))),Align(alignment:Alignment.centerLeft,child:SizedBox(width:510,child:TvPauseDetails(title:'The Last Light – VJ Neil',poster:'https://fixture.invalid/poster.png',metadata:'Season 1 · Episode 2',description:'This extra synopsis must not compete with the episode detail.'))),Align(alignment:Alignment.bottomCenter,child:Focus(focusNode:focus,child:const Text('Player controls')))]))))));
      focus.requestFocus();await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('tv-pause-poster')),findsNothing);expect(find.text('Season 1 · Episode 2'),findsOneWidget);expect(find.textContaining('extra synopsis'),findsOneWidget);expect(find.text('The Last Light'),findsNothing);expect(find.byType(TvGlassSurface),findsNothing);expect(focus.hasPrimaryFocus,isTrue);expect(t.takeException(),isNull);
      await expectLater(find.byKey(const ValueKey('pause-capture')),matchesGoldenFile('visual_evidence/poster-pause-960x540-$scale.png'));
      await t.pumpWidget(const SizedBox());focus.dispose();
    });
  }
}
