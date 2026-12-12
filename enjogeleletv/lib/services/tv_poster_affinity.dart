import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Local artwork affinity only. Never changes catalogue/access or sends analytics.
class TvPosterAffinity {
 static final instance=TvPosterAffinity();
 Future<void> _queue=Future.value();
 static bool usable(String url){final u=Uri.tryParse(url);return u!=null&&u.scheme=='https'&&u.host.isNotEmpty&&u.userInfo.isEmpty&&url.length<=2048;}
 Future<void> observe(String scope,Iterable<String?> images){
  final urls=images.whereType<String>().where(usable).toSet();
  if(scope.startsWith('guest:')||urls.isEmpty)return Future.value();
  final work=_queue.then((_)async{
   final prefs=await SharedPreferences.getInstance();final now=DateTime.now().millisecondsSinceEpoch;
   final records=_read(prefs.getString('tv.art.affinity.$scope'));
   for(final url in urls){final previous=records[url];records[url]={'hits':((previous?['hits'] as num?)?.toInt() ?? 0)+1,'seen':now};}
   final sorted=records.keys.toList()..sort((a,b)=>_score(records[b]!,now).compareTo(_score(records[a]!,now)));
   await prefs.setString('tv.art.affinity.$scope',jsonEncode({for(final key in sorted.take(64))key:records[key]}));
  });_queue=work.catchError((Object _){});return work;
 }
 Map<String,Map<String,dynamic>> _read(String? raw){try{final value=jsonDecode(raw ?? '{}');if(value is! Map)return {};return {for(final entry in value.entries)if(entry.key is String&&usable(entry.key)&&entry.value is Map&&entry.value['hits'] is num&&entry.value['seen'] is num)entry.key:Map<String,dynamic>.from(entry.value)};}catch(_){return {};}}
 double _score(Map<String,dynamic> item,int now){final hits=(item['hits'] as num?)?.toDouble() ?? 0,seen=(item['seen'] as num?)?.toInt() ?? 0;final days=((now-seen)/86400000).clamp(0,365);return hits.clamp(0,10)*3+30/(1+days);}
 Future<List<String>> preferred(String scope)async{
  if(scope.startsWith('guest:'))return [];
  await _queue;final prefs=await SharedPreferences.getInstance(),now=DateTime.now().millisecondsSinceEpoch;final records=_read(prefs.getString('tv.art.affinity.$scope'));
  final keys=records.keys.where((k)=>now-((records[k]!['seen'] as num?)?.toInt() ?? 0)<30*86400000).toList()..sort((a,b)=>_score(records[b]!,now).compareTo(_score(records[a]!,now)));
  return keys.take(8).toList();
 }
}
