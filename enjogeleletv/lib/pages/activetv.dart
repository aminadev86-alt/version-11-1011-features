import 'dart:async';
import 'package:enjogerere/pages/home.dart';
import 'package:enjogerere/provider/generalprovider.dart';
import 'package:enjogerere/provider/homeprovider.dart';
import 'package:enjogerere/provider/profileprovider.dart';
import 'package:enjogerere/utils/color.dart';
import 'package:enjogerere/utils/constant.dart';
import 'package:enjogerere/utils/utils.dart';
import 'package:enjogerere/widget/focusbase.dart';
import 'package:enjogerere/widget/myimage.dart';
import 'package:enjogerere/widget/mytext.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sidebarx/sidebarx.dart';

class ActiveTV extends StatefulWidget {
  const ActiveTV({
    super.key,
    required SidebarXController controller,
  });

  @override
  State<ActiveTV> createState() => ActiveTVState();
}

class ActiveTVState extends State<ActiveTV> {
  late GeneralProvider generalProvider;
  String? strDeviceToken = "", strDeviceType = "1", tvLoginCode = "";
  Timer? _pollingTimer;

  @override
  void initState() {
    generalProvider = Provider.of<GeneralProvider>(context, listen: false);
    _getData();
    super.initState();
  }

  Future<void> _getData() async {
    try {
      strDeviceToken = await FirebaseMessaging.instance.getToken();
    } catch (e) {
      debugPrint("FirebaseMessaging Exception ===> $e");
    }
    debugPrint("strDeviceToken ===> $strDeviceToken");
    await generalProvider.getTVLoginCode(strDeviceToken);

    if (!generalProvider.loading) {
      if (generalProvider.tvCodeModel.status == 200) {
        if (generalProvider.tvCodeModel.result != null &&
            (generalProvider.tvCodeModel.result?.length ?? 0) > 0) {
          tvLoginCode = generalProvider.tvCodeModel.result?[0].uniqueCode ?? "";
          debugPrint("tvLoginCode ===> $tvLoginCode");
        }
      }
    }

    _startPolling();

    Future.delayed(Duration.zero).then((value) {
      if (!mounted) return;
      setState(() {});
    });
  }

  void _startPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 3), (timer) async {
      await _checkAuthorizationStatus();
    });
  }

  Future<void> _checkAuthorizationStatus() async {
    if (!mounted) return;
    try {
      if ((tvLoginCode ?? "").isNotEmpty) {
        final resp = await generalProvider.checkTvMacStatus(tvLoginCode!);
        if (resp['status'] == 200 && resp['result'] != null && resp['result'].isNotEmpty) {
          final sessionData = resp['result'][0];
          final int userId = sessionData['user_id'] is int
              ? sessionData['user_id']
              : int.tryParse(sessionData['user_id']?.toString() ?? '0') ?? 0;
          final int status = sessionData['status'] is int
              ? sessionData['status']
              : int.tryParse(sessionData['status']?.toString() ?? '0') ?? 0;

          if (status == 1 && userId > 0) {
            _pollingTimer?.cancel();
            await _fetchProfileAndLogin(userId);
            return;
          }
        }
      }

      if (Constant.currentDeviceId.isNotEmpty) {
        final resp = await generalProvider.checkTvMacStatus(Constant.currentDeviceId);
        if (resp['status'] == 200 && resp['result'] != null && resp['result'].isNotEmpty) {
          final sessionData = resp['result'][0];
          final int userId = sessionData['user_id'] is int
              ? sessionData['user_id']
              : int.tryParse(sessionData['user_id']?.toString() ?? '0') ?? 0;
          final int status = sessionData['status'] is int
              ? sessionData['status']
              : int.tryParse(sessionData['status']?.toString() ?? '0') ?? 0;

          if (status == 1 && userId > 0) {
            _pollingTimer?.cancel();
            await _fetchProfileAndLogin(userId);
            return;
          }
        }
      }
    } catch (e) {
      debugPrint('ActiveTV checkAuthorizationStatus Exception: $e');
    }
  }

  Future<void> _fetchProfileAndLogin(int userId) async {
    try {
      _pollingTimer?.cancel();
      Constant.userID = userId.toString();
      await Utils.setUserId(userId.toString());

      if (!mounted) return;
      try {
        final profileProvider = Provider.of<ProfileProvider>(context, listen: false);
        await profileProvider.getProfile();
      } catch (e) {
        debugPrint('getProfile Exception during ActiveTV login: $e');
      }

      if (!mounted) return;
      final homeProvider = Provider.of<HomeProvider>(context, listen: false);
      await homeProvider.updateSideMenu();

      if (!mounted) return;
      Utils.showToast("TV Activated successfully!");

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
            builder: (BuildContext context) => const Home(pageName: '')),
        (Route<dynamic> route) => false,
      );
    } catch (e) {
      debugPrint('_fetchProfileAndLogin Exception: $e');
    }
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appBgColor,
      body: SafeArea(
        child: Center(
          child: Container(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width > 400
                  ? 400
                  : MediaQuery.of(context).size.width,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (!kIsWeb)
                    Align(
                      alignment: Alignment.topLeft,
                      child: FocusBase(
                        focusColor: white.withValues(alpha: 0.5),
                        onPressed: () {
                          Navigator.pop(context);
                        },
                        onFocus: (isFocused) {},
                        child: Container(
                          width: 35,
                          height: 35,
                          alignment: Alignment.center,
                          padding: const EdgeInsets.all(8),
                          child: MyImage(
                            fit: BoxFit.contain,
                            imagePath: "back.png",
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 20),
                  MyText(
                    color: white,
                    text: "your_tvcode",
                    fontsizeNormal: 25,
                    multilanguage: true,
                    fontsizeWeb: 30,
                    textSpace: 1.0,
                    wordSpace: 2.0,
                    fontweight: FontWeight.bold,
                    maxline: 2,
                    overflow: TextOverflow.ellipsis,
                    textalign: TextAlign.center,
                    fontstyle: FontStyle.normal,
                  ),
                  const SizedBox(height: 20),
                  MyText(
                    color: otherColor,
                    text:
                        "Enter below code in your ${Constant.appName} mobile app to activate ${Constant.appName} tv app login.",
                    multilanguage: false,
                    fontsizeNormal: 18,
                    fontsizeWeb: 18,
                    textSpace: 1.0,
                    wordSpace: 2.0,
                    fontweight: FontWeight.w600,
                    maxline: 3,
                    overflow: TextOverflow.ellipsis,
                    textalign: TextAlign.center,
                    fontstyle: FontStyle.normal,
                  ),
                  const SizedBox(height: 30),

                  /* TV Code */
                  Container(
                    padding: const EdgeInsets.all(8.0),
                    child: Consumer<GeneralProvider>(
                      builder: (context, generalProvider, child) {
                        if (generalProvider.loading) {
                          return Utils.pageLoader();
                        } else {
                          return MyText(
                            color: white,
                            text: tvLoginCode ?? "",
                            multilanguage: false,
                            fontsizeNormal: 60,
                            fontsizeWeb: 60,
                            textSpace: 25.0,
                            fontweight: FontWeight.w800,
                            maxline: 3,
                            overflow: TextOverflow.ellipsis,
                            textalign: TextAlign.center,
                            fontstyle: FontStyle.normal,
                          );
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
