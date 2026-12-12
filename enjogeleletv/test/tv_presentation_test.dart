import 'dart:convert';
import 'package:enjogerere/services/tv_presentation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  late Map<String,dynamic> baseline;
  setUpAll(()async{baseline=jsonDecode(await rootBundle.loadString('assets/ui/presentation-v1.json'));});
  setUp(()=>SharedPreferences.setMockInitialValues({}));
  Map<String,dynamic> copy()=>jsonDecode(jsonEncode(baseline));
  test('bundled presentation preserves approved order and bounded tokens',(){
    final config=TvPresentation.parse(jsonEncode(baseline),audience:'adult');
    expect(config.order('search').first,'categories');expect(config.number('body_size',0),14);
  });
  test('unsafe schema, audience, code-like keys, dimensions and artwork rejected',(){
    final variants=[
      copy()..['schema_version']=99,copy()..['audience']='kids',copy()..['script']='anything',
      copy()..['tokens']={'card_width':9999},copy()..['tokens']={'body_size':-1},
      copy()..['pages']={'home':['execute']},copy()..['artwork']={'hero':'http://example.com/a.jpg'},
      copy()..['artwork']={'hero':'https://user:pass@example.com/a.jpg'},
    ];
    for(final value in variants)expect(()=>TvPresentation.parse(jsonEncode(value),audience:'adult'),throwsFormatException);
  });
  test('per-section and per-episode fonts inherit without changing other bindings',(){
    final value=copy();value['styles']={'home':{'font_size':14},'home.section.17.title':{'font_size':18,'font_weight':700},'episodes.episode.6248.number':{'font_family':'serif'}};
    final parsed=TvPresentation.parse(jsonEncode(value),audience:'adult');
    expect(parsed.style('home.section.17.title')['font_size'],18);
    expect(parsed.style('home.section.18.title')['font_size'],14);
    expect(parsed.style('episodes.episode.6248.number')['font_family'],'serif');
    expect(parsed.style('settings.profile'),isEmpty);
    for(final bad in [{'font_family':'https://unknown/font.ttf'},{'font_size':999},{'script':'run'}]){
      value['styles']={'home':bad};expect(()=>TvPresentation.parse(jsonEncode(value),audience:'adult'),throwsFormatException);
    }
  });
  test('last-known-good versions retain a rollback without changing account state',()async{
    final prefs=await SharedPreferences.getInstance();await prefs.setString('userId','42');
    final controller=TvPresentationController();
    await controller.apply(TvPresentation.parse(jsonEncode(copy()..['revision']=1),audience:'adult'));
    await controller.apply(TvPresentation.parse(jsonEncode(copy()..['revision']=2),audience:'adult'));
    expect(controller.active!.revision,2);await controller.rollback();expect(controller.active!.revision,1);
    expect(prefs.getString('userId'),'42');expect(prefs.getStringList('tv.presentation.adult')!.length,2);
    controller.dispose();
  });  test('corrupt cache and offline fetch retain the bundled audience fallback',()async{
    final prefs=await SharedPreferences.getInstance();await prefs.setStringList('tv.presentation.kids',['not json']);
    final controller=TvPresentationController(fetcher:(_)async=>throw StateError('offline'));
    await controller.load(kids:true);expect(controller.active!.audience,'kids');expect(controller.active!.revision,0);
    controller.dispose();
  });
  test('audience switching does not use another audience last-known-good',()async{
    final prefs=await SharedPreferences.getInstance();await prefs.setStringList('tv.presentation.adult',[jsonEncode(copy()..['revision']=9)]);
    final controller=TvPresentationController(fetcher:(_)async=>null);await controller.load(kids:true);
    expect(controller.active!.audience,'kids');expect(controller.active!.revision,0);controller.dispose();
  });
  test('stale server configuration cannot replace a newer persisted layout',()async{
    final prefs=await SharedPreferences.getInstance();
    await prefs.setStringList('tv.presentation.adult',[jsonEncode(copy()..['revision']=9)]);
    final controller=TvPresentationController(fetcher:(_)async=>jsonEncode(copy()..['revision']=8));
    await controller.load(kids:false);
    expect(controller.active!.revision,9);
    expect(jsonDecode(prefs.getStringList('tv.presentation.adult')!.first)['revision'],9);
    controller.dispose();
  });

}
