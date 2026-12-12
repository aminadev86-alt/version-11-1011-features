import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import '../provider/bottombarprovider.dart';
import '../provider/generalprovider.dart';
import '../provider/homeprovider.dart';
import '../provider/profileprovider.dart';
import '../provider/sectiondataprovider.dart';
import '../utils/color.dart';
import '../utils/constant.dart';
import '../utils/sharedpre.dart';
import '../utils/utils.dart';
import '../widget/mytext.dart';

class RemoteMacLogin extends StatefulWidget {
  const RemoteMacLogin({super.key});

  @override
  State<RemoteMacLogin> createState() => _RemoteMacLoginState();
}

class _RemoteMacLoginState extends State<RemoteMacLogin> with SingleTickerProviderStateMixin {
  SharedPre sharedPre = SharedPre();
  Timer? _pollingTimer;
  late AnimationController _pulseController;
  String _deviceId = '';
  String _statusMessage = 'Initializing connection...';
  bool _isRegistered = false;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _deviceId = Constant.currentDeviceId;
    
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startRemoteLoginFlow();
    });
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _startRemoteLoginFlow() async {
    setState(() {
      _statusMessage = 'Registering device MAC ID...';
      _hasError = false;
    });

    try {
      final generalProvider = Provider.of<GeneralProvider>(context, listen: false);
      String deviceToken = '';
      try {
        deviceToken = await FirebaseMessaging.instance.getToken() ?? '';
      } catch (e) {
        printLog('FirebaseMessaging getToken Exception: $e');
      }
      if (deviceToken.isEmpty) {
        deviceToken = 'no_token';
      }
      
      // Register device MAC ID with server
      final resp = await generalProvider.registerMacDevice(deviceToken, _deviceId);
      
      if (resp['status'] == 200) {
        setState(() {
          _isRegistered = true;
          _statusMessage = 'Waiting for administrator authorization...';
        });
        // Start background polling every 3 seconds
        _startPolling();
      } else {
        setState(() {
          _hasError = true;
          _statusMessage = resp['message'] ?? 'Failed to register MAC address.';
        });
      }
    } catch (e) {
      setState(() {
        _hasError = true;
        _statusMessage = 'Failed to connect to server. Please try again.';
      });
      printLog('Remote MAC registration exception: $e');
    }
  }

  void _startPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 3), (timer) async {
      await _checkAuthorizationStatus();
    });
  }

  Future<void> _checkAuthorizationStatus() async {
    try {
      final generalProvider = Provider.of<GeneralProvider>(context, listen: false);
      final resp = await generalProvider.checkMacDeviceLoginStatus(_deviceId);

      if (resp['status'] == 200 && resp['result'] != null && resp['result'].isNotEmpty) {
        final sessionData = resp['result'][0];
        final int userId = sessionData['user_id'] ?? 0;
        final int status = sessionData['status'] ?? 0;

        if (status == 1 && userId > 0) {
          _pollingTimer?.cancel();
          setState(() {
            _statusMessage = 'Authorization successful! Retrieving profile...';
          });
          await _fetchProfileAndLogin(userId);
        }
      }
    } catch (e) {
      printLog('Remote login status check exception: $e');
    }
  }

  Future<void> _fetchProfileAndLogin(int userId) async {
    try {
      final profileProvider = Provider.of<ProfileProvider>(context, listen: false);
      final bottombarProvider = Provider.of<BottombarProvider>(context, listen: false);
      final homeProvider = Provider.of<HomeProvider>(context, listen: false);
      final sectionDataProvider = Provider.of<SectionDataProvider>(context, listen: false);

      // Fetch user profile from API after setting Constant.userID
      Constant.userID = userId.toString();
      await profileProvider.getProfile(context);

      if (profileProvider.profileModel.status == 200 &&
          profileProvider.profileModel.result != null &&
          profileProvider.profileModel.result!.isNotEmpty) {
        
        final user = profileProvider.profileModel.result![0];
        
        String userDeviceToken = '';
        try {
          userDeviceToken = await FirebaseMessaging.instance.getToken() ?? '';
        } catch (e) {
          printLog('FirebaseMessaging getToken Exception: $e');
        }
        if (userDeviceToken.isEmpty) {
          userDeviceToken = user.email.toString(); // Fallback identifier
        }

        // Save Credentials to Shared Preferences
        await Utils.saveUserCreds(
          authenticatedLogin: true,
          userID: user.id.toString(),
          fullName: user.fullName.toString(),
          userName: user.userName.toString(),
          userEmail: user.email.toString(),
          userMobile: user.mobileNumber.toString(),
          userImage: user.image.toString(),
          userPremium: user.isBuy.toString(),
          userType: user.type.toString(),
          deviceType: "4", // TV / Remote Login Type
          deviceToken: userDeviceToken,
        );

        // Update constant
        Constant.userID = user.id.toString();

        if (Constant.userID != null && Constant.userID!.isNotEmpty) {
          OneSignal.login(Constant.userID!);
        }

        // Re-initialize home content
        await Future.wait([
          bottombarProvider.setBottomNavIndex(0),
          bottombarProvider.toggleVisibility(true),
          homeProvider.setLoading(true),
          sectionDataProvider.getSectionBanner("0", "1"),
          sectionDataProvider.getSectionList("0", "1", 1),
          Utils.initializeHiveBoxes(),
        ]);

        if (!mounted) return;
        Utils.showToast("Connected successfully!");
        Utils.redirectToMainPage(context: context);
      } else {
        setState(() {
          _hasError = true;
          _statusMessage = 'Profile retrieval failed. Please request re-authorization.';
        });
      }
    } catch (e) {
      setState(() {
        _hasError = true;
        _statusMessage = 'Failed to complete login setup. Please try again.';
      });
      printLog('_fetchProfileAndLogin exception: $e');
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
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Back / Exit Button
              Align(
                alignment: Alignment.topLeft,
                child: InkWell(
                  onTap: () => Navigator.pop(context),
                  borderRadius: BorderRadius.circular(25),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: white.withValues(alpha: 0.05),
                    ),
                    child: const Icon(Icons.arrow_back_rounded, color: white, size: 20),
                  ),
                ),
              ),
              const Spacer(),

              // Pulsing TV Icon
              ScaleTransition(
                scale: Tween<double>(begin: 0.95, end: 1.05).animate(
                  CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
                ),
                child: Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(
                    color: colorPrimary.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: colorPrimary.withValues(alpha: 0.4),
                      width: 2,
                    ),
                  ),
                  child: Icon(Icons.tv_rounded, color: colorPrimary, size: 42),
                ),
              ),
              const SizedBox(height: 32),

              // Title
              MyText(
                color: white,
                text: "Remote MAC Authentication",
                fontsizeNormal: 22,
                fontsizeWeb: 24,
                fontweight: FontWeight.bold,
                textalign: TextAlign.center,
              ),
              const SizedBox(height: 12),

              // Description
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: MyText(
                  color: descTextColor,
                  text: "Link this streaming device to a user account instantly using your unique MAC / Hardware ID.",
                  fontsizeNormal: 14,
                  fontsizeWeb: 14,
                  fontweight: FontWeight.w400,
                  textalign: TextAlign.center,
                  maxline: 3,
                ),
              ),
              const SizedBox(height: 40),

              // MAC Address / Device ID Display Box
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                decoration: BoxDecoration(
                  color: white.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: white.withValues(alpha: 0.08)),
                ),
                child: Column(
                  children: [
                    MyText(
                      color: descTextColor,
                      text: "YOUR DEVICE MAC ID",
                      fontsizeNormal: 10,
                      fontweight: FontWeight.bold,
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      _deviceId.toUpperCase(),
                      style: GoogleFonts.shareTechMono(
                        color: colorPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.5,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // Loading / Status Message Bar
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (!_hasError && _isRegistered) ...[
                    const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(colorPrimary),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Flexible(
                    child: MyText(
                      color: _hasError ? redColor : white.withValues(alpha: 0.8),
                      text: _statusMessage,
                      fontsizeNormal: 13,
                      fontweight: FontWeight.w500,
                      textalign: TextAlign.center,
                    ),
                  ),
                ],
              ),
              
              if (_hasError) ...[
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: _startRemoteLoginFlow,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colorPrimary,
                    foregroundColor: appBgColor,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Try Re-connecting', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],

              const Spacer(flex: 2),
            ],
          ),
        ),
      ),
    );
  }
}

