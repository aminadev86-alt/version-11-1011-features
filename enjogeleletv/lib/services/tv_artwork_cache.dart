import 'package:http/http.dart' as http;
import 'dart:async';
import 'dart:convert';
import 'package:file/file.dart' as fs;
import 'package:file/local.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Compressed artwork lives on disk. This never pins decoded images in RAM.
/// Support storage survives routine temporary-cache eviction; Android Clear Data
/// and the explicit artwork-clear action intentionally remove it.
class TvArtworkFiles implements FileSystem {
  Future<fs.Directory>? _directory;
  Future<fs.Directory> get directory=>_directory ??= _open();
  TvArtworkFiles({Future<fs.Directory>? directory}) : _directory=directory;
  static Future<fs.Directory> _open()async{
    final base=await getApplicationSupportDirectory();
    return const LocalFileSystem().directory(p.join(base.path,'tv-artwork-v1')).create(recursive:true);
  }
  @override Future<fs.File> createFile(String name)async{
    if(p.basename(name)!=name)throw ArgumentError('Invalid artwork filename');
    final folder=await directory;await folder.create(recursive:true);return folder.childFile(name);
  }
}

class TvArtworkCache extends CacheManager {
  static final instance=TvArtworkCache();
  static const diskBudget=128*1024*1024, startupBudget=24*1024*1024, startupLimit=24;
  final TvArtworkFiles files;
  final int maxBytes;
  final Future<FileInfo?> Function(String) legacyLookup;
  Timer? _maintenance;
  Future<void> _serial=Future<void>.value();
  final Set<String> _pins={};
  bool _pinsLoaded=false;
  int _generation=0,_completedGeneration=-1;
  List<String> _startupUrls=[];
  Future<void>? _warming;
  TvArtworkCache({TvArtworkFiles? files,CacheInfoRepository? repository,FileService? service,int maxBytes=diskBudget,
    Future<FileInfo?> Function(String)? legacyLookup})
      : this._(files ?? TvArtworkFiles(),repository,service,maxBytes,legacyLookup ?? _legacy);
  static Future<FileInfo?> _legacy(String url)=>DefaultCacheManager().getFileFromCache(url);
  TvArtworkCache._(this.files,CacheInfoRepository? repository,FileService? service,this.maxBytes,this.legacyLookup)
      : super(Config('tv-artwork-v1',fileSystem:files,repo:repository ?? JsonCacheInfoRepository(databaseName:'tv-artwork-v1-index'),
          stalePeriod:const Duration(days:90),maxNrOfCacheObjects:1000,
          fileService:service ?? TvArtworkFileService()));

  @override Stream<FileResponse> getFileStream(String url,{String? key,Map<String,String>? headers,bool withProgress=false})async*{
    try{
      if(await getFileFromCache(key ?? url)==null){
        final legacy=await legacyLookup(url);
        if(legacy!=null&&await legacy.file.exists()&&await legacy.file.length()<=8*1024*1024){
          await putFile(url,await legacy.file.readAsBytes(),key:key,maxAge:legacy.validTill.difference(DateTime.now()));
        }
      }
    }catch(_){/* Migration is opportunistic; the normal fetch remains usable. */}
    await for(final response in super.getFileStream(url,key:key,headers:headers,withProgress:withProgress)){
      if(response is FileInfo){
        // Last-use timestamps implement the disk budget's LRU ordering.
        unawaited(response.file.setLastModified(DateTime.now()).catchError((Object _)=>response.file));
        _maintenance?.cancel();_maintenance=Timer(const Duration(seconds:1),()=>unawaited(trim().catchError((Object _){})));
      }
      yield response;
    }
  }
  Future<void> _readPins(fs.Directory folder)async{
    if(_pinsLoaded)return;_pinsLoaded=true;
    try{final values=jsonDecode(await folder.childFile('startup.json').readAsString());
      if(values is List)_pins.addAll(values.whereType<String>().where((v)=>p.basename(v)==v).take(startupLimit));}catch(_){}
  }
  /// At most two speculative disk downloads; first viewport takes precedence
  /// over distant content. New catalogue generations discard queued old work.
  Future<void> warmStartup(Iterable<String> images){
    final generation=++_generation;
    _startupUrls=images.where((s){final u=Uri.tryParse(s);return u!=null&&u.scheme=='https'&&u.host.isNotEmpty&&u.userInfo.isEmpty;}).toSet().take(startupLimit).toList();
    final queued=(_warming ?? Future<void>.value()).catchError((Object _){}).then((_)async{
      if(generation!=_generation||_completedGeneration==generation)return;
      await _drainStartup();
    });
    _warming=queued;return queued;
  }
  Future<void> _drainStartup()async{
    while(true){
      if(_startupUrls.isEmpty){_completedGeneration=_generation;return;}
      final generation=_generation,urls=List<String>.of(_startupUrls);
      final pinned=<String>{};var bytes=0,next=0;
      final completed=List<({String name,int size})?>.filled(urls.length,null);
      Future<void> worker()async{
        while(generation==_generation&&next<urls.length){
          final index=next++,url=urls[index];
          try{
            // The transport aborts overdue transfers. Do not start additional
            // speculative work merely because an earlier Future timed out.
            final info=await getFileStream(url).where((r)=>r is FileInfo).cast<FileInfo>().first;
            if(generation!=_generation)return;
            final length=await info.file.length();
            completed[index]=(name:p.basename(info.file.path),size:length);
          }catch(_){/* Failed artwork never blocks input or catalogue rendering. */}
        }
      }
      await Future.wait([worker(),worker()]);
      if(generation!=_generation)continue;
      // Pin in viewport priority order, not network completion order.
      for(final entry in completed){
        if(entry!=null&&bytes+entry.size<=startupBudget&&bytes+entry.size<=maxBytes){bytes+=entry.size;pinned.add(entry.name);}
      }
      await _enqueue(()async{
        if(generation!=_generation)return;
        final folder=await files.directory;await folder.create(recursive:true);
        _pinsLoaded=true;_pins..clear()..addAll(pinned);
        final temp=folder.childFile('startup.tmp');await temp.writeAsString(jsonEncode(_pins.toList()),flush:true);
        await temp.rename(p.join(folder.path,'startup.json'));
        await _trim(folder);
      });
      if(generation==_generation){_completedGeneration=generation;return;}
    }
  }
  Future<void> _enqueue(Future<void> Function() work){
    final next=_serial.then((_)=>work());_serial=next.catchError((Object _){});return next;
  }
  Future<void> trim()=>_enqueue(()async{final folder=await files.directory;await _readPins(folder);await _trim(folder);});
  Future<void> _trim(fs.Directory folder)async{
    if(!await folder.exists())return;
    final entries=<({fs.File file,int size,DateTime used})>[];var total=0;
    await for(final entity in folder.list()){
      if(entity is! fs.File||p.basename(entity.path).startsWith('startup.'))continue;
      try{final stat=await entity.stat();total+=stat.size;entries.add((file:entity,size:stat.size,used:stat.modified));}catch(_){}
    }
    entries.sort((a,b)=>a.used.compareTo(b.used));
    for(final entry in entries){
      if(total<=maxBytes)break;
      if(_pins.contains(p.basename(entry.file.path)))continue;
      try{await entry.file.delete();total-=entry.size;}catch(_){}
    }
  }
  @override Future<void> emptyCache()async{
    ++_generation;_startupUrls=[];_maintenance?.cancel();
    if(config.fileService is TvArtworkFileService)(config.fileService as TvArtworkFileService).cancelAll();
    await _warming?.catchError((Object _){});
    await _enqueue(()async{
      await super.emptyCache();_pins.clear();_pinsLoaded=true;
      final folder=await files.directory;
      if(await folder.exists())await for(final file in folder.list()){try{await file.delete(recursive:true);}catch(_){}}
    });
  }
  @override Future<void> dispose()async{
    ++_generation;_startupUrls=[];_maintenance?.cancel();
    if(config.fileService is TvArtworkFileService)(config.fileService as TvArtworkFileService).close();
    await _warming?.catchError((Object _){});_maintenance?.cancel();await _serial;
    // CacheManager starts repository.open in its constructor. Await that work
    // before closing, including disposal immediately after construction.
    try{await store.getCacheSize();}catch(_){}
    await super.dispose();
  }
}

/// A bad image host cannot monopolise slots or fill support storage with a
/// single unbounded response. Stream timeouts also release speculative work.
class TvArtworkFileService extends FileService {
  final http.Client _http;
  final Duration deadline;
  final Set<void Function()> _active={};
  TvArtworkFileService({http.Client? client,this.deadline=const Duration(seconds:12)}):_http=client ?? http.Client(){concurrentFetches=3;}
  void cancelAll(){for(final cancel in _active.toList())cancel();}
  void close(){cancelAll();_http.close();}
  @override Future<FileServiceResponse> get(String url,{Map<String,String>? headers})async{
    final abort=Completer<void>();
    void cancel(){_active.remove(cancel);if(!abort.isCompleted)abort.complete();}
    final timer=Timer(deadline,cancel);
    _active.add(cancel);
    void finish(){timer.cancel();_active.remove(cancel);cancel();}
    try{
      final request=http.AbortableRequest('GET',Uri.parse(url),abortTrigger:abort.future);
      if(headers!=null)request.headers.addAll(headers);
      final response=await _http.send(request).timeout(deadline,onTimeout:(){cancel();throw TimeoutException('Artwork response timed out');});
      if((response.contentLength ?? 0)>8*1024*1024){cancel();throw const FormatException('Artwork exceeds its byte limit');}
      return _BoundedArtworkResponse(HttpGetResponse(response),finish);
    }catch(_){finish();rethrow;}
  }
}
class _BoundedArtworkResponse implements FileServiceResponse {
  final FileServiceResponse source;final void Function() cancel;
  _BoundedArtworkResponse(this.source,this.cancel);
  @override Stream<List<int>> get content async*{
    var received=0;
    try{
      await for(final chunk in source.content){
        received+=chunk.length;
        if(received>8*1024*1024)throw const FormatException('Artwork exceeds its byte limit');
        yield chunk;
      }
    }finally{cancel();}
  }
  @override int? get contentLength=>source.contentLength;
  @override int get statusCode=>source.statusCode;
  @override DateTime get validTill=>source.validTill;
  @override String? get eTag=>source.eTag;
  @override String get fileExtension=>source.fileExtension;
}
