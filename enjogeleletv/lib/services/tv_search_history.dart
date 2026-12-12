import 'package:shared_preferences/shared_preferences.dart';

/// Local, bounded, account/Kids-scoped history. Typing alone is never recorded.
class TvSearchHistory {
  static const int limit=20;
  static Future<void> _tail=Future<void>.value();
  String _key(String scope)=>'tv.search.history.v1.${Uri.encodeComponent(scope)}';
  static String normalize(String query)=>query.trim().replaceAll(RegExp(r'\s+'),' ');
  Future<List<String>> read(String scope) async {
    await _tail;
    final prefs=await SharedPreferences.getInstance();
    return (prefs.getStringList(_key(scope))??[]).where((q)=>q.length>=2&&q.length<=160).take(limit).toList();
  }
  Future<void> _mutate(String scope,List<String> Function(List<String>) update) {
    final operation=_tail.then((_) async {
      final prefs=await SharedPreferences.getInstance();
      final next=update(List<String>.from(prefs.getStringList(_key(scope))??[]));
      await prefs.setStringList(_key(scope),next.take(limit).toList());
    });
    _tail=operation.catchError((Object _){});return operation;
  }
  Future<void> remember(String scope,String query) {
    query=normalize(query);if(query.length<2||query.length>160)return Future<void>.value();
    final value=query;
    return _mutate(scope,(old)=>[value,...old.where((q)=>q.toLowerCase()!=value.toLowerCase())]);
  }
  Future<void> remove(String scope,String query)=>_mutate(scope,(old)=>old.where((q)=>q!=query).toList());
  Future<void> clear(String scope)=>_mutate(scope,(_)=>[]);
}
