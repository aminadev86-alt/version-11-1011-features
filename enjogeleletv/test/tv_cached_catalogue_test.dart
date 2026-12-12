import 'dart:async';
import 'dart:convert';
import 'package:enjogerere/services/tv_catalogue_store.dart';
import 'package:enjogerere/provider/sectiondataprovider.dart';
import 'package:enjogerere/model/sectionlistmodel.dart' as shelf;
import 'package:enjogerere/model/sectionbannermodel.dart' as banner;
import 'package:enjogerere/utils/constant.dart';
import 'package:enjogerere/webservice/apiservices.dart';
import 'package:flutter_test/flutter_test.dart';
class SnapshotStore implements TvCatalogueStore {
  final values=<String,String>{};final reads=<String>[];
  String? seedBanner,seedShelf;
  @override Future<String?> read(String key)async{
    reads.add(key);return values[key] ?? (key.contains('section_banner')?seedBanner:seedShelf);
  }
  @override Future<void> write(String key,String value)async{values[key]=value;}
}
class SnapshotApi extends ApiService {
  final bannerResponse=Completer<banner.SectionBannerModel>(),shelfResponse=Completer<shelf.SectionListModel>();
  @override Future<banner.SectionBannerModel> sectionBanner(dynamic id,home)=>bannerResponse.future;
  @override Future<shelf.SectionListModel> sectionList(dynamic id,home,page)=>shelfResponse.future;
}
void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp((){Constant.userID='snapshot-user';Constant.userIsKid=false;});
  test('cached first viewport is published and warmed before pending network responses',()async{
    final api=SnapshotApi(),store=SnapshotStore();final warmed=<String>[];
    store.seedBanner=jsonEncode({'status':200,'result':[{'id':1,'landscape':'https://art.invalid/hero.jpg'}]});
    store.seedShelf=jsonEncode({'status':200,'current_page':1,'result':[{'id':1,'video_type':1,'data':[{'id':3,'name':'Saved title','landscape':'https://art.invalid/poster.jpg'}]}]});
    final provider=SectionDataProvider(api:api,cache:store,warmArtwork:(images)async{warmed.addAll(images);});
    final pending=provider.loadCatalogue(0,'1');await Future<void>.delayed(Duration.zero);
    expect(provider.sectionListModel.result!.first.data!.first.name,'Saved title');
    expect(provider.sectionBannerModel.result,isNull);
    expect(store.reads.any((key)=>key.contains('section_banner')),isFalse);
    expect(provider.loadingSectionInitial,isFalse);expect(provider.loadingBanner,isFalse);
    expect(warmed,contains('https://art.invalid/poster.jpg'));
    api.bannerResponse.complete(banner.SectionBannerModel(status:503));
    api.shelfResponse.complete(shelf.SectionListModel(status:503));await pending;
    expect(store.values,isEmpty);expect(provider.sectionListModel.result!.first.data!.first.name,'Saved title');provider.dispose();
  });
  test('old account response cannot overwrite cache or expose titles after account switch',()async{
    final api=SnapshotApi(),store=SnapshotStore();
    final provider=SectionDataProvider(api:api,cache:store,warmArtwork:(_)async{});
    final pending=provider.loadCatalogue(0,'1');await Future<void>.delayed(Duration.zero);
    Constant.userID='different-user';Constant.userIsKid=true;
    api.bannerResponse.complete(banner.SectionBannerModel.fromJson({'status':200,'result':[{'id':7}]}));
    api.shelfResponse.complete(shelf.SectionListModel.fromJson({'status':200,'result':[{'id':7,'data':[{'id':7,'name':'Private old title'}]}]}));
    await pending;expect(store.values,isEmpty);expect(provider.sectionListModel.result,anyOf(isNull,isEmpty));provider.dispose();
  });
}
