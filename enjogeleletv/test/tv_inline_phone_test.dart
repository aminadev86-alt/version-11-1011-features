import 'package:enjogerere/widget/tv_login_view.dart';
import 'package:enjogerere/widget/tv_action_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support/tv_visual_fixture.dart';
void main(){
 TestWidgetsFlutterBinding.ensureInitialized();setupTVFixtureMocks();setUpAll(initTVFixtures);tearDownAll(disposeTVFixtures);
 testWidgets('phone-number activation stays unavailable in website-only release',(t)async{
  t.view.physicalSize=const Size(960,540);t.view.devicePixelRatio=1;addTearDown((){t.view.resetPhysicalSize();t.view.resetDevicePixelRatio();});
  var otpStage=false,number='',otp='',verifies=0;
  late StateSetter update;
  await t.pumpWidget(MaterialApp(home:StatefulBuilder(builder:(context,setState){update=setState;return TvLoginView(dialCode:'+256',number:number,code:'481392',valid:number.length==3,
   otpStage:otpStage,otp:otp,onCountry:(){},onRefresh:(){},onBack:(){},onContinue:()=>setState(()=>otpStage=true),onDelete:(){},onClear:(){},onDigit:(d)=>setState(()=>number+=d),
   onOtpDigit:(d)=>setState(()=>otp+=d),onOtpDelete:(){},onOtpClear:(){},onVerify:()=>verifies++,onEditNumber:()=>setState(()=>otpStage=false));})));
  await t.pumpAndSettle();
  void activate(String label)=>t.widget<TvActionButton>(find.byWidgetPredicate((w)=>w is TvActionButton&&w.label==label)).onPressed!();
  expect(find.byWidgetPredicate((w)=>w is TvActionButton&&w.label=='Use phone number'),findsNothing);
  expect(find.text('Mobile number'),findsNothing);
  expect(find.byKey(const ValueKey('tv-activation-qr')),findsOneWidget);
  expect(t.takeException(),isNull);
 });
}
