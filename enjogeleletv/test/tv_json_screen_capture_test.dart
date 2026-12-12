import 'dart:convert';
import 'package:enjogerere/services/tv_presentation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support/tv_visual_fixture.dart';
void main(){
  TestWidgetsFlutterBinding.ensureInitialized();setupTVFixtureMocks();
  late Map<String,dynamic> baseline;
  setUpAll(()async{await initTVFixtures();baseline=jsonDecode(await rootBundle.loadString('assets/ui/presentation-v1.json'));});tearDownAll(disposeTVFixtures);
  for(final size in [const Size(960,540),const Size(1920,1080)]){
    testWidgets('actual JSON Home renders and restores toolbox at $size',(t)async{
      final raw=jsonDecode(jsonEncode(baseline)) as Map<String,dynamic>;
      final controller=TvPresentationController();await controller.apply(TvPresentation.parse(jsonEncode(raw),audience:'adult'));
      final fixture=TVFixture();addTearDown(()async{await fixture.dispose(t);controller.dispose();});
      await fixture.mount(t,size:size,presentation:controller,textScale:1.5,reducedMotion:true);
      await t.pumpAndSettle();
      final before=t.getRect(find.byKey(const ValueKey('tv-scene-description')));
      await expectLater(find.byKey(const ValueKey('tv-capture')),matchesGoldenFile('visual_evidence/json-home-${size.width.toInt()}x${size.height.toInt()}-large-text.png'));
      await t.sendKeyEvent(LogicalKeyboardKey.arrowLeft);await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('tv-scene-description')),findsNothing);
      await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);await t.pumpAndSettle();
      expect(t.getRect(find.byKey(const ValueKey('tv-scene-description'))).left,closeTo(before.left,1));expect(t.takeException(),isNull);
      final anchor=t.getRect(find.byKey(const ValueKey('tv-card-1-0'))).left;
      for(var i=0;i<3;i++){await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);await t.pumpAndSettle();}
      final selected=fixture.home.sectionItemFocusedIndex;
      expect(selected,greaterThan(0));
      expect(t.getRect(find.byKey(ValueKey('tv-card-1-$selected'))).left,closeTo(anchor,1));
      final focus=FocusManager.instance.primaryFocus;
      raw['revision']=1;raw['tokens']['card_width']=180;raw['tokens']['rail_gap']=30;
      await controller.apply(TvPresentation.parse(jsonEncode(raw),audience:'adult'));await t.pumpAndSettle();
      final card=t.getRect(find.byKey(ValueKey('tv-card-1-$selected')));
      final rail=t.widget<ListView>(find.byKey(const PageStorageKey('tv-shelf-1-1')));
      debugPrint('LIVE_GEOMETRY selected=$selected width=${card.width} left=${card.left} anchor=$anchor offset=${rail.controller?.offset}');
      expect(fixture.home.sectionItemFocusedIndex,selected);
      expect(card.left,closeTo(anchor,1));expect(card.width,closeTo(((180*size.width/960).clamp(100.0,(size.width-100)/5-10)*1.2).clamp(80.0,(size.height*.32).clamp(80.0,360.0)),1));
      expect(FocusManager.instance.primaryFocus,same(focus));expect(t.takeException(),isNull);

    });
  }
}
