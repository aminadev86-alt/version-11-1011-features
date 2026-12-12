import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:enjogerere/services/tv_search_history.dart';
import 'package:enjogerere/services/tv_search_discovery.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(()=>SharedPreferences.setMockInitialValues({}));
  test('committed searches persist, promote and stay account scoped',() async {
    final store=TvSearchHistory();
    await store.remember('alice:adult','  First   movie  ');
    await store.remember('alice:adult','Second');
    await store.remember('alice:adult','FIRST movie');
    expect(await TvSearchHistory().read('alice:adult'),['FIRST movie','Second']);
    expect(await store.read('bob:adult'),isEmpty);
    expect(await store.read('alice:kids'),isEmpty);
    await store.remove('alice:adult','FIRST movie');
    expect(await store.read('alice:adult'),['Second']);
    await store.clear('alice:adult');
    expect(await store.read('alice:adult'),isEmpty);
  });
  test('history serializes concurrent writers and remains bounded',() async {
    await Future.wait(List.generate(30,(i)=>TvSearchHistory().remember('a','Movie $i')));
    final values=await TvSearchHistory().read('a');
    expect(values.length,20);expect(values.first,'Movie 29');expect(values.last,'Movie 10');
  });
  test('curated prompts preserve admin order without invented defaults',() {
    expect(TvSearchDiscovery.parse(null),isEmpty);
    expect(TvSearchDiscovery.parse('{"popular":true}'),isEmpty);
    expect(TvSearchDiscovery.parse('["  New   movies ", "NEW movies", 2, "x", "Full episodes"]'),['New movies','Full episodes']);
    expect(TvSearchDiscovery.parse('bad json'),isEmpty);
  });
}
