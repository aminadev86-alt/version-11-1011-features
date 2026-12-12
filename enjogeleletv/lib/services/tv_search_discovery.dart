import 'dart:convert';
import 'package:enjogerere/webservice/apiservices.dart';

/// Administrator-owned prompts. Never derived from another user's history.
class TvSearchDiscovery {
  static List<String> parse(String? raw) {
    if(raw==null||raw.trim().isEmpty)return [];
    try {
      final decoded=jsonDecode(raw);if(decoded is! List)return [];
      final seen=<String>{};final result=<String>[];
      for(final item in decoded) {
        if(item is! String)continue;
        final text=item.trim().replaceAll(RegExp(r'\s+'),' ');
        if(text.length<2||text.length>80||!seen.add(text.toLowerCase()))continue;
        result.add(text);if(result.length==12)break;
      }
      return result;
    }catch(_){return [];}
  }
  static Future<List<String>> load({bool kids=false}) async {
    final settings=await ApiService().genaralSetting();
    if(settings.status!=200)return [];
    return parse(settings.result?.where((e)=>e.key==(kids?'tv_search_prompts_kids':'tv_search_prompts')).firstOrNull?.value);
  }
}
