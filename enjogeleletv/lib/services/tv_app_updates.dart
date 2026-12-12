import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

/// Public artifact metadata only. Never ships a private GitHub credential.
class TvUpdateRelease {
  final int versionCode, bytes, minSdk;
  final String packageName, versionName, checksum, source, notes;
  final Uri apk;
  TvUpdateRelease._(this.versionCode,this.bytes,this.minSdk,this.packageName,
    this.versionName,this.checksum,this.source,this.notes,this.apk);
  factory TvUpdateRelease.parse(dynamic raw, {required String packageName,
    required Uri feed, required int currentVersion, required int sdk}) {
    if(raw is! Map || raw['schema_version']!=1 || raw['channel']!='tvpreview' || raw['package']!=packageName) {
      throw const FormatException('Incompatible update channel');
    }
    final code=raw['version_code'],size=raw['bytes'],minimum=raw['min_sdk'];
    final digest=raw['sha256'],source=raw['source_commit'];
    final apk=raw['apk_url'] is String?Uri.tryParse(raw['apk_url']):null;
    if(code is! int || code<=currentVersion || code>2100000000 || size is! int || size<1 || size>256*1024*1024 ||
      minimum is! int || minimum<24 || minimum>sdk || digest is! String || !RegExp(r'^[a-f0-9]{64}$').hasMatch(digest) ||
      source is! String || !RegExp(r'^[a-f0-9]{40}$').hasMatch(source) || apk==null || apk.scheme!='https' ||
      apk.origin!=feed.origin || apk.userInfo.isNotEmpty || apk.hasQuery || apk.hasFragment ||
      !apk.path.startsWith('/tv-updates/tvpreview/') || !apk.path.endsWith('.apk') ||
      apk.pathSegments.any((s)=>s=='..'||s=='.')) throw const FormatException('Invalid update metadata');
    return TvUpdateRelease._(code,size,minimum,packageName,'${raw['version_name'] ?? code}',digest,source,
      '${raw['notes'] ?? ''}'.substring(0,'${raw['notes'] ?? ''}'.length.clamp(0,2000)),apk);
  }
}
class TvAppUpdates {
  TvAppUpdates._();
  static final instance=TvAppUpdates._();
  static const enabled=bool.fromEnvironment('TV_OTA_ENABLED',defaultValue:false);
  static final feed=Uri.parse(const String.fromEnvironment('TV_UPDATE_FEED',
    defaultValue:'https://roman.enjogerere.com/tv-updates/tvpreview.json'));
  static const native=MethodChannel('enjogerere/updates');
  final available=ValueNotifier<TvUpdateRelease?>(null);
  final _dio=Dio(BaseOptions(connectTimeout:const Duration(seconds:10),receiveTimeout:const Duration(seconds:30),
    followRedirects:false,headers:{'Accept':'application/json'}));
  Future<TvUpdateRelease?> check() async {
    if(!enabled || kIsWeb || !Platform.isAndroid) return null;
    final identity=Map<String,dynamic>.from(await native.invokeMethod('identity') as Map);
    // Play-managed installations retain Play's update authority.
    if(identity['installer']=='com.android.vending') return null;
    final info=await PackageInfo.fromPlatform();
    final response=await _dio.getUri(feed,options:Options(validateStatus:(s)=>s==200||s==404));
    if(response.statusCode==404){available.value=null;return null;}
    final raw=response.data;
    if(raw is Map && raw['version_code'] is int && raw['version_code']<=int.parse(info.buildNumber)) {
      available.value=null;return null;
    }
    final release=TvUpdateRelease.parse(raw,packageName:info.packageName,feed:feed,
      currentVersion:int.parse(info.buildNumber),sdk:identity['sdk'] as int);
    available.value=release;return release;
  }
  Future<File> download(TvUpdateRelease release,void Function(double) progress) async {
    if(!enabled || !identical(release,available.value)) throw StateError('Check for updates first');
    final dir=Directory('${(await getTemporaryDirectory()).path}/tv-updates');await dir.create(recursive:true);
    final file=File('${dir.path}/${release.versionCode}.apk');
    final part=File('${file.path}.part');
    final response=await _dio.getUri<ResponseBody>(release.apk,options:Options(responseType:ResponseType.stream,
      headers:{'Accept':'application/vnd.android.package-archive'},validateStatus:(s)=>s==200));
    final stream=response.data?.stream;if(stream==null)throw StateError('Empty download');
    final sink=part.openWrite();var bytes=0;var closed=false;
    try {
      await for(final chunk in stream){bytes+=chunk.length;if(bytes>release.bytes)throw StateError('Unexpected APK size');
        sink.add(chunk);progress(bytes/release.bytes);}
      await sink.flush();await sink.close();closed=true;
      if(bytes!=release.bytes || (await sha256.bind(part.openRead()).first).toString()!=release.checksum) {
        throw StateError('Update integrity check failed');
      }
      if(await file.exists())await file.delete();return await part.rename(file.path);
    } catch(_){if(!closed)await sink.close();if(await part.exists())await part.delete();rethrow;}
  }
  Future<String> install(File file,TvUpdateRelease release) async {
    if(!enabled)throw StateError('Updates disabled for this distribution');
    // Native code independently verifies private path, hash, package, version,
    // minimum SDK and the installed signing certificate before Android opens.
    return await native.invokeMethod<String>('install',{'path':file.path,'sha256':release.checksum,
      'version_code':release.versionCode}) ?? 'unavailable';
  }
}
