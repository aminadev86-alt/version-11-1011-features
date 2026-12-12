import 'package:enjogerere/widget/tv_dwell_focus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
void main(){
  testWidgets('outline is immediate; glow waits one second and resets on virtual selection', (t)async{
    Widget shell({bool focused=true,String id='one',bool reduced=false})=>MaterialApp(home:MediaQuery(
      data:MediaQueryData(disableAnimations:reduced),child:TvDwellFocus(focused:focused,identity:id,child:const SizedBox(width:100,height:40))));
    BoxDecoration decoration()=>t.widget<AnimatedContainer>(find.byType(AnimatedContainer)).decoration! as BoxDecoration;
    await t.pumpWidget(shell());
    expect((decoration().border! as Border).top.color, isNot(Colors.transparent));
    expect(decoration().boxShadow,isEmpty);
    await t.pump(const Duration(milliseconds:999));expect(decoration().boxShadow,isEmpty);
    await t.pump(const Duration(milliseconds:1));expect(decoration().boxShadow,isNotEmpty);
    await t.pumpWidget(shell(id:'two'));expect(decoration().boxShadow,isEmpty);
    await t.pump(const Duration(milliseconds:500));
    await t.pumpWidget(shell(focused:false,id:'two'));
    await t.pump(const Duration(seconds:2));expect(decoration().boxShadow,isEmpty);
    await t.pumpWidget(shell(reduced:true));await t.pump(const Duration(seconds:1));
    expect(t.widget<AnimatedContainer>(find.byType(AnimatedContainer)).duration,Duration.zero);
    expect(decoration().boxShadow,isNotEmpty);
    await t.pumpWidget(const SizedBox());await t.pump(const Duration(seconds:2));expect(t.takeException(),isNull);
  });
}
