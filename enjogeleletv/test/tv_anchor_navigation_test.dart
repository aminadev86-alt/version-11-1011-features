import 'package:enjogerere/model/episodebyshortsmodel.dart' as shorts;
import 'package:enjogerere/model/episodebyseasonmodel.dart' as episode;
import 'package:enjogerere/model/player_model.dart';
import 'package:enjogerere/widget/tv_catalogue_grid.dart';
import 'package:enjogerere/widget/tv_action_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support/tv_visual_fixture.dart';
void main(){
  TestWidgetsFlutterBinding.ensureInitialized();setupTVFixtureMocks();
  setUpAll(initTVFixtures);tearDownAll(disposeTVFixtures);
  test('episode local digits survive API and player handoff',(){
    final item=episode.Result.fromJson({'id':7,'vj_part_number':24,'sort_order':3});
    expect(shorts.Result.fromJson({'vj_part_number':24,'sort_order':3}).localEpisodeNumber,24);
    expect(item.localEpisodeNumber,24);expect(episode.Result.fromJson(item.toJson()).localEpisodeNumber,24);
    expect(EpisodeItem.fromMap({'vj_part_number':24,'sort_order':3}).episodeNumber,24);
    expect(EpisodeItem.fromMap({'sort_order':11}).episodeNumber,isNull,reason:'Sort rank is not an episode number');
    expect(episode.Result.fromJson({'episode_number':2,'sort_order':11}).displayEpisodeNumber,2);
  });
  testWidgets('catalogue translates content beneath the same focus anchor',(t)async{
    t.view.physicalSize=const Size(1280,720);t.view.devicePixelRatio=1;
    addTearDown((){t.view.resetPhysicalSize();t.view.resetDevicePixelRatio();});
    final focus=FocusNode();var activated=-1;
    await t.pumpWidget(MaterialApp(home:Scaffold(body:Padding(padding:const EdgeInsets.all(36),
      child:TvCatalogueGrid(focusNode:focus,items:[for(var i=0;i<20;i++)TvGridItem(id:'$i',title:'Title $i',image:'',onPressed:()=>activated=i)])))));
    focus.requestFocus();await t.pumpAndSettle();
    final node=FocusManager.instance.primaryFocus;
    final first=t.getRect(find.byKey(const ValueKey('tv-catalogue-card-0:0')));
    for(var i=0;i<7;i++){await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);await t.pumpAndSettle();}
    expect(FocusManager.instance.primaryFocus,node);
    expect(t.getRect(find.byKey(const ValueKey('tv-catalogue-card-7:7'))).left,closeTo(first.left,1));
    await t.sendKeyEvent(LogicalKeyboardKey.select);await t.pump();expect(activated,7);
    expect(t.takeException(),isNull);await t.pumpWidget(const SizedBox());focus.dispose();
  });
  testWidgets('matrix keeps one frame and focus through both scroll axes and exits',(t)async{
    t.view.physicalSize=const Size(960,540);t.view.devicePixelRatio=1;
    addTearDown((){t.view.resetPhysicalSize();t.view.resetDevicePixelRatio();});
    final focus=FocusNode();var selected=-1,activated=-1;var exited=false;
    await t.pumpWidget(MaterialApp(home:Scaffold(body:TvCatalogueGrid(columns:3,focusNode:focus,onExitBack:()=>exited=true,onIndexChanged:(i)=>selected=i,
      items:[for(var i=0;i<30;i++)TvGridItem(id:'$i',title:'Long title $i',image:'',onPressed:()=>activated=i)]))));
    focus.requestFocus();await t.pumpAndSettle();
    final frame=t.getRect(find.byKey(const ValueKey('tv-catalogue-fixed-anchor'))),node=FocusManager.instance.primaryFocus;
    await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);await t.pump(const Duration(milliseconds:50));
    expect(t.getRect(find.byKey(const ValueKey('tv-catalogue-fixed-anchor'))),frame);
    await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);await t.pumpAndSettle();
    expect(selected,4);expect(FocusManager.instance.primaryFocus,same(node));
    final card=t.getRect(find.byKey(const ValueKey('tv-catalogue-card-4:4')));
    expect(card.left,closeTo(frame.left,1));expect(card.top,closeTo(frame.top,1));
    await t.sendKeyEvent(LogicalKeyboardKey.select);await t.pump();expect(activated,4);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);await t.pump();expect(exited,isTrue);
    expect(t.takeException(),isNull);await t.pumpWidget(const SizedBox());focus.dispose();
  });
  testWidgets('generated metadata labels stay hidden while navigating content',(t)async{
    final focus=FocusNode();
    await t.pumpWidget(MaterialApp(home:Scaffold(body:TvCatalogueGrid(focusNode:focus,items:[TvGridItem(id:'1',title:'First',image:'',vjName:'VJ One',onPressed:(){}),TvGridItem(id:'2',title:'Second',image:'',vjName:'VJ Two',onPressed:(){})]))));
    focus.requestFocus();await t.pumpAndSettle();expect(find.text('VJ One'),findsNothing);expect(find.text('VJ Two'),findsNothing);
    await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);await t.pumpAndSettle();expect(find.text('VJ One'),findsNothing);expect(find.text('VJ Two'),findsNothing);
    focus.unfocus();await t.pumpAndSettle();expect(find.byKey(const ValueKey('tv-focused-vj')),findsNothing);
    expect(t.takeException(),isNull);await t.pumpWidget(const SizedBox());focus.dispose();
  });
  testWidgets('episode digits stay inside artwork with no name or caption space',(t)async{
    final focus=FocusNode();var activated=false;
    await t.pumpWidget(MaterialApp(home:Scaffold(body:TvCatalogueGrid(showHero:false,focusNode:focus,
      items:[TvGridItem(id:'ep7',title:'Episode name must stay hidden',episodeNumber:7,image:'',onPressed:()=>activated=true)]))));
    focus.requestFocus();await t.pumpAndSettle();
    expect(find.text('Episode name must stay hidden'),findsNothing);
    final art=t.getRect(find.byKey(const ValueKey('tv-catalogue-card-ep7:0')));
    final digits=t.getRect(find.byKey(const ValueKey('tv-episode-number-ep7')));
    expect(art.contains(digits.topLeft),isTrue);expect(art.contains(digits.bottomRight),isTrue);
    expect(art.height,closeTo(art.width*9/16,1));
    await t.sendKeyEvent(LogicalKeyboardKey.select);await t.pump();expect(activated,isTrue);
    expect(t.takeException(),isNull);await t.pumpWidget(const SizedBox());focus.dispose();
  });
  testWidgets('icon actions show names only on remote focus without box chrome',(t)async{
    final first=FocusNode(),second=FocusNode();
    await t.pumpWidget(MaterialApp(home:Scaffold(body:Row(children:[
      TvActionButton(label:'Play',icon:Icons.play_arrow,iconOnly:true,focusNode:first,onPressed:(){}),
      TvActionButton(label:'Watchlist',icon:Icons.bookmark_outline,iconOnly:true,focusNode:second,onPressed:(){})]))));
    first.requestFocus();await t.pumpAndSettle();expect(find.text('Play'),findsOneWidget);expect(find.text('Watchlist'),findsNothing);
    second.requestFocus();await t.pumpAndSettle();expect(find.text('Play'),findsNothing);expect(find.text('Watchlist'),findsOneWidget);
    expect(find.byType(AnimatedContainer),findsNothing);
    await t.pumpWidget(const SizedBox());first.dispose();second.dispose();
  });
}
