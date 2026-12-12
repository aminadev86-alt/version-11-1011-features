import 'package:enjogerere/services/tv_tag_rules.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:async';
import 'dart:math';
import 'package:enjogerere/utils/constant.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:enjogerere/webservice/apiservices.dart';

/// A bounded presentation contract. Never owns access, stream or native policy.
class TvPresentation {
  static const renderer=2;
  static const ranges=<String,List<double>>{
    'title_size':[18,32],'body_size':[12,20],'meta_size':[10,16],'caption_size':[11,18],
    'page_margin':[16,64],'toolbox_width':[180,300],'rail_gap':[2,40],'card_width':[180,380],
    'focus_width':[1,4],'hero_fraction':[0.4,0.75],'corner_radius':[0,28],'section_gap':[0,32],
  };
  static const colors={'background','foreground','muted','accent','danger'};
  static const slots=<String,List<String>>{
    'catalogue':['hero','rail'],'search_results':['hero','rail'],
    'home':['hero','tabs','rails'],'search':['categories','history','editorial','results'],
    'details':['title','badges','metadata','synopsis','actions','sections'],
    'cast':['person','filmography'],'episodes':['seasons','hero','rail'],
    'watchlist':['hero','rail'],'store':['hero','rail'],'account':['membership','management'],
    'settings':['profile','playback','storage','support','signout'],'player':['title','seekbar','actions'],
  };
  final Map<String,dynamic> data;
  TvPresentation._(this.data);
  int get revision=>data['revision'] as int;
  String get audience=>data['audience'] as String;
  double number(String key,double fallback)=>(data['tokens'][key] as num?)?.toDouble() ?? fallback;
  Color color(String key,Color fallback){final raw=data['tokens'][key];return raw is String?Color(int.parse('FF${raw.substring(1)}',radix:16)):fallback;}
  String label(String id,String fallback)=>(data['labels'][id] as String?) ?? fallback;
  bool visible(String id)=>!(data['hidden'] as List).contains(id);
  List<String> order(String page)=>List<String>.from(data['pages'][page] ?? slots[page] ?? []);
  String? artwork(String id)=>(data['artwork'][id] as String?);
  Map<String,dynamic> style(String binding){
    final result=<String,dynamic>{},all=data['styles'];if(all is! Map)return result;
    final parts=binding.split('.');
    for(var i=1;i<=parts.length;i++){final item=all[parts.take(i).join('.')];if(item is Map)result.addAll(Map<String,dynamic>.from(item));}
    return result;
  }
  String get artworkLoading=>data['artwork_loading'] as String? ?? 'reveal_together';
  String encode()=>jsonEncode(data);
  static TvPresentation parse(String raw,{required String audience}){
    if(utf8.encode(raw).length>65536)throw const FormatException('Presentation exceeds64KiB');
    final value=jsonDecode(raw);
    if(value is! Map<String,dynamic>)throw const FormatException('Expected presentation object');
    const keys={'schema_version','renderer_min','renderer_max','revision','audience','rollout','tokens','pages','labels','hidden','artwork','artwork_loading','styles','tag_rules'};
    if(value.keys.any((k)=>!keys.contains(k)))throw const FormatException('Unknown presentation field');
    if(value['schema_version']!=1||value['renderer_min'] is! int||value['renderer_max'] is! int||
      value['renderer_min']>renderer||value['renderer_max']<renderer||value['renderer_min']<1||value['renderer_max']>100)
      throw const FormatException('Incompatible renderer');
    if(value['revision'] is! int||value['revision']<0||value['audience']!=audience||!{'adult','kids'}.contains(audience))
      throw const FormatException('Invalid revision/audience');
    if(value['rollout'] is! int||value['rollout']<0||value['rollout']>100)throw const FormatException('Invalid rollout');
    if(value.containsKey('artwork_loading')&&!{'reveal_together','card_first'}.contains(value['artwork_loading']))throw const FormatException('Invalid artwork loading mode');
    final tokens=value['tokens'];if(tokens is! Map||!tokens.keys.toSet().containsAll({...ranges.keys.where((k)=>k!='corner_radius'&&k!='section_gap'),...colors}))throw const FormatException('Missing tokens');
    for(final entry in tokens.entries){
      if(ranges.containsKey(entry.key)){
        final n=entry.value,bounds=ranges[entry.key]!;
        if(n is! num||!n.isFinite||n<bounds[0]||n>bounds[1])throw FormatException('Invalid token ${entry.key}');
      }else if(!colors.contains(entry.key)||entry.value is! String||!RegExp(r'^#[0-9A-Fa-f]{6}$').hasMatch(entry.value)){
        throw FormatException('Unknown/invalid token ${entry.key}');
      }
    }
    final pages=value['pages'];if(pages is! Map||!pages.keys.toSet().containsAll(slots.keys))throw const FormatException('Missing pages');
    for(final page in pages.entries){
      final allowed=slots[page.key],order=page.value;
      if(allowed==null||order is! List||order.length!=order.toSet().length||order.any((e)=>e is! String||!allowed.contains(e)))
        throw const FormatException('Invalid page composition');
    }
    final labels=value['labels'],hidden=value['hidden'],artwork=value['artwork'];
    if(labels is! Map||labels.length>100||hidden is! List||hidden.length>100||artwork is! Map||artwork.length>100)
      throw const FormatException('Invalid presentation collections');
    bool id(dynamic value)=>value is String&&RegExp(r'^[a-z][a-z0-9_.:-]{0,79}$').hasMatch(value);
    for(final entry in labels.entries){if(!id(entry.key)||entry.value is! String||entry.value.length>120)throw const FormatException('Invalid label');}
    if(hidden.any((e)=>!id(e)))throw const FormatException('Invalid visibility binding');
    for(final entry in artwork.entries){final uri=entry.value is String?Uri.tryParse(entry.value):null;
      if(!id(entry.key)||uri==null||uri.scheme!='https'||uri.host.isEmpty||uri.userInfo.isNotEmpty||entry.value.length>2048)
        throw const FormatException('Invalid artwork URL');}
    final styles=value['styles'];
    if(styles!=null){
      if(styles is! Map||styles.length>200)throw const FormatException('Invalid styles');
      for(final entry in styles.entries){
        if(!id(entry.key)||entry.value is! Map)throw const FormatException('Invalid style binding');
        for(final field in (entry.value as Map).entries){
          final key=field.key,v=field.value;
          if(key=='font_family'){if(!{'TvSans','Inter','sans-serif','serif','monospace'}.contains(v))throw const FormatException('Unsupported font');}
          else if(key=='color'){if(v is! String||!RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(v))throw const FormatException('Invalid style color');}
          else if(key=='font_size'){if(v is! num||!v.isFinite||v<8||v>42)throw const FormatException('Invalid font size');}
          else if(key=='font_weight'){if(v is! int||v<400||v>900||v%100!=0)throw const FormatException('Invalid font weight');}
          else throw const FormatException('Unsupported style field');
        }
      }
    }
    TvTagRule.validateAll(value['tag_rules']);
    return TvPresentation._(Map<String,dynamic>.unmodifiable(value));
  }
}

class TvPresentationController extends ChangeNotifier {
  static final instance=TvPresentationController();
  final Future<String?> Function(String audience)? fetcher;
  TvPresentationController({this.fetcher});
  TvPresentation? _active,_bundled;
  String _audience='adult';int _generation=0;
  Map<String,dynamic> _tagRules=const {};
  Map<String,dynamic> get tagRules=>_tagRules;
  TvPresentation? get active=>_active;
  String get audience=>_audience;
  Future<void> load({required bool kids})async{
    final audience=kids?'kids':'adult',generation=++_generation;_audience=audience;_tagRules=const {};
    final base=jsonDecode(await rootBundle.loadString('assets/ui/presentation-v1.json')) as Map<String,dynamic>;
    base['audience']=audience;
    final bundled=TvPresentation.parse(jsonEncode(base),audience:audience);
    final prefs=await SharedPreferences.getInstance();TvPresentation selected=bundled;
    for(final raw in prefs.getStringList('tv.presentation.$audience') ?? <String>[]){
      try{selected=TvPresentation.parse(raw,audience:audience);break;}catch(_){}
    }
    try{final saved=jsonDecode(prefs.getString('tv.card.tags.$audience') ?? '{}');TvTagRule.validateAll(saved);if(generation==_generation)_tagRules=Map<String,dynamic>.from(saved);}catch(_){}
    if(generation!=_generation)return;_bundled=bundled;_active=selected;notifyListeners();
    try{
      String? raw;
      if(fetcher!=null){raw=await fetcher!(audience).timeout(const Duration(seconds:8));}
      else {
        final result=await ApiService().genaralSetting().timeout(const Duration(seconds:8));
        if(result.status!=200)return;
        if(generation!=_generation)return;
        final tags=result.result?.where((e)=>e.key=='tv_card_tags_$audience').firstOrNull?.value;
        if(tags!=null){try{final rules=jsonDecode(tags);TvTagRule.validateAll(rules);_tagRules=Map<String,dynamic>.from(rules);await prefs.setString('tv.card.tags.$audience',tags);if(generation!=_generation)return;notifyListeners();}catch(_){}}
        raw=result.result?.where((e)=>e.key=='tv_presentation_$audience').firstOrNull?.value;
      }
      if(generation!=_generation)return;
      if(raw==null)return;
      final next=TvPresentation.parse(raw,audience:audience);
      // A server rollback is a newly published revision. Stale caches must not
      // replace a newer layout already accepted by this installation.
      if(next.revision<selected.revision)return;
      // Rollout selection is a stable non-identifying installation bucket.
      final key='tv.presentation.bucket';var bucket=prefs.getInt(key);
      if(bucket==null){bucket=DateTime.now().microsecondsSinceEpoch%100;await prefs.setInt(key,bucket);}
      if(bucket>=next.data['rollout'])return;
      await apply(next,prefs:prefs,generation:generation);
    }catch(_){/* Keep last known good. No credential or config payload logging. */}
  }
  Future<void> apply(TvPresentation next,{SharedPreferences? prefs,int? generation})async{
    if(next.audience!=_audience||generation!=null&&generation!=_generation)return;
    final storage=prefs ?? await SharedPreferences.getInstance();
    final old=storage.getStringList('tv.presentation.$_audience') ?? <String>[];
    await storage.setStringList('tv.presentation.$_audience',[next.encode(),...old.where((s)=>s!=next.encode()).take(1)]);
    if(generation!=null&&generation!=_generation||next.audience!=_audience)return;
    _active=next;notifyListeners();
  }
  @override void dispose(){++_generation;super.dispose();}
  Future<void> rollback()async{
    final prefs=await SharedPreferences.getInstance(),key='tv.presentation.$_audience';
    final versions=prefs.getStringList(key) ?? [];
    TvPresentation? previous;
    if(versions.length>1){try{previous=TvPresentation.parse(versions[1],audience:_audience);}catch(_){}}
    previous ??= _bundled;if(previous!=null)await apply(previous,prefs:prefs);
  }
}

class TvPresentationScope extends InheritedNotifier<TvPresentationController>{
  const TvPresentationScope({super.key,required super.notifier,required super.child});
  static Map<String,dynamic> tagsOf(BuildContext context){
    final controller=context.dependOnInheritedWidgetOfExactType<TvPresentationScope>()?.notifier;
    return controller?.audience==(Constant.userIsKid?'kids':'adult') ? controller!.tagRules : const {};
  }
  static TvPresentation? of(BuildContext context){
    final controller=context.dependOnInheritedWidgetOfExactType<TvPresentationScope>()?.notifier;
    final audience=Constant.userIsKid?'kids':'adult';
    if(controller!=null&&controller.audience!=audience){WidgetsBinding.instance.addPostFrameCallback((_){if(controller.audience!=audience)controller.load(kids:Constant.userIsKid);});return null;}
    return controller?.active;
  }
}
class TvConfiguredSections extends StatelessWidget{
  final String page;final Map<String,Widget> sections;
  const TvConfiguredSections({super.key,required this.page,required this.sections});
  @override Widget build(BuildContext context){final config=TvPresentationScope.of(context);
    final order=config?.order(page) ?? TvPresentation.slots[page] ?? sections.keys.toList();
    return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[for(final id in order)
      if(sections.containsKey(id)&&(config?.visible('$page.$id') ?? true))KeyedSubtree(key:ValueKey('$page.$id'),child:sections[id]!)]);
  }
}

double tvUiScale(BuildContext context){final size=MediaQuery.sizeOf(context);return min(size.width/960,size.height/540).clamp(.7,2.0);}
double tvUiDimension(BuildContext context,String key,double fallback){final config=TvPresentationScope.of(context);return config==null?fallback:config.number(key,fallback)*tvUiScale(context);}
Color tvUiColor(BuildContext context,String key,Color fallback)=>TvPresentationScope.of(context)?.color(key,fallback) ?? fallback;

/// Registered page layers remain compiled widgets; remote data controls order
/// and visibility without injecting executable content or changing access rules.
class TvConfiguredStack extends StatelessWidget{
  final String page;final Map<String,List<Widget>> layers;
  const TvConfiguredStack({super.key,required this.page,required this.layers});
  @override Widget build(BuildContext context){final config=TvPresentationScope.of(context);
    final order=config?.order(page) ?? TvPresentation.slots[page] ?? layers.keys.toList();
    return Stack(fit:StackFit.expand,children:[for(final id in order)
      if(config?.visible('$page.$id') ?? true)...(layers[id] ?? <Widget>[])]);
  }
}

/// Bounded per-page/component/item text overrides; never injects executable UI.
TextStyle tvUiTextStyle(BuildContext context,String binding,TextStyle base){
  final values=TvPresentationScope.of(context)?.style(binding) ?? const <String,dynamic>{};
  if(values.isEmpty)return base;
  final size=(values['font_size'] as num?)?.toDouble(),weight=values['font_weight'] as int?;
  final color=values['color'] is String?Color(int.parse('FF${(values['color'] as String).substring(1)}',radix:16)):base.color;
  final family=values['font_family'] as String?;
  var style=base.copyWith(fontSize:size==null?null:size*tvUiScale(context),fontWeight:weight==null?null:FontWeight.values[weight~/100-1],color:color);
  if(family=='Inter')style=GoogleFonts.inter(textStyle:style);
  else if(family!=null)style=style.copyWith(fontFamily:family);
  return style;
}
