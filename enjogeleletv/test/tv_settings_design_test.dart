import 'package:flutter/services.dart';
import 'package:enjogerere/widget/tv_dialog.dart';
import 'package:enjogerere/pages/settings.dart';
import 'package:enjogerere/provider/profileprovider.dart';
import 'package:enjogerere/provider/homeprovider.dart';
import 'package:enjogerere/provider/generalprovider.dart';
import 'package:enjogerere/model/profilemodel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sidebarx/sidebarx.dart';
import 'support/tv_visual_fixture.dart';
class DesignProfile extends ProfileProvider {
  DesignProfile(){profileModel=ProfileModel.fromJson({'status':200,'result':[{'id':42,'full_name':'Amina','mobile_number':'+256 770 123 456','image':''}]});}
  @override Future<void> getProfile()async{}
}
void main(){
  TestWidgetsFlutterBinding.ensureInitialized();setupTVFixtureMocks();
  setUpAll(initTVFixtures);tearDownAll(disposeTVFixtures);
  testWidgets('profile settings use a simple VJ tag switch and compact sign out',(t)async{
    t.view.physicalSize=const Size(1280,720);t.view.devicePixelRatio=1;
    addTearDown((){t.view.resetPhysicalSize();t.view.resetDevicePixelRatio();});
    final profile=DesignProfile(),home=FixtureHome(),general=FixtureGeneral(),controller=SidebarXController(selectedIndex:0);
    await t.pumpWidget(MultiProvider(providers:[ChangeNotifierProvider<ProfileProvider>.value(value:profile),
      ChangeNotifierProvider<HomeProvider>.value(value:home),ChangeNotifierProvider<GeneralProvider>.value(value:general)],
      child:MaterialApp(debugShowCheckedModeBanner:false,home:RepaintBoundary(key:const ValueKey('settings-capture'),child:Settings(controller:controller)))));
    await t.pumpAndSettle();expect(find.byType(Switch),findsOneWidget);
    expect(find.text('Show VJ tags'),findsOneWidget);expect(find.text('Autoplay previews'),findsNothing);expect(find.text('Check for updates'),findsNothing);expect(find.text('Sign out'),findsOneWidget);
    expect(t.widget<Text>(find.text('Sign out')).style!.color,Colors.white);
    expect(find.text('Clear cache').hitTestable(),findsOneWidget);
    expect(find.text('Sign out').hitTestable(),findsOneWidget);
    expect(find.text('APP UPDATES'),findsNothing);
    expect(find.text('DEVICE AND SUPPORT'),findsNothing);
    expect(find.text('Preview on this TV'),findsNothing);
    await expectLater(find.byKey(const ValueKey('settings-capture')),matchesGoldenFile('visual_evidence/compact-profile-settings-1280x720.png'));
    expect(t.takeException(),isNull);await t.pumpWidget(const SizedBox());await t.pump();profile.dispose();home.dispose();general.dispose();controller.dispose();
  });
  testWidgets('clear cache runs directly and preserves remote Settings focus',(t)async{
    t.view.physicalSize=const Size(960,540);t.view.devicePixelRatio=1;
    addTearDown((){t.view.resetPhysicalSize();t.view.resetDevicePixelRatio();});
    final profile=DesignProfile(),home=FixtureHome(),general=FixtureGeneral(),controller=SidebarXController(selectedIndex:0);
    var clears=0;
    await t.pumpWidget(MultiProvider(providers:[ChangeNotifierProvider<ProfileProvider>.value(value:profile),
      ChangeNotifierProvider<HomeProvider>.value(value:home),ChangeNotifierProvider<GeneralProvider>.value(value:general)],
      child:MaterialApp(home:Settings(controller:controller,clearArtworkCache:() async {clears++;}))));
    await t.pumpAndSettle();
    await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);await t.pumpAndSettle();
    await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);await t.pumpAndSettle();
    expect(profile.settingFocusedIndex,1);
    await t.sendKeyEvent(LogicalKeyboardKey.enter);await t.pumpAndSettle();
    expect(clears,1);
    expect(find.byType(TvDialogShell),findsNothing);expect(find.byType(AlertDialog),findsNothing);
    expect(find.text('Cache cleared'),findsOneWidget);
    expect(profile.settingFocusedIndex,1);
    await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);await t.pumpAndSettle();
    expect(profile.settingFocusedIndex,2);expect(t.takeException(),isNull);
    await t.pumpWidget(const SizedBox());await t.pump();profile.dispose();home.dispose();general.dispose();controller.dispose();
  });
  testWidgets('remote Back exits edit mode and then returns from Settings to Home',(t)async{
    final profile=DesignProfile(),home=FixtureHome(),general=FixtureGeneral(),controller=SidebarXController(selectedIndex:3);
    home.homePageIndex=0;
    await t.pumpWidget(MultiProvider(providers:[ChangeNotifierProvider<ProfileProvider>.value(value:profile),ChangeNotifierProvider<HomeProvider>.value(value:home),ChangeNotifierProvider<GeneralProvider>.value(value:general)],child:MaterialApp(home:Settings(controller:controller))));
    await t.pumpAndSettle();
    await t.sendKeyEvent(LogicalKeyboardKey.enter);await t.pumpAndSettle();expect(profile.editProfile,1);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);await t.pumpAndSettle();expect(profile.editProfile,0);expect(controller.selectedIndex,3);
    await t.sendKeyEvent(LogicalKeyboardKey.goBack,physicalKey:PhysicalKeyboardKey.escape);await t.pumpAndSettle();expect(controller.selectedIndex,0);expect(home.isSidebarExpanded,1);
    expect(t.takeException(),isNull);await t.pumpWidget(const SizedBox());profile.dispose();home.dispose();general.dispose();controller.dispose();
  });

}
