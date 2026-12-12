import 'dart:async';
import '../lib/src/coalesced_seek.dart';

void check(bool value, String message) { if (!value) throw StateError(message); }

Future<void> main() async {
  final targets = <Duration>[];
  final first = Completer<void>();
  var active = 0, peak = 0;
  final seeker = CoalescedSeek((target) async {
    active++; if (active > peak) peak = active;
    targets.add(target);
    if (targets.length == 1) await first.future;
    active--;
  });
  const position = Duration(seconds:100);
  const duration = Duration(seconds:200);
  for (var i=0;i<5;i++) seeker.preview(const Duration(seconds:-10),position,duration);
  check(targets.isEmpty, 'Holding remote must not start native seeks');
  check(seeker.target == const Duration(seconds:50), 'Targets must accumulate from preview, not stale native position');
  final released = seeker.commit();
  check(targets.length == 1 && targets.single == const Duration(seconds:50), 'Release performs one seek');
  seeker.preview(const Duration(seconds:-10),position,duration);
  final next = seeker.commit();
  seeker.preview(const Duration(seconds:-10),position,duration);
  seeker.commit();
  check(targets.length == 1, 'No overlapping native seek while first is in flight');
  first.complete(); await released; await next;
  check(peak == 1 && targets.length == 2 && targets.last == const Duration(seconds:30), 'Rapid follow-up inputs coalesce to latest target');
  seeker.preview(const Duration(seconds:-1000),position,duration);
  check(seeker.target == Duration.zero, 'Rewind clamps to start');
  seeker.cancel(); await seeker.commit();
  check(targets.length == 2, 'Cancel/dispose must not seek');
  seeker.preview(const Duration(seconds:1000),position,duration);
  check(seeker.target == duration, 'Forward seek clamps to duration');
  seeker.dispose(); await seeker.commit();
  check(targets.length == 2, 'Disposed screen cannot perform a delayed seek');
  final pending=Completer<void>(), dragged=<Duration>[];
  final pointer=CoalescedSeek((target)async{dragged.add(target);if(dragged.length==1)await pending.future;});
  pointer.previewTo(const Duration(seconds:50),duration);final initialDrag=pointer.commit();
  check(pointer.visualTarget==const Duration(seconds:50),'Visual target remains during native acknowledgement');
  pointer.previewTo(const Duration(seconds:150),duration);
  check(pointer.visualTarget==const Duration(seconds:150),'Pointer preview is absolute while a native seek is pending');
  final queuedDrag=pointer.commit();
  check(dragged.length==1,'Pointer dragging does not overlap native seeks');
  pending.complete();await initialDrag;await queuedDrag;
  check(dragged.last==const Duration(seconds:150),'Latest absolute pointer target commits without stale-position accumulation');
  check(pointer.visualTarget==null,'Acknowledged seek releases the provisional visual target');pointer.dispose();
  print('PASS: hold/release, accumulation, serialization, latest-target coalescing, bounds and cancellation');
}

