import 'package:enjogerere/utils/hive_service.dart';
abstract class TvCatalogueStore {
  Future<String?> read(String key);
  Future<void> write(String key,String value);
}
class HiveTvCatalogueStore implements TvCatalogueStore {
  @override Future<String?> read(String key)async=>(await HiveService.instance.homeCacheBox).get(key);
  @override Future<void> write(String key,String value)async{await (await HiveService.instance.homeCacheBox).put(key,value);}
}
