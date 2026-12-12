import 'dart:convert';
import 'dart:io';
import 'package:enjogerere/luna/adapters.dart';
import 'package:enjogerere/model/searchmodel.dart';
import 'package:enjogerere_playback/enjogerere_playback.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('actual PHP Layout/Search/Player/Error bodies are consumed without version coercion', () {
    const path = String.fromEnvironment('LUNA_FIXTURES');
    // CI supplies a real artifact; this is explicitly skipped without it.
    final samples = jsonDecode(File(path).readAsStringSync()) as Map;
    expect(lunaLayout(Map<String,dynamic>.from(samples['layout'])).result!.single.id, 9);
    expect(SearchModel.fromJson(Map<String,dynamic>.from(samples['search'])).result!.single.name, 'Film');
    final player = samples['player'] as Map;
    final issuedWindow = DateTime.parse(player['expires_at']).subtract(const Duration(minutes: 1));
    final offer = LunaPlayerOffer.parse(player, now: issuedWindow);
    expect(offer.config.heightCap, 480);
    expect(offer.initialSource().uri.scheme, 'https');
    expect(samples['unauthorized']['schema_version'], 1);
  }, skip: const String.fromEnvironment('LUNA_FIXTURES').isEmpty ? 'Requires actual PHP response artifact from CI' : false);
}
