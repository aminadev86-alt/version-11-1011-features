import 'package:enjogerere/model/tv_tile_metadata.dart';
import 'package:enjogerere/utils/tv_shelf_layout.dart';
import 'package:enjogerere/widget/tv_catalogue_grid.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support/tv_visual_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setupTVFixtureMocks();
  setUpAll(initTVFixtures);
  tearDownAll(disposeTVFixtures);
  test('home reserves no caption height',(){
    final layout=TvShelfLayout.home(960,540);
    expect(layout.captionHeight,0);
    expect(layout.shelfHeight,layout.height+TvShelfLayout.verticalPadding*2);
  });
  testWidgets('catalogue cards retain part markers but never render movie names',(t)async{
    await t.pumpWidget(MaterialApp(home:Scaffold(body:TvCatalogueGrid(
      showHero:false,items:[TvGridItem(id:'1:7',title:'Example 2',image:'',
        metadata:const TvTileMetadata(part:'2'),onPressed:(){})]))));
    await t.pumpAndSettle();
    expect(find.text('Example 2'),findsNothing);
    expect(find.text('2'),findsOneWidget);
    expect(find.byKey(const ValueKey('tv-catalogue-card-1:7:0')),findsOneWidget);
    expect(t.takeException(),isNull);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('episode number and meaningful hero title remain separate',(t)async{
    await t.pumpWidget(MaterialApp(home:Scaffold(body:TvCatalogueGrid(
      presentationPage:'episodes',items:[TvGridItem(id:'7',title:'A New Beginning',
        image:'',episodeNumber:1,description:'An episode synopsis.',onPressed:(){})]))));
    await t.pumpAndSettle();
    expect(find.text('1'),findsOneWidget);
    expect(find.text('A New Beginning'),findsOneWidget);
    expect(find.text('An episode synopsis.'),findsOneWidget);
    final synopsisBottom=t.getBottomLeft(find.text('An episode synopsis.')).dy;
    final posterTop=t.getTopLeft(find.byKey(const ValueKey('tv-episode-poster-rail'))).dy;
    expect(posterTop-synopsisBottom,closeTo(10,1),
      reason:'Episode artwork must follow its description, without a reserved hero gap.');
    expect(t.takeException(),isNull);
    await t.pumpWidget(const SizedBox());
  });
}
