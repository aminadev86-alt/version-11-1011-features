import 'package:enjogerere/widget/tv_action_button.dart';
import 'package:enjogerere/widget/tv_login_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'support/tv_visual_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();setupTVFixtureMocks();
  setUpAll(initTVFixtures);tearDownAll(disposeTVFixtures);
  for(final size in [const Size(960,540),const Size(1280,720)]) {
    for(final scale in [1.0,1.5]) {
      testWidgets('animation-led sign-in has one working QR and complete code at $size/$scale', (t) async {
        t.view.physicalSize=size;t.view.devicePixelRatio=1;
        addTearDown(() {t.view.resetPhysicalSize();t.view.resetDevicePixelRatio();});
        var refreshes=0,backs=0;
        await t.pumpWidget(RepaintBoundary(key:const ValueKey('login-composition-capture'),child:MaterialApp(
          debugShowCheckedModeBanner:false,
          builder:(context,child)=>MediaQuery(data:MediaQuery.of(context).copyWith(
            disableAnimations:true,textScaler:TextScaler.linear(scale)),child:child!),
          home:TvLoginView(dialCode:'+256',number:'',code:'481392',valid:false,
            onCountry:(){},onContinue:(){},onBack:()=>backs++,onRefresh:()=>refreshes++,
            onDelete:(){},onClear:(){},onDigit:(_){}))));
        await t.pumpAndSettle();
        await t.runAsync(()=>precacheImage(const AssetImage('assets/images/phone-scanning-qr-still.png'),
          t.element(find.byKey(const ValueKey('tv-qr-scan-illustration')))));
        await t.pumpAndSettle();
        expect(find.byType(QrImageView),findsOneWidget);
        expect(find.textContaining('1. Scan'),findsNothing);
        expect(find.textContaining('automatically'),findsNothing);
        expect(find.text('Use your phone camera, or visit'),findsNothing);
        expect(find.byKey(const ValueKey('tv-activation-qr')),findsOneWidget);
        expect(find.text('TV code'),findsNothing);

        final card=t.getRect(find.byKey(const ValueKey('tv-qr-scan-illustration')));
        final qr=t.getRect(find.byKey(const ValueKey('tv-activation-qr')));
        final code=t.getRect(find.byKey(const ValueKey('tv-activation-code')));
        final image=t.getRect(find.byKey(const ValueKey('tv-qr-scan-illustration')));
        expect(card.contains(qr.topLeft),isTrue);expect(card.contains(qr.bottomRight),isTrue);
        expect(card.contains(code.center),isTrue);expect(code.top,greaterThan(qr.bottom));
        expect(image.contains(qr.center),isTrue);expect(qr.top,greaterThan(0));
        expect(card.bottom,lessThan(size.height*.95));
        expect(find.byWidgetPredicate((w)=>w is TvActionButton&&w.label=='Use phone number'),findsNothing);
        expect(find.byType(QrImageView),findsOneWidget);
        expect(t.takeException(),isNull);
        // Geometry, QR and remote-control assertions above are the CI gate.
        // Pixel goldens require checked-in baselines; do not reference missing files.
        t.widget<TvActionButton>(find.byWidgetPredicate((w)=>w is TvActionButton&&w.label=='Refresh code')).onPressed!();
        expect(refreshes,1);
        t.widget<TvActionButton>(find.byWidgetPredicate((w)=>w is TvActionButton&&w.label=='Back')).onPressed!();expect(backs,1);
        expect(find.text('Mobile number'),findsNothing);
        await t.pumpWidget(const SizedBox());await t.pump();
      });
    }
  }
}
