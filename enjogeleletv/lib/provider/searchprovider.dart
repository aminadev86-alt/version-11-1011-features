import 'package:enjogerere/services/tv_search_discovery.dart';
import 'package:enjogerere/utils/constant.dart';
import 'package:enjogerere/provider/tv_search_controller.dart';
import 'package:enjogerere/webservice/apiservices.dart';

Future<List<String>> _emptyDiscovery() async=>[];
class SearchProvider extends TvSearchController {
  final Future<List<String>> Function() discoveryLoader;
  SearchProvider.withLoader(TvSearchLoader loader,{this.discoveryLoader=_emptyDiscovery}) : super(load: loader);

  SearchProvider() : this._(ApiService());
  SearchProvider._(ApiService service)
      : discoveryLoader=(()=>TvSearchDiscovery.load(kids:Constant.userIsKid==true)), super(load: (query, page) => service.searchTvContent(query, page));
}

