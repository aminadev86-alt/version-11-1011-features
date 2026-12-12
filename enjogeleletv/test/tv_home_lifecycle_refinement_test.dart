import 'dart:async';
import 'package:enjogerere/services/tv_catalogue_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:enjogerere/services/tv_poster_affinity.dart';
import 'package:enjogerere/provider/sectiondataprovider.dart';
import 'package:enjogerere/utils/constant.dart';
import 'package:enjogerere/webservice/apiservices.dart';
import 'package:enjogerere/model/sectionbannermodel.dart';
class EmptyPromotionCache implements TvCatalogueStore {
 @override Future<String?> read(String key)async=>null;
 @override Future<void> write(String key,String value)async{}
}
class LatePromotionApi extends ApiService {
 final response=Completer<SectionBannerModel>();int calls=0;
 @override Future<SectionBannerModel> sectionBanner(dynamic id,dynamic home){calls++;return response.future;}
}
void main(){
 TestWidgetsFlutterBinding.ensureInitialized();
 setUp(()=>SharedPreferences.setMockInitialValues({}));
 test('signed-in users never request promotional banners',()async{
  Constant.userID='42';final api=LatePromotionApi();final p=SectionDataProvider(api:api,cache:EmptyPromotionCache(),warmArtwork:(_)async{});
  await p.getSectionBanner(0,'1');expect(api.calls,0);expect(p.sectionBannerModel.result,isNull);p.dispose();
 });
 test('a guest banner arriving after retirement cannot revive it',()async{
  Constant.userID=null;final api=LatePromotionApi();final p=SectionDataProvider(api:api,cache:EmptyPromotionCache(),warmArtwork:(_)async{});
  final pending=p.getSectionBanner(0,'1');await Future<void>.delayed(Duration.zero);
  p.retirePromotionalBanner();api.response.complete(SectionBannerModel(status:200,result:[Result(id:4,name:'Old promotion')]));await pending;
  expect(p.sectionBannerModel.result,isNull);expect(p.loadingBanner,false);p.dispose();
 });
 test('poster affinity is profile isolated and rejects unsafe URLs',()async{
  final store=TvPosterAffinity();await store.observe('42:false',['https://fixture.invalid/movie.jpg','https://user:secret@fixture.invalid/a.jpg','file:///tmp/a']);
  expect(await store.preferred('42:false'),['https://fixture.invalid/movie.jpg']);expect(await store.preferred('42:true'),isEmpty);expect(await store.preferred('43:false'),isEmpty);
  await store.observe('guest:false',['https://fixture.invalid/guest.jpg']);expect(await store.preferred('guest:false'),isEmpty);
 });
 test('affinity storage stays bounded and recovers from malformed entries',()async{
  final prefs=await SharedPreferences.getInstance();await prefs.setString('tv.art.affinity.42:false','{"https://bad.invalid/a":{"hits":"bad","seen":0}}');
  final store=TvPosterAffinity();await store.observe('42:false',[for(var i=0;i<100;i++)'https://fixture.invalid/$i.jpg']);expect((await store.preferred('42:false')).length,8);
  expect(prefs.getString('tv.art.affinity.42:false')!.length,lessThan(15000));
 });
}
