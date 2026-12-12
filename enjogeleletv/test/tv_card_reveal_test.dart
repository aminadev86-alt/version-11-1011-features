import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:enjogerere/services/tv_presentation.dart';
import 'package:enjogerere/widget/tv_card_reveal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  late Map<String,dynamic> baseline;
  setUpAll(()async{SharedPreferences.setMockInitialValues({});baseline=jsonDecode(await rootBundle.loadString('assets/ui/presentation-v1.json'));});
  testWidgets('pending cards retain geometry and input; mode can change live',(t)async{
    final raw=jsonDecode(jsonEncode(baseline)) as Map<String,dynamic>;
    raw.remove('artwork_loading');
    expect(TvPresentation.parse(jsonEncode(raw),audience:'adult').artworkLoading,'reveal_together');
    final config=TvPresentationController(),focus=FocusNode();var activated=0;
    await config.apply(TvPresentation.parse(jsonEncode(raw),audience:'adult'));
    await t.pumpWidget(MaterialApp(home:TvPresentationScope(notifier:config,child:Scaffold(body:Center(child:SizedBox(width:180,height:130,child:Focus(focusNode:focus,onKeyEvent:(_,e){if(e is KeyDownEvent&&e.logicalKey==LogicalKeyboardKey.enter){activated++;return KeyEventResult.handled;}return KeyEventResult.ignored;},child:const TvCardReveal(artwork:'https://example.com/poster',child:ColoredBox(color:Colors.blue,child:Text('Title'))))))))));
    focus.requestFocus();await t.pumpAndSettle();
    final frame=t.getRect(find.byType(TvCardReveal)),owner=FocusManager.instance.primaryFocus;
    expect(find.byKey(const ValueKey('tv-card-loading')),findsOneWidget);
    await t.sendKeyEvent(LogicalKeyboardKey.enter);expect(activated,1);
    raw['artwork_loading']='card_first';await config.apply(TvPresentation.parse(jsonEncode(raw),audience:'adult'));await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('tv-card-loading')),findsNothing);expect(t.getRect(find.byType(TvCardReveal)),frame);expect(FocusManager.instance.primaryFocus,same(owner));
    raw['artwork_loading']='reveal_together';await config.apply(TvPresentation.parse(jsonEncode(raw),audience:'adult'));await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('tv-card-loading')),findsOneWidget);
    t.state<TvCardRevealState>(find.byType(TvCardReveal)).settle();await t.pump();await t.pumpAndSettle();expect(find.byKey(const ValueKey('tv-card-loading')),findsNothing);
    raw['artwork_loading']='unknown';expect(()=>TvPresentation.parse(jsonEncode(raw),audience:'adult'),throwsFormatException);
    expect(t.takeException(),isNull);await t.pumpWidget(const SizedBox());focus.dispose();config.dispose();
  });
}
