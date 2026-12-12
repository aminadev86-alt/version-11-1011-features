import 'dart:async';
import 'package:enjogerere/utils/sharedpre.dart';
import 'package:enjogerere/utils/constant.dart';
import 'dart:convert';
import 'package:enjogerere/services/live_progress_sync.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String,dynamic> ack(int ms) => {'persisted':true,'stop_time':ms,
  'user_id':2024,'video_id':361,'episode_id':11803,'is_kids_profile':0};
LiveProgressSync writer(Future<Map<String,dynamic>?> Function(int,bool) send,
  {bool Function()? current}) => LiveProgressSync(userId:'2024',kids:false,
    contentId:361,episodeId:11803,videoType:2,subVideoType:0,
    isCurrent:current ?? ()=>true,send:send);
void main() {
  setUp(()=>SharedPreferences.setMockInitialValues({}));
  test('live progress is local before network acknowledgement; status200 alone cannot confirm it',() async {
    final reply=Completer<Map<String,dynamic>?>();
    final sync=writer((_,__)=>reply.future);
    await sync.capture(const Duration(seconds:12),const Duration(minutes:10));
    final prefs=await SharedPreferences.getInstance();
    expect(prefs.getString('${sync.prefix}stop_time_episode_11803'),'12000');
    expect(jsonDecode(prefs.getString(sync.recordKey)!)['state'],'pending');
    reply.complete(null);await pumpEventQueue();
    expect(jsonDecode(prefs.getString(sync.recordKey)!)['state'],'pending');
  });
  test('ordered requests coalesce newer live positions including a backwards seek',() async {
    final first=Completer<Map<String,dynamic>?>();final sent=<int>[];
    final sync=writer((ms,_)async {sent.add(ms);return sent.length==1?first.future:ack(ms);});
    await sync.capture(const Duration(seconds:30),const Duration(minutes:10));
    await sync.capture(const Duration(seconds:40),const Duration(minutes:10));
    await sync.capture(const Duration(seconds:10),const Duration(minutes:10));
    expect(sent,[30000]);first.complete(ack(30000));await pumpEventQueue();
    expect(sent,[30000,10000]);final prefs=await SharedPreferences.getInstance();
    expect(jsonDecode(prefs.getString(sync.recordKey)!),containsPair('position_ms',10000));
    expect(jsonDecode(prefs.getString(sync.recordKey)!),containsPair('state','synced'));
  });
  test('wrong account acknowledgement remains pending and revoked identity cannot write',() async {
    var current=true;final sync=writer((ms,_)async=>{...ack(ms),'user_id':2119},current:()=>current);
    await sync.capture(const Duration(seconds:5),const Duration(minutes:10));await pumpEventQueue();
    final prefs=await SharedPreferences.getInstance();
    expect(jsonDecode(prefs.getString(sync.recordKey)!)['state'],'pending');
    current=false;await sync.capture(const Duration(seconds:20),const Duration(minutes:10));
    expect(prefs.getString('${sync.prefix}stop_time_episode_11803'),'5000');
  });
  test('completion is captured live as zero resume position and acknowledged without Back',() async {
    final sync=writer((ms,completed)async {expect(completed,true);return ack(ms);});
    await sync.capture(const Duration(seconds:91),const Duration(seconds:100));await pumpEventQueue();
    final prefs=await SharedPreferences.getInstance();
    expect(prefs.getString('${sync.prefix}stop_time_episode_11803'),'0');
    expect(jsonDecode(prefs.getString(sync.recordKey)!)['state'],'synced');
  });
  test('fresh backend progress replaces acknowledged local state but preserves unsent local progress',() async {
    Constant.userID='2024';Constant.userIsKid=false;
    final sync=writer((ms,_)async=>ack(ms));
    await sync.capture(const Duration(seconds:12),const Duration(minutes:10));await pumpEventQueue();
    expect(await SharedPre().reconcileStopTime('stop_time_episode_11803',25000),25000);
    final offline=writer((_,__)async=>null);
    await offline.capture(const Duration(seconds:7),const Duration(minutes:10));await pumpEventQueue();
    expect(await SharedPre().reconcileStopTime('stop_time_episode_11803',25000),7000);
    Constant.userIsKid=true;
    expect(await SharedPre().read('stop_time_episode_11803'),null);
  });

  test('an episode transition cannot send a newer request ahead of an older in-flight live save',() async {
    final first=Completer<Map<String,dynamic>?>();final second=Completer<Map<String,dynamic>?>();final sent=<int>[];
    final old=writer((ms,_)async {sent.add(ms);return first.future;});
    final next=writer((ms,_)async {sent.add(ms);return second.future;});
    await old.capture(const Duration(seconds:10),const Duration(minutes:10));
    await next.capture(const Duration(seconds:20),const Duration(minutes:10));
    await pumpEventQueue();expect(sent,[10000]);
    first.complete(ack(10000));await pumpEventQueue();expect(sent,[10000,20000]);
    final prefs=await SharedPreferences.getInstance();
    expect(jsonDecode(prefs.getString(next.recordKey)!)['state'],'pending');
    expect(prefs.getBool('${next.prefix}stop_time_episode_11803.pending'),true);
    second.complete(ack(20000));await pumpEventQueue();
    expect(jsonDecode(prefs.getString(next.recordKey)!)['position_ms'],20000);
    expect(jsonDecode(prefs.getString(next.recordKey)!)['state'],'synced');
  });

}
