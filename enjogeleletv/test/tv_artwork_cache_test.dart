import 'package:http/http.dart' as http;
import 'dart:io' as io;
import 'dart:async';
import 'package:file/local.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:enjogerere/services/tv_artwork_cache.dart';
import 'package:flutter_test/flutter_test.dart';

class ArtworkService extends FileService {
  int requests=0;bool offline=false;
  @override Future<FileServiceResponse> get(String url,{Map<String,String>? headers})async{
    requests++;if(offline)throw const io.SocketException('offline');return ArtworkResponse();
  }
}
class ArtworkResponse implements FileServiceResponse {
  @override Stream<List<int>> get content=>Stream.value(List<int>.filled(12,1));
  @override int get contentLength=>12;
  @override int get statusCode=>200;
  @override DateTime get validTill=>DateTime.now().add(const Duration(days:1));
  @override String? get eTag=>'art-v1';
  @override String get fileExtension=>'.png';
}
class HeldArtworkService extends ArtworkService {
  final gate=Completer<void>(),started=Completer<void>();
  final urls=<String>[];int active=0,maximumActive=0;
  @override Future<FileServiceResponse> get(String url,{Map<String,String>? headers})async{
    urls.add(url);active++;if(active>maximumActive)maximumActive=active;
    if(urls.length==2)started.complete();
    try{if(url.contains('old'))await gate.future;return ArtworkResponse();}finally{active--;}
  }
}
class TrickleArtworkClient extends http.BaseClient {
  final aborted=Completer<void>();
  final body=StreamController<List<int>>();Timer? timer;
  @override Future<http.StreamedResponse> send(http.BaseRequest request)async{
    (request as http.AbortableRequest).abortTrigger!.then((_){
      if(!aborted.isCompleted)aborted.complete();timer?.cancel();
      if(!body.isClosed){body.addError(http.RequestAbortedException());unawaited(body.close());}
    });
    timer=Timer.periodic(const Duration(milliseconds:5),(_){if(!body.isClosed)body.add([1]);});
    return http.StreamedResponse(body.stream,200,headers:{'content-type':'image/png'});
  }
  @override void close(){timer?.cancel();if(!body.isClosed)unawaited(body.close());}
}
void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  late io.Directory root;
  setUp(()async{root=await io.Directory.systemTemp.createTemp('tv-artwork-test-');});
  tearDown(()async{if(await root.exists())await root.delete(recursive:true);});
  TvArtworkCache manager(ArtworkService service,{int budget=128})=>TvArtworkCache(
    files:TvArtworkFiles(directory:Future.value(const LocalFileSystem().directory('${root.path}/art'))),
    repository:JsonCacheInfoRepository.withFile(io.File('${root.path}/index.json')),
    service:service,maxBytes:budget,legacyLookup:(_)async=>null);
  test('startup artwork survives manager restart and is available offline without a request',()async{
    final network=ArtworkService(),first=manager(ArtworkService());
    await first.warmStartup(['https://art.invalid/first.png']);await first.dispose();
    network.offline=true;final second=manager(network);
    final cached=await second.getFileStream('https://art.invalid/first.png').where((r)=>r is FileInfo).cast<FileInfo>().first;
    expect(await cached.file.readAsBytes(),hasLength(12));expect(network.requests,0);await second.dispose();
  });
  test('disk eviction protects startup files and clear removes managed artwork',()async{
    final cache=manager(ArtworkService(),budget:24);
    await cache.warmStartup(['https://art.invalid/start.png']);
    final cold=await cache.downloadFile('https://art.invalid/cold.png');
    await cold.file.setLastModified(DateTime(2000));
    await cache.downloadFile('https://art.invalid/recent.png');await cache.trim();
    expect(await cold.file.exists(),isFalse);
    expect(await cache.getFileFromCache('https://art.invalid/start.png'),isNotNull);
    await cache.emptyCache();expect(await cache.getFileFromCache('https://art.invalid/start.png'),isNull);
    await cache.dispose();
  });
  test('startup warm list is deduplicated, HTTPS-only and bounded',()async{
    final network=ArtworkService();
    final limited=manager(network);
    await limited.warmStartup(['http://art.invalid/no.png','https://u:p@art.invalid/no.png',
      'https://art.invalid/a.png','https://art.invalid/a.png',for(var i=0;i<40;i++)'https://art.invalid/$i.png']);
    expect(network.requests,TvArtworkCache.startupLimit);await limited.dispose();
  });
  test('catalogue changes replace queued work without spawning more warm workers',()async{
    final service=HeldArtworkService();
    final current=manager(service);
    final old=current.warmStartup(['https://art.invalid/old1.png','https://art.invalid/old2.png','https://art.invalid/old3.png']);
    await service.started.future;
    final latest=current.warmStartup(['https://art.invalid/new.png']);service.gate.complete();
    await Future.wait([old,latest]);
    expect(service.urls,contains('https://art.invalid/new.png'));
    expect(service.urls, isNot(contains('https://art.invalid/old3.png')));
    expect(service.maximumActive,lessThanOrEqualTo(2));await current.dispose();
  });

  test('an absolute transfer deadline aborts even a continuously trickling response',()async{
    final client=TrickleArtworkClient();
    final transport=TvArtworkFileService(client:client,deadline:const Duration(milliseconds:50));
    final response=await transport.get('https://art.invalid/slow.png');
    await expectLater(response.content.drain<void>(),throwsA(isA<http.RequestAbortedException>()));
    expect(client.aborted.isCompleted,isTrue);transport.close();
  });
  test('clearing during warm-up cannot restore cancelled startup files afterward',()async{
    final service=HeldArtworkService();
    final current=manager(service);
    final warming=current.warmStartup(['https://art.invalid/old1.png','https://art.invalid/old2.png']);
    await service.started.future;final clearing=current.emptyCache();service.gate.complete();
    await Future.wait([warming,clearing]);
    expect(await current.getFileFromCache('https://art.invalid/old1.png'),isNull);
    expect(await io.File('${root.path}/art/startup.json').exists(),isFalse);await current.dispose();
  });

}
