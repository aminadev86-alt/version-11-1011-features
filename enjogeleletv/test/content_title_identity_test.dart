import 'package:flutter_test/flutter_test.dart';
import 'package:enjogerere/model/content_title_identity.dart';
import 'package:enjogerere/model/tv_tile_metadata.dart';
import 'package:enjogerere/widget/tv_card_tag.dart';
import 'package:flutter/material.dart';

void main() {
  test('part metadata survives catalogue caching and VJ stays separate', () {
    final data=TvTileMetadata.fromContentJson({'id':7,'video_type':1,'name':'Example 2 – VJ Neil','part_number':2});
    expect(data.part,'2');expect(data.vjName,'Neil');
    expect(TvTileMetadata.fromJson(data.toJson()).part,'2');
  });
  testWidgets('part marker is visible independently of focus', (t) async {
    await t.pumpWidget(const MaterialApp(home:Scaffold(body:Center(child:SizedBox(width:200,height:112,child:Stack(children:[TvPartMarker(metadata:TvTileMetadata(part:'2'))]))))));
    expect(find.text('2'),findsOneWidget);
    expect(t.takeException(),isNull);
  });
  test('split parts and VJ suffixes share the original display title', () {
    final one=ContentTitleIdentity.parse('Guest from the Future 1 – VJ Neil');
    final two=ContentTitleIdentity.parse('Guest from the Future 2 — VJ Junior');
    expect(one.title,'Guest from the Future');
    expect(two.title,one.title);
    expect(one.part,'1');
    expect(two.part,'2');
    expect(one.vj,'Neil');
    expect(two.vj,'Junior');
    final a=ContentTitleIdentity.parse('Example Part A - VJ Neil');
    expect(a.title,'Example');
    expect(a.part,'A');
    final b=ContentTitleIdentity.parse('Example B',explicitPart:'B');
    expect(b.title,'Example');
    expect(b.part,'B');
  });
  test('ambiguous numbers, sequels and invalid part metadata remain intact', () {
    expect(ContentTitleIdentity.parse('Alpha 1').title,'Alpha 1');
    expect(ContentTitleIdentity.parse('Rocky 2').part,isNull);
    expect(ContentTitleIdentity.parse('Ocean\'s 11').title,"Ocean's 11");
    expect(ContentTitleIdentity.parse('Example',explicitPart:'0').part,isNull);
    expect(ContentTitleIdentity.parse('Movie 2',explicitPart:2).title,'Movie');
  });
}
