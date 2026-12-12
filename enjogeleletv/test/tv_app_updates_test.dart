import 'package:enjogerere/services/tv_app_updates.dart';
import 'package:flutter_test/flutter_test.dart';
void main(){
  final feed=Uri.parse('https://roman.enjogerere.com/tv-updates/tvpreview.json');
  Map<String,dynamic> metadata()=>{'schema_version':1,'channel':'tvpreview','package':'com.enjogerere.app.tvpreview',
    'version_code':1200,'version_name':'1.0.3','bytes':70000000,'min_sdk':24,
    'sha256':'a'*64,'source_commit':'b'*40,'apk_url':'https://roman.enjogerere.com/tv-updates/tvpreview/1200.apk'};
  TvUpdateRelease parse(Map<String,dynamic> v)=>TvUpdateRelease.parse(v,
    packageName:'com.enjogerere.app.tvpreview',feed:feed,currentVersion:1008,sdk:30);
  test('only a newer package/channel-compatible verified artifact is offered',(){
    expect(parse(metadata()).versionCode,1200);
    for(final patch in [<String,dynamic>{'package':'com.enjogerere.app'},
      {'version_code':1008},{'channel':'production'},{'min_sdk':31},{'sha256':'bad'},{'bytes':999999999},
      {'apk_url':'https://example.com/1200.apk'},{'apk_url':'http://roman.enjogerere.com/tv-updates/tvpreview/1200.apk'},
      {'apk_url':'https://roman.enjogerere.com/elsewhere/1200.apk'}]){
      expect(()=>parse({...metadata(),...patch}),throwsFormatException);
    }
  });
}
