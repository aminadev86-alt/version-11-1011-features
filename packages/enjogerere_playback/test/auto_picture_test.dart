import 'package:flutter_test/flutter_test.dart';
import '../lib/src/picture_preferences.dart';
import '../lib/src/scaling.dart';
void main() {
  test('Auto scales a smaller 16:9 source to the actual TV viewport', () {
    final g=VideoGeometry.compute(viewportWidth:1920,viewportHeight:1080,
      sourceWidth:1280,sourceHeight:720,mode:'auto');
    expect(g.width,1920);expect(g.height,1080);
  });
  test('legacy original preference migrates to Auto; new explicit Original remains', () {
    const fallback=PicturePreferences();
    expect(PicturePreferences.restore('{"mode":"original"}',fallback,migrateLegacyOriginal:true).mode,'auto');
    expect(PicturePreferences.restore('{"mode":"original"}',fallback).mode,'original');
    expect(PicturePreferences.restore(const PicturePreferences(mode:'original').encode(),fallback).mode,'original');
  });
  test('Auto preserves the complete cinematic frame without stretching', () {
    final g=VideoGeometry.compute(viewportWidth:1920,viewportHeight:1080,
      sourceWidth:1920,sourceHeight:800,mode:'auto');
    expect(g.width,1920);expect(g.height,800);
  });
}
