import 'package:enjogerere/model/profilemodel.dart';
import 'package:enjogerere/model/successmodel.dart';
import 'package:enjogerere/provider/homeprovider.dart';
import 'package:enjogerere/provider/sectiondataprovider.dart';
import 'package:enjogerere/utils/constant.dart';
import 'package:enjogerere/utils/sharedpre.dart';
import 'package:enjogerere/utils/utils.dart';
import 'package:enjogerere/webservice/apiservices.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:sidebarx/sidebarx.dart';

class ProfileProvider extends ChangeNotifier {
  final Future<ProfileModel> Function() _fetchProfile;
  int _profileGeneration = 0;
  ProfileProvider({Future<ProfileModel> Function()? fetchProfile})
      : _fetchProfile = fetchProfile ?? (() => ApiService().profile());
  ProfileModel profileModel = ProfileModel();
  SuccessModel successNameModel = SuccessModel();
  SuccessModel uploadImgModel = SuccessModel();
  SuccessModel successKidsModeModel = SuccessModel();
  SuccessModel successCheckPassModel = SuccessModel();

  bool loading = false;
  int editProfile = 0;
  String editName = "";
  bool isUpperCase = true;
  int profileFocusIndex = 0;
  int settingFocusedIndex = -1;
  int keyboardFocusIndex = 0;
  int keyboardRow = 0;
  int keyboardCol = 0;
  bool pageFocus = false;
  bool settingPageFocus = false;
  int parentControlStatus = 0;
  String parentControlPassword = "";

  void setKeyboardPosition(int row, int col) {
    if (keyboardRow == row && keyboardCol == col) return;
    keyboardRow = row;
    keyboardCol = col;
    notifyListeners();
  }

  void toggleCase() {
    isUpperCase = !isUpperCase;
    notifyListeners();
  }

  void addChar(String char) {
    editName += char;
    notifyListeners();
  }

  void backspace() {
    if (editName.isNotEmpty) {
      editName = editName.substring(0, editName.length - 1);
      notifyListeners();
    }
  }

  void clearText() {
    editName = "";
    notifyListeners();
  }

  void enableEditProfile(String currentName) {
    editProfile = 1;
    editName = currentName;
    notifyListeners();
  }

  void disableEditProfile() {
    editProfile = 0;
    editName = "";
    notifyListeners();
  }

  @override
  void dispose() { _profileGeneration++; super.dispose(); }

  Future<void> getProfile() async {
    final generation = ++_profileGeneration;
    final identity = Constant.userID;
    profileModel = ProfileModel();
    loading = true;
    notifyListeners();
    try {
      if (identity == null || identity.isEmpty) return;
      final response = await _fetchProfile();
      if (generation != _profileGeneration || Constant.userID != identity) return;
      final rows = response.result;
      if (response.status != 200 || rows == null || rows.isEmpty ||
          rows.first.id?.toString() != identity) return;
      profileModel = response;
      final user = rows.first;
      await Utils.saveUserCreds(
        userID: identity, userName: user.fullName ?? '',
        userEmail: user.email ?? '', userMobile: user.mobileNumber ?? '',
        userImage: user.image ?? '', userPremium: user.isBuy?.toString() ?? '',
        userType: user.type?.toString() ?? '',
      );
      if (generation != _profileGeneration || Constant.userID != identity) return;
      await SharedPre().save('parentControlStatus', '${user.parentControlStatus ?? 0}');
      parentControlStatus = user.parentControlStatus ?? 0;
      parentControlPassword = user.parentControlPassword ?? '';
    } catch (_) {
      // Keep an empty profile rather than displaying stale identity on failure.
    } finally {
      if (generation == _profileGeneration) {
        loading = false;
        notifyListeners();
      }
    }
  }

  Future<String> getAppVersion() async {
    final info = await PackageInfo.fromPlatform();
    return info.version; // e.g. "1.0.3"
  }

  Future<void> getUpdateProfile(dynamic key, value) async {
    debugPrint("getUpdateProfile userID :==> ${Constant.userID}");
    debugPrint("getUpdateProfile value :==> $value");
    debugPrint("getUpdateProfile key :==> $key");

    loading = true;
    notifyListeners();
    successNameModel = await ApiService().updateProfile(key, value);
    if (successNameModel.status == 200) {
      setEditProfile(0);
      getProfile();
      Utils.showToast(successNameModel.message ?? "");
    }
    debugPrint("update_profile status :==> ${successNameModel.status}");
    debugPrint("update_profile message :==> ${successNameModel.message}");
    loading = false;
    notifyListeners();
  }

  Future<void> getImageUpload(dynamic profileImg) async {
    debugPrint("getImageUpload userID :==> ${Constant.userID}");
    debugPrint("getImageUpload profileImg :==> ${profileImg.toString()}");
    loading = true;
    uploadImgModel = await ApiService().imageUpload(profileImg);
    debugPrint("image_upload status :==> ${uploadImgModel.status}");
    debugPrint("image_upload message :==> ${uploadImgModel.message}");
    loading = false;
    notifyListeners();
  }

  Future<bool> updateKidsMode(
      BuildContext context, String flag, SidebarXController controller) async {
    debugPrint("updateKidsMode userID => ${Constant.userID}");
    debugPrint("updateKidsMode flag => $flag");

    loading = true;
    notifyListeners();

    try {
      SharedPre sharedPref = SharedPre();
      HomeProvider homeProvider =
          Provider.of<HomeProvider>(context, listen: false);
      SectionDataProvider sectionDataProvider =
          Provider.of<SectionDataProvider>(context, listen: false);

      successKidsModeModel = await ApiService().addRemoveKidsMode(flag);

      if (successKidsModeModel.status == 200) {
        // ✅ Save locally
        await sharedPref.save("userIsKid", flag);

        Constant.userIsKid = flag == "1";

        profileFocusIndex = flag == "1" ? 1 : 0;

        loading = false;
        notifyListeners();

        homeProvider.setSelectedTab(3);
        homeProvider.clearLoadedData();
        sectionDataProvider.clearLoadedData();
        homeProvider.setFocusedSectionIndex(3);
        controller.selectIndex(0);
        // ignore: use_build_context_synchronously
        Navigator.pushNamedAndRemoveUntil(context, '/', (route) => false);

        return true; // ✅ SUCCESS
      }
    } catch (e) {
      debugPrint("updateKidsMode error => $e");
    }

    loading = false;
    notifyListeners();
    return false; // ❌ FAILED
  }

  Future<bool> update(
      BuildContext context, String flag, SidebarXController controller) async {
    debugPrint("updateKidsMode userID => ${Constant.userID}");
    debugPrint("updateKidsMode flag => $flag");

    loading = true;
    notifyListeners();

    try {
      SharedPre sharedPref = SharedPre();
      HomeProvider homeProvider =
          Provider.of<HomeProvider>(context, listen: false);
      SectionDataProvider sectionDataProvider =
          Provider.of<SectionDataProvider>(context, listen: false);

      successKidsModeModel = await ApiService().addRemoveKidsMode(flag);

      if (successKidsModeModel.status == 200) {
        // ✅ Save locally
        await sharedPref.save("userIsKid", flag);

        Constant.userIsKid = flag == "1";

        profileFocusIndex = flag == "1" ? 1 : 0;

        loading = false;
        notifyListeners();

        homeProvider.setSelectedTab(3);
        homeProvider.clearLoadedData();
        sectionDataProvider.clearLoadedData();
        homeProvider.setFocusedSectionIndex(3);
        controller.selectIndex(0);
        // ignore: use_build_context_synchronously
        Navigator.pushNamedAndRemoveUntil(context, '/', (route) => false);

        return true; // ✅ SUCCESS
      }
    } catch (e) {
      debugPrint("updateKidsMode error => $e");
    }

    loading = false;
    notifyListeners();
    return false; // ❌ FAILED
  }

  Future<void> checkparentControlPassword(
      BuildContext context, controller, password) async {
    debugPrint("getImageUpload userID :==> ${Constant.userID}");
    debugPrint("getImageUpload password :==> $password");
    loading = true;
    successCheckPassModel =
        await ApiService().parentControlCheckPassword(password);
    if (successCheckPassModel.status == 200) {
      HomeProvider homeProvider =
          // ignore: use_build_context_synchronously
          Provider.of<HomeProvider>(context, listen: false);
      homeProvider.setSidebarExpanded(2);

      // ignore: use_build_context_synchronously
      updateKidsMode(context, "0", controller);
      Constant.userIsKid = false;
    } else {
      Utils.showToast("${successCheckPassModel.message}");
    }
    debugPrint("image_upload status :==> ${uploadImgModel.status}");
    debugPrint("image_upload message :==> ${uploadImgModel.message}");
    loading = false;
    notifyListeners();
  }

  void setEditProfile(int id) {
    editProfile = id;
    notifyListeners();
  }

  void setProfileName(String name) {
    editName = name;
    notifyListeners();
  }

  void setSettingFocusedIndex(int index) {
    settingFocusedIndex = index;
    notifyListeners();
  }

  void setKeyboardFocusIndex(int index) {
    if (keyboardFocusIndex == index) return;
    keyboardFocusIndex = index;
    notifyListeners();
  }

  void setProfileFocusIndex(int index) {
    if (profileFocusIndex == index) return;
    profileFocusIndex = index;
    notifyListeners();
  }

  void setPageFocus(bool a) {
    pageFocus = a;
    notifyListeners();
  }

  void setSettingPageFocus(bool a) {
    settingPageFocus = a;
    notifyListeners();
  }

  bool showPinUI = false;
  List<int> pinDigits = [];

  void openPinUI() {
    showPinUI = true;
    pinDigits.clear();
    notifyListeners();
  }

  void closePinUI() {
    showPinUI = false;
    pinDigits.clear();
    notifyListeners();
  }

  void addPinDigit(int digit) {
    if (pinDigits.length < 4) {
      pinDigits.add(digit);
      notifyListeners();
    }
  }

  void removePinDigit() {
    if (pinDigits.isNotEmpty) {
      pinDigits.removeLast();
      notifyListeners();
    }
  }

  int focusIndex = 0; // 👈 MAIN INDEX

  void setFocusIndex(int index) {
    focusIndex = index;
    notifyListeners();
  }

  Future<void> submitParentPin() async {
    if (pinDigits.length != 4) return;

    loading = true;
    notifyListeners();

    await getUpdateProfile(
      "parent_control_password",
      int.parse(pinDigits.join()),
    );

    loading = false;
    showPinUI = false;
    pinDigits.clear();

    notifyListeners();
  }

  void clearProvider() {
    _profileGeneration++;
    profileModel = ProfileModel();
    successNameModel = SuccessModel();
    uploadImgModel = SuccessModel();

    loading = false;
  }
}
