import 'package:enjogerere/utils/tv_remote_keys.dart';
import 'package:enjogerere/widget/tv_catalogue_grid.dart';
import 'package:enjogerere/widget/tv_focus_tile.dart';
import 'package:enjogerere/widget/tv_remote_slider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
void main(){
  test('grid navigation never wraps rows and reaches a partial final row',(){
    int? move(int i,LogicalKeyboardKey key)=>tvGridDestination(index:i,count:7,columns:3,direction:key);
    expect(move(3,LogicalKeyboardKey.arrowLeft),isNull);
    expect(move(2,LogicalKeyboardKey.arrowRight),isNull);
    expect(move(5,LogicalKeyboardKey.arrowDown),6);
    expect(move(6,LogicalKeyboardKey.arrowUp),3);
    expect(move(6,LogicalKeyboardKey.arrowDown),isNull);
    expect(tvGridDestination(index:0,count:0,columns:3,direction:LogicalKeyboardKey.arrowDown),isNull);
  });
  testWidgets('activation aliases fire once per press and external focus is not disposed',(t)async{
    final node=FocusNode();var calls=0;
    await t.pumpWidget(MaterialApp(home:TvFocusTile(label:'Action',focusNode:node,autofocus:true,
      onPressed:()=>calls++,builder:(_,focused)=>SizedBox(width:80,height:48,child:Text('$focused')))));
    await t.pump();
    for(final key in [LogicalKeyboardKey.enter,LogicalKeyboardKey.select,LogicalKeyboardKey.numpadEnter,LogicalKeyboardKey.space]){
      final before=calls;await t.sendKeyDownEvent(key);await t.sendKeyRepeatEvent(key);await t.sendKeyUpEvent(key);
      expect(calls,before+1);
    }
    await t.pumpWidget(const SizedBox());await t.pump();
    void listener(){}node.addListener(listener);node.removeListener(listener);node.dispose();
    expect(t.takeException(),isNull);
  });
  testWidgets('rapid slider repeats advance before a parent rebuild; invalid ranges remain inert',(t)async{
    final changes=<double>[];
    await t.pumpWidget(MaterialApp(home:Material(child:TvRemoteSlider(label:'Adjust',value:0,min:0,max:1,
      divisions:10,onChanged:changes.add,autofocus:true))));
    await t.pump();await t.sendKeyDownEvent(LogicalKeyboardKey.arrowRight);
    await t.sendKeyRepeatEvent(LogicalKeyboardKey.arrowRight);await t.sendKeyRepeatEvent(LogicalKeyboardKey.arrowRight);
    await t.sendKeyUpEvent(LogicalKeyboardKey.arrowRight);
    expect(changes.length,3);expect(changes.last,closeTo(.3,.0001));
    await t.pumpWidget(MaterialApp(home:Material(child:TvRemoteSlider(label:'Invalid',value:double.nan,min:1,max:1,
      divisions:0,onChanged:changes.add))));await t.pump();expect(t.takeException(),isNull);
  });
  testWidgets('empty grid delegates Back to its boundary owner; repeats cannot pop twice',(t)async{
    var backs=0;
    await t.pumpWidget(MaterialApp(home:Focus(canRequestFocus:false,onKeyEvent:(_,event){
      if(event is KeyDownEvent&&isTvBack(event.logicalKey)){backs++;return KeyEventResult.handled;}return KeyEventResult.ignored;
    },child:const SizedBox(width:640,height:320,child:TvCatalogueGrid(items:[],showHero:false)))));
    await t.pump();await t.sendKeyDownEvent(LogicalKeyboardKey.goBack,physicalKey:PhysicalKeyboardKey.escape);await t.sendKeyRepeatEvent(LogicalKeyboardKey.goBack,physicalKey:PhysicalKeyboardKey.escape);
    await t.sendKeyUpEvent(LogicalKeyboardKey.goBack,physicalKey:PhysicalKeyboardKey.escape);expect(backs,1);expect(t.takeException(),isNull);
  });
  testWidgets('list replacement preserves selected identity and reconciles removed items',(t)async{
    final changes=<int>[];
    TvGridItem item(String id)=>TvGridItem(id:id,title:id,image:'',onPressed:(){});
    Widget shell(List<TvGridItem> items)=>MaterialApp(home:SizedBox(width:640,height:320,
      child:TvCatalogueGrid(key:const ValueKey('stable-grid'),items:items,showHero:false,onIndexChanged:changes.add)));
    await t.pumpWidget(shell([item('a'),item('b'),item('c')]));await t.pump();
    await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);await t.pumpAndSettle();expect(changes.last,1);
    await t.pumpWidget(shell([item('b')]));await t.pumpAndSettle();expect(changes.last,0);
    await t.pumpWidget(shell([]));await t.pump();await t.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(t.takeException(),isNull);await t.pumpWidget(const SizedBox());await t.pump();
  });
}
