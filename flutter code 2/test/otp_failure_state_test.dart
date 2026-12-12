import 'package:flutter_test/flutter_test.dart';
import 'package:enjogerere/model/loginregistermodel.dart' as login;
import 'package:enjogerere/model/successmodel.dart';
import 'package:enjogerere/provider/generalprovider.dart';
import 'package:enjogerere/webservice/apiservices.dart';

class OtpApi extends ApiService {
  bool fail = false;
  login.LoginRegisterModel verification =
      login.LoginRegisterModel(status: 200, result: [login.Result(id: 42)]);

  @override
  Future<SuccessModel> sendEmailOTP(dynamic email) async {
    if (fail) throw const FormatException('invalid response');
    return SuccessModel(status: 200);
  }

  @override
  Future<login.LoginRegisterModel> verifyEmailOTP(
      dynamic email, otp, deviceName, deviceType, deviceToken) async {
    if (fail) throw const FormatException('invalid response');
    return verification;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('failed send clears earlier success and releases loading', () async {
    final api = OtpApi();
    final provider = GeneralProvider(apiService: api);
    addTearDown(provider.dispose);
    await provider.sendEmailOTP('test@example.com');
    expect(provider.successModel.status, 200);
    api.fail = true;
    await provider.sendEmailOTP('test@example.com');
    expect(provider.successModel.status, 503);
    expect(provider.loading, isFalse);
  });

  test('failed verification cannot reuse an earlier authenticated user', () async {
    final api = OtpApi();
    final provider = GeneralProvider(apiService: api);
    addTearDown(provider.dispose);
    await provider.verifyEmailOTP('test@example.com', '1234', 'test', '1', '');
    expect(provider.loginEmailOTPModel.status, 200);
    api.fail = true;
    await provider.verifyEmailOTP('test@example.com', '1234', 'test', '1', '');
    expect(provider.loginEmailOTPModel.status, 503);
    expect(provider.loginEmailOTPModel.result, isNull);
    expect(provider.loading, isFalse);
  });

  test('successful HTTP payload without a valid user cannot sign in', () async {
    final api = OtpApi();
    final provider = GeneralProvider(apiService: api);
    addTearDown(provider.dispose);
    for (final results in <List<login.Result>>[[], [login.Result()], [login.Result(id: 0)]]) {
      api.verification = login.LoginRegisterModel(status: 200, result: results);
      await provider.verifyEmailOTP('test@example.com', '1234', 'test', '1', '');
      expect(provider.loginEmailOTPModel.status, 502);
      expect(provider.loading, isFalse);
    }
  });
}
