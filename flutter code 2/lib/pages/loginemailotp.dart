import 'dart:io';

import 'package:google_fonts/google_fonts.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:pinput/pinput.dart';
import 'package:provider/provider.dart';
import 'package:flutter/material.dart';

import '../provider/bottombarprovider.dart';
import '../provider/generalprovider.dart';
import '../provider/homeprovider.dart';
import '../provider/sectiondataprovider.dart';
import '../utils/color.dart';
import '../utils/constant.dart';
import '../utils/loadingoverlay.dart';
import '../utils/sharedpre.dart';
import '../widget/myimage.dart';
import '../widget/mytext.dart';
import '../utils/utils.dart';
import 'bottombar.dart';

class LoginEmailOTP extends StatefulWidget {
  final String email;
  const LoginEmailOTP({required this.email, super.key});

  @override
  State<LoginEmailOTP> createState() => LoginEmailOTPState();
}

class LoginEmailOTPState extends State<LoginEmailOTP> {
  SharedPre sharePref = SharedPre();
  late GeneralProvider generalProvider;
  final pinPutController = TextEditingController();
  late final FocusNode pinPutFocusNode;
  String? strDeviceType, strDeviceToken;
  bool _verifying = false;

  @override
  void initState() {
    super.initState();
    generalProvider = Provider.of<GeneralProvider>(context, listen: false);
    pinPutFocusNode = FocusNode();
    _getDeviceToken();
  }

  Future<void> _getDeviceToken() async {
    try {
      if (Platform.isAndroid) {
        strDeviceType = "1";
      } else {
        strDeviceType = "2";
      }

      String? oneSignalId = await sharePref.read("onesignal_player_id");
      if (oneSignalId == null || oneSignalId.isEmpty) {
        oneSignalId = OneSignal.User.pushSubscription.id;
      }
      if (oneSignalId != null && oneSignalId.isNotEmpty) {
        strDeviceToken = oneSignalId;
        await sharePref.save("onesignal_player_id", oneSignalId);
      }
    } catch (e) {
    {} // Sensitive diagnostics omitted.
    }
  }

  @override
  void dispose() {
    FocusManager.instance.primaryFocus?.unfocus();
    pinPutFocusNode.dispose();
    pinPutController.dispose();
    LoadingOverlay().hide();
    super.dispose();
  }

  Future<void> _verifyAndLogin() async {
    if (_verifying) return;
    _verifying = true;
    try {
    await generalProvider.verifyEmailOTP(
      widget.email,
      pinPutController.text.toString(),
      Constant.deviceName,
      strDeviceType ?? "1",
      strDeviceToken ?? "",
    );

    if (!mounted) return;

    if (generalProvider.loginEmailOTPModel.status == 200) {
      if ((generalProvider.loginEmailOTPModel.result?.length ?? 0) > 0) {
        await Utils.saveUserCreds(
          authenticatedLogin: true,
          userID: generalProvider.loginEmailOTPModel.result?[0].id.toString(),
          fullName: generalProvider.loginEmailOTPModel.result?[0].fullName.toString(),
          userName: generalProvider.loginEmailOTPModel.result?[0].userName.toString(),
          userEmail: generalProvider.loginEmailOTPModel.result?[0].email.toString(),
          userMobile: generalProvider.loginEmailOTPModel.result?[0].mobileNumber.toString(),
          userImage: generalProvider.loginEmailOTPModel.result?[0].image.toString(),
          userPremium: generalProvider.loginEmailOTPModel.result?[0].isBuy.toString(),
          userType: generalProvider.loginEmailOTPModel.result?[0].type.toString(),
          deviceType: generalProvider.loginEmailOTPModel.result?[0].deviceType.toString(),
          deviceToken: generalProvider.loginEmailOTPModel.result?[0].deviceToken.toString(),
        );

        Constant.userID = generalProvider.loginEmailOTPModel.result?[0].id.toString();
        if (Constant.userID != null && Constant.userID!.isNotEmpty) {
          OneSignal.login(Constant.userID!);
        }

        final homeProvider = Provider.of<HomeProvider>(context, listen: false);
        final bottombarProvider = Provider.of<BottombarProvider>(context, listen: false);
        final sectionDataProvider = Provider.of<SectionDataProvider>(context, listen: false);

        await homeProvider.setLoading(true);
        await bottombarProvider.setBottomNavIndex(0);
        await bottombarProvider.toggleVisibility(true);
        await sectionDataProvider.getSectionBanner("0", "1");
        await sectionDataProvider.getSectionList("0", "1", 1);
        await Utils.initializeHiveBoxes();

        if (!mounted) return;
        LoadingOverlay().hide();
        if (!mounted) return;
        Utils.redirectToMainPage(context: context);
      }
    } else {
      if (!mounted) return;
      LoadingOverlay().hide();
      Utils.showSnackbar(
        context,
        "error",
        generalProvider.loginEmailOTPModel.message ?? "Invalid OTP",
        false,
      );
    }
    } catch (_) {
      if (mounted) {
        Utils.showSnackbar(context, "error",
            "Sign-in could not be completed. Please try again.", false);
      }
    } finally {
      _verifying = false;
      LoadingOverlay().hide();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appBgColor,
      body: SafeArea(
        child: Container(
          width: MediaQuery.of(context).size.width,
          height: MediaQuery.of(context).size.height,
          margin: const EdgeInsets.all(25),
          child: SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: MediaQuery.of(context).size.width,
                  alignment: Alignment.centerLeft,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(25),
                    onTap: () {
                      Utils.exitPage(context);
                    },
                    child: Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.centerLeft,
                      child: MyImage(
                        fit: BoxFit.fill,
                        imagePath: "backwith_bg.png",
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 30),
                MyText(
                  color: titleTextColor,
                  text: "Verify Email",
                  fontsizeNormal: 22,
                  multilanguage: false,
                  fontweight: FontWeight.bold,
                  maxline: 2,
                  overflow: TextOverflow.ellipsis,
                  textalign: TextAlign.center,
                  fontstyle: FontStyle.normal,
                ),
                const SizedBox(height: 8),
                MyText(
                  color: descTextColor,
                  text: "A 4-digit code was sent to",
                  fontsizeNormal: 15,
                  fontweight: FontWeight.w500,
                  maxline: 3,
                  overflow: TextOverflow.ellipsis,
                  textalign: TextAlign.center,
                  multilanguage: false,
                  fontstyle: FontStyle.normal,
                ),
                MyText(
                  color: descTextColor,
                  text: widget.email,
                  fontsizeNormal: 15,
                  fontweight: FontWeight.w500,
                  maxline: 3,
                  overflow: TextOverflow.ellipsis,
                  textalign: TextAlign.center,
                  multilanguage: false,
                  fontstyle: FontStyle.normal,
                ),
                const SizedBox(height: 40),

                /* Enter Received OTP */
                Pinput(
                  length: 4,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  controller: pinPutController,
                  focusNode: pinPutFocusNode,
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  defaultPinTheme: PinTheme(
                    width: 45,
                    height: 45,
                    decoration: BoxDecoration(
                      border: Border.all(color: colorPrimary, width: 0.7),
                      shape: BoxShape.rectangle,
                      color: edtShadowColor,
                      borderRadius: BorderRadius.circular(5),
                    ),
                    textStyle: GoogleFonts.inter(
                      color: titleTextColor,
                      fontSize: 16,
                      fontStyle: FontStyle.normal,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 30),

                /* Confirm Button */
                InkWell(
                  borderRadius: BorderRadius.circular(30),
                  onTap: () {
                    if (pinPutController.text.toString().isEmpty || pinPutController.text.length < 4) {
                      Utils.showSnackbar(
                        context,
                        "info",
                        "Please enter the 4-digit OTP",
                        false,
                      );
                    } else {
                      LoadingOverlay().show(context);
                      _verifyAndLogin();
                    }
                  },
                  child: Container(
                    width: MediaQuery.of(context).size.width,
                    height: 52,
                    decoration: Utils.setGradLTRBGWithBorder(
                      colorPrimary,
                      colorPrimaryDark,
                      transparent,
                      30,
                      0,
                    ),
                    alignment: Alignment.center,
                    child: MyText(
                      color: titleTextColor,
                      text: "Confirm",
                      fontsizeNormal: 17,
                      multilanguage: false,
                      fontweight: FontWeight.w700,
                      maxline: 1,
                      overflow: TextOverflow.ellipsis,
                      textalign: TextAlign.center,
                      fontstyle: FontStyle.normal,
                    ),
                  ),
                ),
                const SizedBox(height: 30),
                /* Resend Button */
                InkWell(
                  borderRadius: BorderRadius.circular(5),
                  onTap: () async {
                    LoadingOverlay().show(context);
                    await generalProvider.sendEmailOTP(widget.email);
                    if (!mounted) return;
                    LoadingOverlay().hide();
                    if (generalProvider.successModel.status == 200) {
                      Utils.showSnackbar(context, "success", "OTP Resent successfully", false);
                    } else {
                      Utils.showSnackbar(context, "error", generalProvider.successModel.message ?? "Error", false);
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    child: MyText(
                      color: colorPrimary,
                      text: "Resend Code",
                      fontsizeNormal: 14,
                      fontweight: FontWeight.w700,
                      maxline: 1,
                      overflow: TextOverflow.ellipsis,
                      textalign: TextAlign.center,
                      fontstyle: FontStyle.normal,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

