import '../model/poster_presentation.dart';
import 'package:enjogerere/utils/tv_preview_preferences.dart';
import 'package:enjogerere/luna/client.dart';
import 'dart:convert';

import 'package:enjogerere/model/countrymodel.dart';
import 'package:enjogerere/model/generalsettingmodel.dart';
import 'package:enjogerere/model/loginregistermodel.dart';
import 'package:enjogerere/model/pagesmodel.dart';
import 'package:enjogerere/model/successmodel.dart';
import 'package:enjogerere/model/tvcodemodel.dart';
import 'package:enjogerere/utils/constant.dart';
import 'package:enjogerere/utils/sharedpre.dart';
import 'package:enjogerere/webservice/apiservices.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';

class GeneralProvider extends ChangeNotifier {
  GeneralSettingModel generalSettingModel = GeneralSettingModel();
  PagesModel pagesModel = PagesModel();
  LoginRegisterModel loginGmailModel = LoginRegisterModel();
  LoginRegisterModel loginOTPModel = LoginRegisterModel();
  TvCodeModel tvCodeModel = TvCodeModel();
  List<CountryModel> countries = <CountryModel>[];
  bool loading = false;
  CountryModel selectedCountry = CountryModel();

  SharedPre sharedPre = SharedPre();
  int currentIndex = -1;
  int currentDIndex = 0;
  int currentOTPIndex = 0;

  Future<void> getGeneralsetting() async {
    loading = true;
    generalSettingModel = await ApiService().genaralSetting();
    debugPrint("genaral_setting status :==> ${generalSettingModel.status}");
    final preview = generalSettingModel.result
        ?.where((item) => item.key == 'tv_preview_autoplay')
        .firstOrNull;
    TvPreviewPreferences.instance.setRemoteAllowed(preview?.value != '0');
    loading = false;
    debugPrint('generalSettingData status ==> ${generalSettingModel.status}');
    if (generalSettingModel.status == 200) {
        final presentation = generalSettingModel.result
            ?.where((item) => item.key == 'poster_presentation_v1').firstOrNull;
        PosterPresentation.configure(presentation?.value);

      if (generalSettingModel.result != null) {
        for (var i = 0; i < (generalSettingModel.result?.length ?? 0); i++) {
          await sharedPre.save(
            generalSettingModel.result?[i].key.toString() ?? "",
            generalSettingModel.result?[i].value.toString() ?? "",
          );
          debugPrint(
              '${generalSettingModel.result?[i].key.toString()} ==> ${generalSettingModel.result?[i].value.toString()}');
        }
      }
      pushNotification();
    }
    if (Constant.userID == null) {
      SharedPre sharedPref = SharedPre();
      Constant.userIsKid = false;
      await sharedPref.save("userIsKid", "0");
    }
  }

  Future<void> pushNotification() async {
    if (LunaClient.testBuild) return;
    SharedPre sharePref = SharedPre();
    Constant.oneSignalAppId = await sharePref.read(Constant.oneSignalAppIdKey);

    debugPrint("OneSignal App ID: ${Constant.oneSignalAppId}");

    if (!kIsWeb) {
      OneSignal.Debug.setLogLevel(OSLogLevel.verbose);

      // Initialize
      OneSignal.initialize(Constant.oneSignalAppId ?? "");

      // Ask permission (true = show popup)
      OneSignal.Notifications.requestPermission(true);

      // Listen for permission state
      OneSignal.Notifications.addPermissionObserver((state) {
        debugPrint("🔔 Notification Permission Changed: $state");
      });

      // Listen for token updates
      OneSignal.User.pushSubscription.addObserver((state) {
        debugPrint(
            "📌 Subscription State Changed: ${state.current.jsonRepresentation()}");

        debugPrint("🔥 OneSignal Device Token Updated: $state.current.id");

        // Update backend
      });

      // Foreground Notification Display
      OneSignal.Notifications.addForegroundWillDisplayListener((event) {
        debugPrint("📩 Notification Received in Foreground");
        event.preventDefault();
        event.notification.display();
      });
    }
  }

  Future<void> getPages() async {
    loading = true;
    pagesModel = await ApiService().getPages();
    debugPrint("getPages status :==> ${pagesModel.status}");
    loading = false;
    if (pagesModel.status == 200) {
      if (pagesModel.result != null) {
        for (var i = 0; i < (pagesModel.result?.length ?? 0); i++) {
          await sharedPre.save(
            pagesModel.result?[i].pageName.toString() ?? "",
            pagesModel.result?[i].url.toString() ?? "",
          );
          debugPrint(
              '${pagesModel.result?[i].pageName.toString()} ==> ${pagesModel.result?[i].url.toString()}');
        }
      }
    }
  }

  Future<void> loginWithSocial(
      dynamic email, name, type, deviceType, deviceToken) async {
    debugPrint("loginWithSocial email :==> $email");
    debugPrint("loginWithSocial name :==> $name");
    debugPrint("loginWithSocial type :==> $type");

    loading = true;
    loginGmailModel = await ApiService()
        .loginWithSocial(email, name, type, deviceType, deviceToken);
    if (loginGmailModel.status == 200) {
      SharedPre sharedPref = SharedPre();
      Constant.userIsKid = false;
      await sharedPref.save("userIsKid", "0");
      Constant.userID = loginGmailModel.result![0].id.toString();
    }
    debugPrint("login status :==> ${loginGmailModel.status}");
    debugPrint("login message :==> ${loginGmailModel.message}");
    loading = false;
    notifyListeners();
  }

  Future<void> loginWithOTP(dynamic mobile, deviceType, deviceToken) async {

    loading = true;
    loginOTPModel =
        await ApiService().loginWithOTP(mobile, deviceType, deviceToken);
    if (loginOTPModel.status == 200) {
      SharedPre sharedPref = SharedPre();
      Constant.userIsKid = false;
      await sharedPref.save("userIsKid", "0");
      Constant.userID = loginOTPModel.result![0].id.toString();
    }
    debugPrint("login status :==> ${loginOTPModel.status}");
    debugPrint("login message :==> ${loginOTPModel.message}");
    loading = false;
    notifyListeners();
  }

  /* Server-side Phone OTP (for Play Store review bypass) */
  Future<SuccessModel> sendPhoneOTP(dynamic mobile) async {
    loading = true;
    SuccessModel result = await ApiService().sendPhoneOTP(mobile);
    debugPrint("sendPhoneOTP status :==> ${result.status}");
    loading = false;
    notifyListeners();
    return result;
  }

  Future<void> verifyPhoneOTP(dynamic mobile, dynamic otp, deviceType) async {
    loading = true;
    loginOTPModel = await ApiService().verifyPhoneOTP(mobile, otp, deviceType);
    if (loginOTPModel.status == 200) {
      SharedPre sharedPref = SharedPre();
      Constant.userIsKid = false;
      await sharedPref.save("userIsKid", "0");
      Constant.userID = loginOTPModel.result![0].id.toString();
    }
    debugPrint("verifyPhoneOTP status :==> ${loginOTPModel.status}");
    debugPrint("verifyPhoneOTP message :==> ${loginOTPModel.message}");
    loading = false;
    notifyListeners();
  }

  Future<void> getTVLoginCode(dynamic deviceToken) async {
    debugPrint("getTVLoginCode deviceToken :==> $deviceToken");
    loading = true;
    tvCodeModel = await ApiService().tvLoginCode(deviceToken);
    if (tvCodeModel.status == 200) {
      SharedPre sharedPref = SharedPre();
      Constant.userIsKid = false;
      // Constant.userID = tvCodeModel.result![0].id.toString();

      await sharedPref.save("userIsKid", "0");
    }

    debugPrint("getTVLoginCode status :===> ${tvCodeModel.status}");
    debugPrint("getTVLoginCode message :==> ${tvCodeModel.message}");
    loading = false;
    notifyListeners();
  }

  Future<void> registerTvMac(dynamic deviceToken, String macId) async {
    debugPrint("registerTvMac deviceToken :==> $deviceToken, macId: $macId");
    loading = true;
    tvCodeModel = await ApiService().tvLoginCode(deviceToken, macId: macId);
    loading = false;
    notifyListeners();
  }

  Future<Map<String, dynamic>> checkTvMacStatus(String macId) async {
    final result = await ApiService().checkTvLogin(macId);
    return result;
  }

  Future<void> loadCountries() async {
    loading = true;
    notifyListeners();
    final data = await rootBundle.loadString('assets/json/country.json');
    final List list = json.decode(data);

    countries = list.map((e) => CountryModel.fromJson(e)).toList();
    selectedCountry = countries.first; // Default +91
    loading = false;
    notifyListeners();
  }

  Future<void> logoutResponse(dynamic deviceToken) async {
    debugPrint("getTVLoginCode deviceToken :==> $deviceToken");
    loading = true;
    final res = await ApiService().logoutResponse(deviceToken);
    if (res.status == 200) {}

    debugPrint("getTVLoginCode status :===> ${tvCodeModel.status}");
    debugPrint("getTVLoginCode message :==> ${tvCodeModel.message}");
    loading = false;
    notifyListeners();
  }

  void setCurrentDIndex(int index) {
    currentDIndex = index;
    notifyListeners();
  }

  void setCurrentIndex(int index) {
    currentIndex = index;
    notifyListeners();
  }

  void setSelectedCountry(CountryModel country) {
    selectedCountry = country;
    notifyListeners();
  }

  void setCurrentOTPIndex(int index) {
    currentOTPIndex = index;
    notifyListeners();
  }
}
