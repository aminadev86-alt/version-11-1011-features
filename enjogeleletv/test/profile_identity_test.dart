import 'dart:async';
import 'package:enjogerere/model/profilemodel.dart';
import 'package:enjogerere/provider/profileprovider.dart';
import 'package:enjogerere/utils/constant.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {SharedPreferences.setMockInitialValues({});Constant.userID='2024';});
  tearDown(() {Constant.userID=null;});
  test('a response for another user cannot supply the displayed name', () async {
    final p=ProfileProvider(fetchProfile:()async=>ProfileModel(status:200,result:[Result(id:999,fullName:'Wrong identity')]));
    await p.getProfile();expect(p.profileModel.result,isNull);expect(p.loading,isFalse);p.dispose();
  });
  test('late response after account change cannot resurrect the former name', () async {
    final pending=Completer<ProfileModel>();final p=ProfileProvider(fetchProfile:()=>pending.future);
    final request=p.getProfile();Constant.userID='1465';
    pending.complete(ProfileModel(status:200,result:[Result(id:2024,fullName:'Former name')]));
    await request;expect(p.profileModel.result,isNull);p.dispose();
  });
  test('matching refreshed profile updates the cached display label', () async {
    final p=ProfileProvider(fetchProfile:()async=>ProfileModel(status:200,result:[Result(id:2024,fullName:'Play Reviewer')]));
    await p.getProfile();expect(p.profileModel.result!.single.fullName,'Play Reviewer');
    expect((await SharedPreferences.getInstance()).getString('username'),'Play Reviewer');p.dispose();
  });
}
