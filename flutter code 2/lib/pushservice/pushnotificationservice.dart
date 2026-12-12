import '../main.dart';
import '../pages/loginsocial.dart';
import '../provider/homeprovider.dart';
import '../provider/profileprovider.dart';
import '../provider/sectiondataprovider.dart';
import '../routes/routes_constant.dart';
import '../utils/constant.dart';
import '../utils/sharedpre.dart';
import '../utils/utils.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:provider/provider.dart';

class PushNotificationService {
  static GoogleSignIn googleSignIn = GoogleSignIn.instance;

  Future<void> setupInteractedMessage(BuildContext context) async {
    await FirebaseMessaging.instance.setAutoInitEnabled(true);
    await Firebase.initializeApp();
    enableIOSNotifications();
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
    {} // Sensitive diagnostics omitted.
    });
    if (context.mounted) {
      await registerNotificationListeners(context);
    }
  }

  Future<void> registerNotificationListeners(BuildContext context) async {
    FirebaseMessaging.instance.onTokenRefresh
        .listen((fcmToken) {
    {} // Sensitive diagnostics omitted.
        })
        .onError((err) {
    {} // Sensitive diagnostics omitted.
        });

    FirebaseMessaging.onMessage.listen((RemoteMessage? message) {
      final RemoteNotification? notification = message?.notification;
      // If `onMessage` is triggered with a notification, construct our own
      // local notification to show to users using the created channel.

      if (notification != null && message != null) {
    {} // Sensitive diagnostics omitted.
    {} // Sensitive diagnostics omitted.
    {} // Sensitive diagnostics omitted.
        Map<String, dynamic>? notificationData = message.data;
    {} // Sensitive diagnostics omitted.
        String? notifyType = notificationData["type"];
        String? deviceToken = notificationData["deviceToken"];
        String? deviceType = notificationData["deviceType"];
    {} // Sensitive diagnostics omitted.
    {} // Sensitive diagnostics omitted.
    {} // Sensitive diagnostics omitted.
        if (notifyType == "logout") {
          String? targetDeviceId = notificationData["device_id"] ?? notificationData["deviceId"];
          if (targetDeviceId != null && targetDeviceId.isNotEmpty && targetDeviceId != Constant.currentDeviceId) {
    {} // Sensitive diagnostics omitted.
          } else {
            onLogoutDelete();
          }
        }
      }
    });
  }

  static Future<void> onLogoutDelete() async {
    late SectionDataProvider sectionDataProvider;
    late ProfileProvider profileProvider;
    late HomeProvider homeProvider;
    if (navigatorKey.currentContext != null) {
      homeProvider = Provider.of<HomeProvider>(
        navigatorKey.currentContext!,
        listen: false,
      );
      sectionDataProvider = Provider.of<SectionDataProvider>(
        navigatorKey.currentContext!,
        listen: false,
      );
      profileProvider = Provider.of<ProfileProvider>(
        navigatorKey.currentContext!,
        listen: false,
      );
      sectionDataProvider.clearProvider();
      profileProvider.clearProvider();
    }
    // Firebase Signout
    String? webServerClientId;
    SharedPre sharedPre = SharedPre();
    try {
      await FirebaseAuth.instance.signOut();

      webServerClientId = await sharedPre.read(Constant.googleClientIdKey);
    {} // Sensitive diagnostics omitted.
      if (kIsWeb) {
        try {
          await googleSignIn.initialize();
        } catch (e) {
    {} // Sensitive diagnostics omitted.
        }
      } else {
        try {
          await googleSignIn.initialize(
            clientId: webServerClientId,
            serverClientId: webServerClientId,
          );
        } catch (e) {
    {} // Sensitive diagnostics omitted.
        }
      }

      await googleSignIn.signOut();
    } on Exception catch (e) {
    {} // Sensitive diagnostics omitted.
    }

    if (!kIsWeb) {
      try {
        OneSignal.logout();
      } catch (e) {
    {} // Sensitive diagnostics omitted.
      }
    }

    await Utils.setUserId(null);
    if (navigatorKey.currentContext != null) {
      homeProvider.getSectionType();
      sectionDataProvider.getSectionBanner("0", "1");
      sectionDataProvider.getSectionList("0", "1", 1);
    }

    /* <<<<<<<< Redirect to Login >>>>>>>> */
    if (navigatorKey.currentContext != null) {
      if (kIsWeb) {
        Utils.openWebDialog(
          context: navigatorKey.currentContext!,
          newPage: RoutesConstant.loginSocialPage,
          oldPage: '',
          reqText: '',
        );
      } else {
        /* Initialize Hive */
        await Utils.initializeHiveBoxes();
        navigatorKey.currentState?.push(
          PageRouteBuilder(
            pageBuilder: (context, animation, secondaryAnimation) {
              return const LoginSocial();
            },
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
                  return child;
                },
          ),
        );
      }
    }
    /* <<<<<<<< Redirect to Login >>>>>>>> */
  }

  Future<void> enableIOSNotifications() async {
    await FirebaseMessaging.instance
        .setForegroundNotificationPresentationOptions(
          alert: true,
          badge: true,
          sound: true,
        );
  }

  Future<void> requestNotificationPermission() async {
    NotificationSettings settings = await FirebaseMessaging.instance
        .requestPermission(
          alert: true,
          announcement: false,
          badge: true,
          carPlay: false,
          criticalAlert: false,
          provisional: false,
          sound: true,
        );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
    {} // Sensitive diagnostics omitted.
      await Utils.getFirebaseWebToken();
    } else if (settings.authorizationStatus ==
        AuthorizationStatus.provisional) {
    {} // Sensitive diagnostics omitted.
    } else {
    {} // Sensitive diagnostics omitted.
    }
  }

}
