import 'package:enjogerere/widget/tv_watching_progress.dart';
import 'package:flutter_test/flutter_test.dart';
void main(){test('viewing progress handles catalogue milliseconds and invalid values',(){expect(tvWatchingProgress(900000,1800000),.5);expect(tvWatchingProgress(2000,1000),1);expect(tvWatchingProgress(-1,1000),0);expect(tvWatchingProgress(10,0),0);expect(tvWatchingProgress(null,null),0);});}
