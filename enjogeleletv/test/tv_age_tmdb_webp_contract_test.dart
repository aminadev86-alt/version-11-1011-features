import 'package:enjogerere/model/tv_tile_metadata.dart';
import 'package:enjogerere/model/sectionlistmodel.dart' as shelves;
import 'package:enjogerere/model/sectionbannermodel.dart' as banners;
import 'package:enjogerere/model/searchmodel.dart' as search;
import 'package:enjogerere/model/contentdetailmodel.dart' as details;
import 'package:enjogerere/widget/tv_content_badges.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('TMDB rating replaces local rating and age classification is mandatory', () {
    final meta=TvTileMetadata.fromContentJson({
      'id':52,'video_type':1,'name':'Test movie',
      'avg_rating':9.9,'tmdb_rating':7.4,
      'age_rating':'PG-13',
    });
    expect(meta.rating,7.4);
    expect(meta.ageRating,'PG-13');
    for(final label in ['18A','U/A13+','MA15+']){
      expect(TvTileMetadata.fromContentJson({'age_rating':label}).ageRating,label);
    }
    expect(TvTileMetadata.fromJson(meta.toJson()).rating,7.4);
    expect(TvTileMetadata.fromJson(meta.toJson()).ageRating,'PG-13');

    final unknown=TvTileMetadata.fromContentJson({
      'id':53,'video_type':2,'avg_rating':8.8,
    });
    expect(unknown.rating,isNull,reason:'No fallback to local user score');
    expect(unknown.ageRating,isNull,reason:'Never infer age from genre or adult flag');
    expect(TvTileMetadata.fromJson({'rating':9.9}).rating,isNull,
      reason:'Cached local score must not masquerade as TMDB');
    expect(TvTileMetadata.fromContentJson({'id':54,'video_type':1,'tmdb_rating':11}).rating,isNull);
  });

  test('verified WebP sources win without rewriting PNG/JPG URLs', () {
    final meta=TvTileMetadata.fromContentJson({
      'id':55,'video_type':1,
      'title_logo_url':'https://assets.example.test/title.png',
      'title_logo_webp_url':'https://assets.example.test/title.webp',
      'landscape_webp':'https://assets.example.test/landscape.webp',
    });
    expect(meta.titleLogo,'https://assets.example.test/title.webp');
    expect(meta.posterArtwork,'https://assets.example.test/landscape.webp');
    final portraitOnly=TvTileMetadata.fromContentJson({
      'id':57,'video_type':1,
      'poster_webp_url':'https://assets.example.test/portrait.webp',
    });
    expect(portraitOnly.posterArtwork,isNull,
      reason:'Landscape shelves must not stretch portrait poster variants');
    final legacy=TvTileMetadata.fromContentJson({
      'id':56,'video_type':1,
      'title_logo_url':'https://assets.example.test/title.png',
      'title_logo_webp_url':'https://assets.example.test/not-really-png.png',
    });
    expect(legacy.titleLogo,'https://assets.example.test/title.png');
  });

  test('explicit missing authentic artwork hides titles from all catalogue payloads', () {
    final good={'id':1,'video_type':1,'name':'Verified',
      'artwork_ready':true,'title_logo_webp_url':'https://assets.example.test/genuine.webp'};
    final missing={'id':2,'video_type':1,'name':'Needs artwork','artwork_ready':false};
    final unknown={'id':3,'video_type':1,'name':'Legacy pending migration'};
    expect(TvTileMetadata.hiddenByArtworkGate(missing),isTrue);
    expect(TvTileMetadata.hiddenByArtworkGate(good),isFalse);
    expect(TvTileMetadata.hiddenByArtworkGate(unknown),isFalse,
      reason:'Legacy catalogue must not vanish until server quality contract is active');
    expect(TvTileMetadata.hiddenByArtworkGate({'tv_ui':{'artwork_ready':false}}),isTrue);
    expect(shelves.SectionListModel.fromJson({'result':[{'data':[good,missing,unknown]}]})
      .result!.first.data!.length,2);
    expect(banners.SectionBannerModel.fromJson({'result':[good,missing,unknown]})
      .result!.length,2);
    expect(search.SearchModel.fromJson({'result':[good,missing,unknown]})
      .result!.length,2);
    expect(details.ContentDetailModel.fromJson({'result':[missing]}).result,isEmpty);
  });

  testWidgets('all focused titles have age and TMDB metadata, without invented values',(t)async {
    await t.pumpWidget(const MaterialApp(home:Scaffold(body:Column(children:[
      TvContentBadges(metadata:TvTileMetadata(ageRating:'TV-14',rating:7.8)),
      TvContentBadges(metadata:TvTileMetadata()),
    ]))));
    expect(find.text('Age TV-14'),findsOneWidget);
    expect(find.text('★ 7.8'),findsOneWidget);
    expect(find.text('Age NR'),findsNothing);
    expect(find.text('TMDB —/10'),findsNothing);
    expect(find.textContaining('TMDB'),findsNothing);
    expect(t.takeException(),isNull);
  });
}
