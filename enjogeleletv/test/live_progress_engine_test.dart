import 'dart:async';
import 'package:enjogerere_playback/enjogerere_playback.dart';
import 'package:flutter_test/flutter_test.dart';
class ProgressDriver implements PlaybackDriver {
  final stream=StreamController<DriverStatus>.broadcast(sync:true);
  @override DriverStatus status=const DriverStatus();
  @override Stream<DriverStatus> get updates=>stream.stream;
  void sample({bool playing=true,bool completed=false,int position=12}) {
    status=DriverStatus(initialized:true,playing:playing,completed:completed,
      position:Duration(seconds:position),duration:const Duration(seconds:100));stream.add(status);
  }
  @override Future<void> initialize(PlaybackSource source,PlayerConfig config)async {sample(playing:false,position:0);}
  @override Future<void> play()async {sample(position:status.position.inSeconds);}
  @override Future<void> pause()async {sample(playing:false,position:status.position.inSeconds);}
  @override Future<void> seek(Duration position)async {sample(position:position.inSeconds);}
  @override Future<void> dispose()async {await stream.close();}
}
void main(){
  test('TV pause and completion save live; navigation disposal adds no save',()async {
    final driver=ProgressDriver();final writes=<int>[];
    final config=PlayerConfig.parse({'schema_version':'1.0','expires_at':'2099-01-01T00:00:00Z',
      'global':<String,Object?>{},'profile':<String,Object?>{},'title':<String,Object?>{},'emergency_disable':false});
    final session=PlaybackSession(primary:()=>driver,config:config,saveOnDispose:false,
      onProgress:(position,_)async {writes.add(position.inSeconds);});
    await session.load(PlaybackSource(Uri.parse('https://fixture.invalid/video.mp4')),position:Duration.zero,play:true);
    driver.sample(position:12);await session.pause();expect(writes,[12]);
    await session.play();driver.sample(position:100,completed:true);await pumpEventQueue();expect(writes,[12,100]);
    driver.sample(position:100,completed:true);await pumpEventQueue();expect(writes,[12,100]);
    await session.dispose();expect(writes,[12,100]);
  });
}
