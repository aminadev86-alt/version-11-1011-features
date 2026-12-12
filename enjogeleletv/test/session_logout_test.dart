import 'package:enjogerere/utils/constant.dart';
import 'package:enjogerere/utils/utils.dart';
import 'package:enjogerere/utils/session_logout.dart';
import 'package:enjogerere/utils/sharedpre.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  var secureDeleted = false;
  setUp(() {
    secureDeleted = false;
    SharedPreferences.setMockInitialValues({
      'userid': '7', 'useremail': 'test@example.invalid', 'theme': 'dark',
    });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
      (call) async { if (call.method == 'delete') secureDeleted = true; return null; },
    );
  });
  test('local logout invalidates identity, clears credentials and retains device preferences', () async {
    Constant.userID = '7';
    final clearing = SessionLogout.clear();
    expect(Constant.userID, isNull);
    await clearing;
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('userid'), isNull);
    expect(prefs.getString('useremail'), isNull);
    expect(prefs.getBool('auth.signed_out'), isTrue);
    expect(prefs.getString('theme'), 'dark');
    expect(secureDeleted, isTrue);
  });
  test('signed-out marker blocks stale persisted identity', () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('auth.signed_out', true);
    expect(await SharedPre().read('userid'), isNull);
    expect(prefs.getString('userid'), '7');
  });
  test('stale profile refresh cannot reopen a signed-out account; verified login can', () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('auth.signed_out', true);
    Constant.userID = null;
    Future<void> save({bool login = false}) => Utils.saveUserCreds(
      authenticatedLogin: login, userID: '8', userName: 'Test',
      userEmail: 'test@example.invalid', userMobile: '', userImage: '',
      userPremium: '0', userType: '1',
    );
    await save();
    expect(Constant.userID, isNull);
    expect(prefs.getBool('auth.signed_out'), isTrue);
    await save(login: true);
    expect(Constant.userID, '8');
    expect(prefs.getBool('auth.signed_out'), isNull);
  });

}
