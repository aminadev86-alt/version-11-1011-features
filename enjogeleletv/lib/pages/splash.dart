import 'package:flutter/services.dart';
import 'package:enjogerere/luna/client.dart';
import 'dart:developer';
import 'dart:io';

import 'package:enjogerere/pages/home.dart';
import 'package:enjogerere/provider/generalprovider.dart';
import 'package:enjogerere/provider/homeprovider.dart';
import 'package:enjogerere/utils/color.dart';
import 'package:enjogerere/utils/constant.dart';
import 'package:enjogerere/widget/myimage.dart';
import 'package:enjogerere/utils/sharedpre.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class Splash extends StatefulWidget {
  const Splash({super.key});

  @override
  State<Splash> createState() => SplashState();
}

class SplashState extends State<Splash> with SingleTickerProviderStateMixin {
  SharedPre sharedPre = SharedPre();
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _fadeController,
        curve: Curves.easeInOut,
      ),
    );

    _fadeController.forward();

    Future.delayed(const Duration(milliseconds: 1500)).then((value) {
      if (!mounted) return;
      isFirstCheck();
    });
    super.initState();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appBgColor,
      body: Center(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: MyImage(
            imagePath: "appicon.png",
            width: 140,
            height: 140,
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }

  Future<void> isFirstCheck() async {
    final homeProvider = Provider.of<HomeProvider>(context, listen: false);
    homeProvider.setLoading(true);
    final generalProvider =
        Provider.of<GeneralProvider>(context, listen: false);

    await generalProvider.getGeneralsetting();
    Constant.userID = await sharedPre.read('userid');
    log('Constant userID ==> ${Constant.userID}');
    if (!mounted) return;

    if (!kIsWeb && !LunaClient.testBuild) {
      bool requiresUpdate = await checkAppUpdate();
      if (requiresUpdate) {
        return;
      }
    }

    _navigateToHome();
  }

  void _navigateToHome() {
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) {
          return const Home(pageName: "");
        },
      ),
    );
  }

  Future<bool> checkAppUpdate() async {
    try {
      PackageInfo packageInfo = await PackageInfo.fromPlatform();
      int localVersionCode = int.tryParse(packageInfo.buildNumber) ?? 0;

      String serverVersionCodeStr = "";
      String forceUpdateStr = "";
      String updateLink = "";

      if (Platform.isAndroid) {
        serverVersionCodeStr =
            await sharedPre.read('android_tv_version_code') ?? "";
        forceUpdateStr = await sharedPre.read('android_force_update') ?? "0";
        updateLink = await sharedPre.read('android_update_link') ?? "";
      } else if (Platform.isIOS) {
        serverVersionCodeStr = await sharedPre.read('ios_version_code') ?? "";
        forceUpdateStr = await sharedPre.read('ios_force_update') ?? "0";
        updateLink = await sharedPre.read('ios_update_link') ?? "";
      }

      int serverVersionCode = int.tryParse(serverVersionCodeStr) ?? 0;
      bool isForceUpdate = forceUpdateStr == "1";
      String updateDesc = await sharedPre.read('app_update_desc') ??
          "A new version of the app is available.";

      log("Local Version Code: $localVersionCode, Server Version Code: $serverVersionCode");

      if (serverVersionCode > localVersionCode) {
        if (!mounted) return false;
        showUpdateDialog(updateDesc, updateLink, isForceUpdate);
        return true;
      }
    } catch (e) {
      log("Update check failed: $e");
    }
    return false;
  }

  void showUpdateDialog(String desc, String url, bool isForce) {
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: !isForce,
      builder: (BuildContext context) {
        return PopScope(
          canPop: !isForce,
          child: AlertDialog(
            backgroundColor: secondaryBgColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.zero,
            ),
            title: const Text(
              "Update Available",
              style: TextStyle(
                color: white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            content: Text(
              desc,
              style: const TextStyle(color: descTextColor, fontSize: 15),
            ),
            actions: [
              if (isForce)
                TextButton(
                    onPressed: SystemNavigator.pop,
                    child: const Text('Exit app')),
              if (!isForce)
                TextButton(
                  child: const Text("Not Now", style: TextStyle(color: white)),
                  onPressed: () {
                    Navigator.of(context).pop();
                    _navigateToHome();
                  },
                ),
              ElevatedButton(
                autofocus: true,
                style: ElevatedButton.styleFrom(
                  backgroundColor: colorPrimary,
                  foregroundColor: black,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.zero,
                  ),
                ),
                child: const Text(
                  "Update Now",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                onPressed: () async {
                  try {
                    final Uri uri = Uri.parse(url);
                    await launchUrl(
                      uri,
                      mode: LaunchMode.externalApplication,
                    );
                  } catch (e) {
                    log("Could not launch $url: $e");
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
