import 'package:enjogerere/widget/catalogue_detail_preview.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Catalogue preview fits a small viewport while details load',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: Center(
        child: SizedBox(
          width: 240,
          height: 120,
          child: CatalogueDetailPreview(
            title: 'Cached title',
            description: 'Cached synopsis',
          ),
        ),
        ),
      ),
    ));

    expect(find.text('Cached title'), findsOneWidget);
    expect(find.text('Cached synopsis'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
