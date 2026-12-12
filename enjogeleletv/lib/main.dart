import 'package:enjogerere/model/poster_presentation.dart';
import 'package:enjogerere/widget/tv_focus_highlight.dart';
import 'dart:async';
import 'package:enjogerere/services/tv_app_updates.dart';
import 'package:enjogerere/services/tv_presentation.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:enjogerere/utils/tv_preview_preferences.dart';
import 'dart:io';
import 'dart:ui';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:enjogerere/firebase_options.dart';
import 'package:enjogerere/pages/home.dart';
import 'package:enjogerere/pages/splash.dart';
import 'package:enjogerere/provider/channelsectionprovider.dart';
import 'package:enjogerere/provider/episodeprovider.dart';
import 'package:enjogerere/provider/generalprovider.dart';
import 'package:enjogerere/provider/genreslanguagesprovider.dart';
import 'package:enjogerere/provider/homeprovider.dart';
import 'package:enjogerere/provider/paymentprovider.dart';
import 'package:enjogerere/provider/playerprovider.dart';
import 'package:enjogerere/provider/profileprovider.dart';
import 'package:enjogerere/provider/rentstoreprovider.dart';
import 'package:enjogerere/provider/searchprovider.dart';
import 'package:enjogerere/provider/sectionbytypeprovider.dart';
import 'package:enjogerere/provider/sectiondataprovider.dart';
import 'package:enjogerere/provider/shortsprovider.dart';
import 'package:enjogerere/provider/showdetailsprovider.dart';
import 'package:enjogerere/provider/subscriptionprovider.dart';
import 'package:enjogerere/provider/videobyidprovider.dart';
import 'package:enjogerere/provider/videodetailsprovider.dart';
import 'package:enjogerere/provider/watchlistprovider.dart';
import 'package:enjogerere/utils/color.dart';
import 'package:enjogerere/utils/constant.dart';
import 'package:enjogerere/utils/utils.dart';
import 'package:enjogerere/utils/hive_service.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_locales/flutter_locales.dart';
import 'package:flutter_udid/flutter_udid.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:provider/provider.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:universal_html/html.dart' as html;
import 'package:uuid/uuid.dart';

import 'package:firebase_messaging/firebase_messaging.dart';

Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
    {} // Sensitive diagnostics omitted.
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Limit image cache to prevent Out-Of-Memory (OOM) crashes on low-memory TV devices
  PaintingBinding.instance.imageCache.maximumSizeBytes =
      30 * 1024 * 1024; // 30 MB
  PaintingBinding.instance.imageCache.maximumSize = 50; // 50 images

  if (!kIsWeb) {
    await Hive.initFlutter();
    await HiveService.instance.initialize();
  }
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await Locales.init(['en', 'ar', 'hi']);
  // Restore the local viewer preference before the first catalogue frame.
  await PosterPresentation.loadVjPreference();

  // Register background message handler for Firebase Messaging (Android/iOS only)
  if (!kIsWeb) {
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  }

  // if (!kIsWeb) {
  //   //Remove this method to stop OneSignal Debugging
  //   OneSignal.Debug.setLogLevel(OSLogLevel.verbose);
  //   OneSignal.initialize(Constant.oneSignalAppId);
  //   // The promptForPushNotificationsWithUserResponse function will show the iOS or Android push notification prompt.
  //   // We recommend removing the following code and instead using an In-App Message to prompt for notification permission
  //   OneSignal.Notifications.requestPermission(true);
  //   OneSignal.Notifications.addPermissionObserver((state) {
  //     debugPrint("Accepted permission : $state");
  //   });
  // }

  SystemChrome.setEnabledSystemUIMode(SystemUiMode.leanBack).then((_) {
    runApp(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => GeneralProvider()),
          ChangeNotifierProvider(create: (_) => HomeProvider()),
          ChangeNotifierProvider(create: (_) => PlayerProvider()),
          ChangeNotifierProvider(create: (_) => ProfileProvider()),
          ChangeNotifierProvider(create: (_) => RentStoreProvider()),
          ChangeNotifierProvider(create: (_) => SearchProvider()),
          ChangeNotifierProvider(create: (_) => SectionByTypeProvider()),
          ChangeNotifierProvider(create: (_) => SectionDataProvider()),
          ChangeNotifierProvider(create: (_) => ChannelSectionProvider()),
          ChangeNotifierProvider(create: (_) => ShowDetailsProvider()),
          ChangeNotifierProvider(create: (_) => EpisodeProvider()),
          ChangeNotifierProvider(create: (_) => VideoByIDProvider()),
          ChangeNotifierProvider(create: (_) => VideoDetailsProvider()),
          ChangeNotifierProvider(create: (_) => WatchlistProvider()),
          ChangeNotifierProvider(create: (_) => SubscriptionProvider()),
          ChangeNotifierProvider(create: (_) => PaymentProvider()),
          ChangeNotifierProvider(create: (_) => GenresLanguagesProvider()),
          ChangeNotifierProvider(create: (_) => ShortsProvider())
        ],
        child: const MyApp(),
      ),
    );
  });
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late HomeProvider homeProvider;
  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    homeProvider = Provider.of<HomeProvider>(context, listen: false);
    _getDeviceInfo();
    TvPreviewPreferences.instance.load();
    if(TvAppUpdates.enabled) unawaited(TvAppUpdates.instance.check().catchError((Object _)=>null));
    TvPresentationController.instance.load(kids:Constant.userIsKid);
    // Handle when app is opened from a terminated state via a notification
    FirebaseMessaging.instance
        .getInitialMessage()
        .then((RemoteMessage? message) {
      if (message != null) {
        _handleFirebaseMessage(message, homeProvider);
      }
    });
    // Handle when a user taps a notification (background -> foreground)
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      _handleFirebaseMessage(message, homeProvider);
    });

    if (!kIsWeb) {
      // OneSignal handler
      OneSignal.Notifications.addForegroundWillDisplayListener(
          _handleForgroundNotification);

      // Firebase Messaging handler for TV Login
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        _handleFirebaseMessage(message, homeProvider);
      });
    }
    super.initState();
  }

  Future<void> _handleFirebaseMessage(
      RemoteMessage message, HomeProvider homeProvider) async {
    {} // Sensitive diagnostics omitted.
    {} // Sensitive diagnostics omitted.
    {} // Sensitive diagnostics omitted.
    {} // Sensitive diagnostics omitted.

    // Handle TV Login notification
    if (message.data['type'] == 'tv_login_activated') {
    {} // Sensitive diagnostics omitted.

      // LoginSocial validates activation by querying the backend. Raw push IDs
      // are never credentials and must not change the current account.
    } else if (message.data['type'] == 'logout') {
    {} // Sensitive diagnostics omitted.
      await _logoutUser(homeProvider);
    }
  }

  Future<void> _logoutUser(HomeProvider homeProvider) async {
    await Utils.setUserId(null);
    Constant.userID = null;
    homeProvider.clearLoadedData();
    if (!mounted) return;
    navigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (BuildContext context) => const Home(pageName: ''),
      ),
      (Route<dynamic> route) => false,
    );
  }

  Future<void> _handleForgroundNotification(
      OSNotificationWillDisplayEvent event) async {
    final notification = event.notification;
    {} // Sensitive diagnostics omitted.
    {} // Sensitive diagnostics omitted.
    {} // Sensitive diagnostics omitted.

    /// preventDefault to not display the notification
    event.preventDefault();

    /// Do async work
    /// notification.display() to display after preventing default
    event.notification.display();

    if (notification.additionalData != null) {
    {} // Sensitive diagnostics omitted.
      if (notification.additionalData?['type'] == 'logout') {
    {} // Sensitive diagnostics omitted.
        await _logoutUser(homeProvider);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Shortcuts(
      shortcuts: <LogicalKeySet, Intent>{
        LogicalKeySet(LogicalKeyboardKey.select): const ActivateIntent(),
        LogicalKeySet(LogicalKeyboardKey.enter): const ActivateIntent(),
        LogicalKeySet(LogicalKeyboardKey.arrowUp):
            const DirectionalFocusIntent(TraversalDirection.up),
        LogicalKeySet(LogicalKeyboardKey.arrowDown):
            const DirectionalFocusIntent(TraversalDirection.down),
        LogicalKeySet(LogicalKeyboardKey.arrowLeft):
            const DirectionalFocusIntent(TraversalDirection.left),
        LogicalKeySet(LogicalKeyboardKey.arrowRight):
            const DirectionalFocusIntent(TraversalDirection.right),
      },
      child: MaterialApp(
        navigatorObservers: [routeObserver],
        navigatorKey: navigatorKey,
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          textTheme:GoogleFonts.interTextTheme(),
          primaryColor: colorPrimary,
          primaryColorDark: colorPrimaryDark,
          primaryColorLight: primaryLight,
          scaffoldBackgroundColor: appBgColor,
          inputDecorationTheme:const InputDecorationTheme(
            focusedBorder:OutlineInputBorder(borderSide:BorderSide(color:Color(0xff00e5ff),width:3)),
          ),
          textButtonTheme:TextButtonThemeData(style:tvRemoteButtonStyle()),
          elevatedButtonTheme:ElevatedButtonThemeData(style:tvRemoteButtonStyle()),
          outlinedButtonTheme:OutlinedButtonThemeData(style:tvRemoteButtonStyle()),
        ).copyWith(
          scrollbarTheme: const ScrollbarThemeData().copyWith(
            thumbColor: WidgetStateProperty.all(white),
            trackVisibility: WidgetStateProperty.all(true),
            trackColor: WidgetStateProperty.all(whiteTransparent),
          ),
        ),
        title: Constant.appName ?? "",
        localizationsDelegates: Locales.delegates,
        supportedLocales: Locales.supportedLocales,
        localeResolutionCallback:
            (Locale? locale, Iterable<Locale> supportedLocales) {
          return locale;
        },
        builder: (context, child) {
          return ResponsiveBreakpoints.builder(
            child: TvPresentationScope(notifier:TvPresentationController.instance,child:child!),
            breakpoints: [
              const Breakpoint(start: 0, end: 360, name: MOBILE),
              const Breakpoint(start: 361, end: 800, name: TABLET),
              const Breakpoint(start: 801, end: 1000, name: DESKTOP),
              const Breakpoint(start: 1001, end: double.infinity, name: '4K'),
            ],
          );
        },
        home: const Splash(),
        scrollBehavior: const MaterialScrollBehavior().copyWith(
          dragDevices: {
            PointerDeviceKind.mouse,
            PointerDeviceKind.touch,
            PointerDeviceKind.stylus,
            PointerDeviceKind.unknown,
            PointerDeviceKind.trackpad
          },
        ),
      ),
    );
  }

  Future<void> _getDeviceInfo() async {
    DeviceInfoPlugin deviceInfo = DeviceInfoPlugin();
    if (kIsWeb) {
      WebBrowserInfo webBrowserInfo = await deviceInfo.webBrowserInfo;
    {} // Sensitive diagnostics omitted.
    {} // Sensitive diagnostics omitted.
      Constant.deviceName = webBrowserInfo.platform ?? '';

      /* <<<<<< Web DeviceId START >>>>>> */
      final cookies = html.document.cookie?.split('; ') ?? [];
      final deviceIdCookie = cookies.firstWhere(
        (cookie) => cookie.startsWith('device_id='),
        orElse: () => '',
      );

    {} // Sensitive diagnostics omitted.
      if (deviceIdCookie.isNotEmpty) {
    {} // Sensitive diagnostics omitted.
        Constant.currentDeviceId = deviceIdCookie.split('=')[1];
      } else {
        final uuid = const Uuid().v4();
        final generatedDeviceId = Utils.sha256ofString(uuid);
    {} // Sensitive diagnostics omitted.
    {} // Sensitive diagnostics omitted.
        html.document.cookie =
            'device_id=$generatedDeviceId; path=/; max-age=31536000'; // 1 year
        Constant.currentDeviceId = generatedDeviceId;
      }
      /* <<<<<< Web DeviceId END >>>>>> */
    } else {
      if (Platform.isAndroid) {
        AndroidDeviceInfo androidInfo = await deviceInfo.androidInfo;
        Constant.isTV =
            androidInfo.systemFeatures.contains('android.software.leanback');
    {} // Sensitive diagnostics omitted.
    {} // Sensitive diagnostics omitted.
        Constant.deviceName = "${androidInfo.brand} ${androidInfo.product}";
        TvPreviewPreferences.instance.setLowMemory(androidInfo.isLowRamDevice);
      } else if (Platform.isIOS) {
        IosDeviceInfo iosInfo = await deviceInfo.iosInfo;
    {} // Sensitive diagnostics omitted.
        Constant.deviceName = iosInfo.utsname.machine;
      }

      /* <<<<<< DeviceId START >>>>>> */
      try {
        String consistentUdid = await FlutterUdid.consistentUdid;
        String udid = await FlutterUdid.udid;
    {} // Sensitive diagnostics omitted.
    {} // Sensitive diagnostics omitted.
        Constant.currentDeviceId = consistentUdid;
      } on PlatformException catch (e) {
    {} // Sensitive diagnostics omitted.
      }
      /* <<<<<< DeviceId END >>>>>> */
    }
    {} // Sensitive diagnostics omitted.
  }
}

