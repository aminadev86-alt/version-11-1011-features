import 'package:enjogerere/utils/tv_browse_presentation.dart';
import 'dart:async';

import 'package:enjogerere/model/searchmodel.dart';
import 'package:enjogerere/pages/searchcontent.dart' show tvUniqueSearchResults;
import 'package:enjogerere/model/sectionlistmodel.dart' as shelf;
import 'package:enjogerere/model/sectiondetailmodel.dart' as detail;
import 'package:enjogerere/model/tv_tile_metadata.dart';
import 'package:enjogerere/provider/tv_search_controller.dart';
import 'package:enjogerere/utils/tv_shelf_layout.dart';
import 'package:enjogerere/widget/focusbase.dart';
import 'package:enjogerere/widget/season_bridge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

SearchModel response(int id, {bool more = false, int page = 1}) => SearchModel(
  status: 200,
  result: [Result(id: id, videoType: 1)],
  morePage: more,
  currentPage: page,
);

void main() {
  test('search hides exact duplicated records but preserves distinct IDs sharing artwork', () {
    final results=tvUniqueSearchResults([
      Result(id:7,videoType:1,name:'Guest from the Future 1',landscape:'shared.jpg'),
      Result(id:7,videoType:1,name:'Guest from the Future 1',landscape:'shared.jpg'),
      Result(id:8,videoType:1,name:'Guest from the Future 2',landscape:'shared.jpg'),
      Result(id:7,videoType:2,name:'Another series',landscape:'shared.jpg'),
    ]);
    expect(results.length,3);
    expect(results.map((e)=>e.name),[
      'Guest from the Future 1','Guest from the Future 2','Another series']);
  });
  test('collection artwork preserves complete posters and prefers wide variants', () {
    final item=shelf.Data.fromJson({'id':1,'name':'Action','image':'poster.webp'});
    final poster=TvBrowsePresentation.forItem(item,3);
    expect(poster.image,'poster.webp');expect(poster.contain,isTrue);
    expect(poster.description,contains('High stakes'));
    item.landscape='wide.webp';item.description='Current server description';
    final wide=TvBrowsePresentation.forItem(item,3);
    expect(wide.image,'wide.webp');expect(wide.contain,isFalse);
    expect(wide.description,'Current server description');
    item.id=999;item.description='';
    expect(TvBrowsePresentation.forItem(item,3).description,isEmpty);
    item.id=1;item.name='Different category';
    expect(TvBrowsePresentation.forItem(item,3).description,isEmpty);
  });

  test('responsive TV catalogue rails stay landscape at every TV size', () {
    for (final width in [640.0, 960.0, 1280.0, 1920.0, 3840.0]) {
      final layout = TvShelfLayout.landscapeFor(width);
      expect(layout.width/layout.height, closeTo(16/9, .001));
      expect(layout.width, inInclusiveRange(192,432));
      expect(layout.extent, layout.width+TvShelfLayout.spacing);
      expect(layout.shelfHeight, greaterThan(layout.height));
    }
  });
  test('layout ratios and scroll extent share a single contract', () {
    expect(
      TvShelfLayout.poster.width / TvShelfLayout.poster.height,
      closeTo(2 / 3, .001),
    );
    expect(
      TvShelfLayout.landscape.width / TvShelfLayout.landscape.height,
      closeTo(16 / 9, .001),
    );
    expect(TvShelfLayout.resolve('potrait'), TvShelfLayout.poster);
    expect(
      TvShelfLayout.resolve('landscape', circular: true),
      TvShelfLayout.square,
    );
    expect(TvShelfLayout.landscape.extent, 230);
  });

  test(
    'unverified, invalid, and private classification badges stay hidden',
    () {
      expect(
        TvTileMetadata.fromJson({'match_percent': 89}).matchPercent,
        isNull,
      );
      expect(
        TvTileMetadata.fromJson({'match_percent': 101, 'match_verified': true})
            .matchPercent,
        isNull,
      );
      expect(
        TvTileMetadata.fromJson({
          'match_percent': double.nan,
          'match_verified': true,
        }).matchPercent,
        isNull,
      );
      expect(
        TvTileMetadata.fromJson({
          'country': 'Uganda',
          'category_name': 'Internal',
        }).toJson(),
        isEmpty,
      );
      expect(
        TvTileMetadata.fromJson({'match_percent': 89, 'match_verified': true})
            .matchPercent,
        89,
      );
    },
  );

  test('badge metadata survives cache and section pagination conversion', () {
    final item = detail.Result.fromJson({
      'id': 5,
      'tv_ui': {'vj_name': 'VJ Junior'},
    });
    final converted = shelf.Data.fromResult(item);
    expect(
      shelf.Data.fromJson(converted.toJson()).tvMetadata.vjName,
      'VJ Junior',
    );
  });

  test('latest query wins after the prior response releases its parser', () async {
    final old = Completer<SearchModel>();
    final latest = Completer<SearchModel>();
    final controller = TvSearchController(
      load: (q, p) => q == 'old' ? old.future : latest.future,
    );
    final first = controller.search('old');
    final second = controller.search('new');
    latest.complete(response(2));
    old.complete(response(1));
    await Future.wait([first,second]);
    expect(controller.searchModel.result!.single.id, 2);
    controller.dispose();
  });

  test('clear invalidates pending query without another API call', () async {
    final pending = Completer<SearchModel>();
    int calls = 0;
    final controller = TvSearchController(
      load: (q, p) {
        calls++;
        return pending.future;
      },
    );
    final request = controller.search('action');
    await controller.search('');
    pending.complete(response(1));
    await request;
    expect(calls, 1);
    expect(controller.searchModel.result, isNull);
    expect(controller.loading, isFalse);
    controller.dispose();
  });

  test('failed next page preserves results and can retry', () async {
    int calls = 0;
    final controller = TvSearchController(
      load: (q, p) async {
        calls++;
        if (calls == 1) return response(1, more: true);
        if (calls == 2) throw StateError('offline');
        return response(2, page: 2);
      },
    );
    await controller.search('action');
    await controller.search('action', isLoadMore: true);
    expect(controller.searchModel.result!.single.id, 1);
    expect(controller.loadingMore, isFalse);
    await controller.search('action', isLoadMore: true);
    expect(controller.searchModel.result!.map((e) => e.id), [1, 2]);
    controller.dispose();
  });

  test('query change invalidates a pending previous page', () async {
    final pending = Completer<SearchModel>();
    final controller = TvSearchController(
      load: (q, p) async {
        if (q == 'new') return response(9);
        if (p == 1) return response(1, more: true);
        return pending.future;
      },
    );
    await controller.search('old');
    final page = controller.search('old', isLoadMore: true);
    final latest=controller.search('new');
    pending.complete(response(2, page: 2));
    await Future.wait([page,latest]);
    expect(controller.searchModel.result!.single.id, 9);
    controller.dispose();
  });

  test('completion after provider disposal is safe', () async {
    final pending = Completer<SearchModel>();
    final controller = TvSearchController(load: (q, p) => pending.future);
    final request = controller.search('action');
    controller.dispose();
    pending.complete(response(1));
    await request;
  });

  testWidgets(
    'focus changes keep tile bounds and external nodes remain usable',
    (tester) async {
      final first = FocusNode();
      final second = FocusNode();
      Widget host(FocusNode node) => MaterialApp(
        home: Scaffold(
          body: FocusBase(
            focusNode: node,
            onPressed: () {},
            child: const SizedBox(width: 150, height: 225),
          ),
        ),
      );
      await tester.pumpWidget(host(first));
      final before = tester.getSize(find.byType(RawMaterialButton));
      first.requestFocus();
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(RawMaterialButton)), before);
      await tester.pumpWidget(host(second));
      second.requestFocus();
      await tester.pumpAndSettle();
      expect(second.hasFocus, isTrue);
      await tester.pumpWidget(const SizedBox());
      expect(() => first.addListener(() {}), returnsNormally);
      first.dispose();
      second.dispose();
    },
  );

  testWidgets(
    'season bridge requires a remote choice and dismiss returns false',
    (tester) async {
      bool? selected;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  selected = await showSeasonBridge(
                    context,
                    seasonName: 'Season 2',
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(selected, isNull);
      expect(find.text('Play Season 2'), findsOneWidget);
      await tester.tap(find.text('Dismiss'));
      await tester.pumpAndSettle();
      expect(selected, isFalse);
    },
  );
}
