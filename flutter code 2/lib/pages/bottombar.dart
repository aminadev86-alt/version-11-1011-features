import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';

import '../pages/mydownloads.dart';
import '../main.dart';
import '../pages/find.dart';
import '../pages/home.dart';
import '../pages/myspace.dart';
import '../pages/nointernet.dart';
import '../provider/bottombarprovider.dart';
import '../provider/connectivityprovider.dart';
import '../provider/generalprovider.dart';
import '../provider/homeprovider.dart';
import '../provider/profileprovider.dart';
import '../provider/sectiondataprovider.dart';
import '../routes/routes_constant.dart';
import '../utils/color.dart';
import '../utils/constant.dart';
import '../utils/loadingoverlay.dart';
import '../utils/sharedpre.dart';
import '../utils/utils.dart';

class Bottombar extends StatefulWidget {
  const Bottombar({super.key});

  @override
  State<Bottombar> createState() => BottombarState();
}

class BottombarState extends State<Bottombar> with RouteAware {
  late SectionDataProvider sectionDataProvider;
  late ConnectivityProvider connectivityProvider;
  late GeneralProvider generalProvider;
  late HomeProvider homeProvider;
  late BottombarProvider bottombarProvider;
  SharedPre sharedPre = SharedPre();
  DateTime? currentBackPressTime;

  final _homeKey = GlobalKey<HomeState>();
  List<Widget> widgetOptions = <Widget>[];

  /* Notification CLICK START ************** */
  void _handleNotificationOpened(OSNotificationClickEvent result) {
    /* id, video_type, type_id */

    printLog(
      "_handleNotificationOpened additionalData ===> ${result.notification.additionalData.toString()}",
    );
    printLog(
      "_handleNotificationOpened video_id =========> ${result.notification.additionalData?['id']}",
    );
    printLog(
      "_handleNotificationOpened sub_video_type ===> ${result.notification.additionalData?['sub_video_type']}",
    );
    printLog(
      "_handleNotificationOpened video_type =======> ${result.notification.additionalData?['video_type']}",
    );
    printLog(
      "_handleNotificationOpened type_id ==========> ${result.notification.additionalData?['type_id']}",
    );

    if (result.notification.additionalData?['id'] != null &&
        result.notification.additionalData?['sub_video_type'] != null &&
        result.notification.additionalData?['video_type'] != null &&
        result.notification.additionalData?['type_id'] != null) {
      String? videoID =
          result.notification.additionalData?['id'].toString() ?? "";
      String? subVideoType =
          result.notification.additionalData?['sub_video_type'].toString() ??
          "";
      String? videoType =
          result.notification.additionalData?['video_type'].toString() ?? "";
      String? typeID =
          result.notification.additionalData?['type_id'].toString() ?? "";
      printLog("videoID =======> $videoID");
      printLog("subVideoType ==> $subVideoType");
      printLog("videoType =====> $videoType");
      printLog("typeID ========> $typeID");

      Utils.openDetails(
        context: context,
        videoId: int.parse(videoID),
        subVideoType: int.parse(subVideoType),
        videoType: int.parse(videoType),
        typeId: int.parse(typeID),
        newPage: (int.parse(videoType) == Constant.shortsContentType)
            ? RoutesConstant.clipsEpisodesPage
            : RoutesConstant.contentDetailsPage,
        oldPage: '',
        reqText: '',
      );
    }
  }
  /* **************** Notification CLICK END */

  @override
  void didChangeDependencies() {
    routeObserver.subscribe(this, ModalRoute.of(context)!);
    super.didChangeDependencies();
  }

  @override
  void didPopNext() {
    printLog(
      "didPopNext bottomNavIndex ===> ${bottombarProvider.bottomNavIndex}",
    );
    super.didPopNext();
  }

  @override
  void initState() {
    super.initState();
    homeProvider = Provider.of<HomeProvider>(context, listen: false);
    bottombarProvider = Provider.of<BottombarProvider>(context, listen: false);
    printLog(
      "initState bottomNavIndex ===> ${bottombarProvider.bottomNavIndex}",
    );
    generalProvider = Provider.of<GeneralProvider>(context, listen: false);
    connectivityProvider = Provider.of<ConnectivityProvider>(
      context,
      listen: false,
    );
    sectionDataProvider = Provider.of<SectionDataProvider>(
      context,
      listen: false,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      printLog("initState isOnline ===> ${connectivityProvider.isOnline}");
      _getData();
      /* Check Internet Connection */
      connectivityProvider.connectivity.onConnectivityChanged.listen(
        (results) {
          printLog('connectivityResult names =======> ${results.map((e) => e.name).join(", ")}');
          final hasConnection = results.any(
            (result) => result == ConnectivityResult.mobile ||
                result == ConnectivityResult.wifi ||
                result == ConnectivityResult.ethernet,
          );

          // --- OFFLINE ---
          if (!hasConnection) {
            if (!mounted) return;
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(
                builder: (BuildContext context) => const NoInternet(),
              ),
              (Route<dynamic> route) => false,
            );
            return;
          }
        },
      );
    });
  }

  Future<void> _getData() async {
    printLog("_getData isOnline ===> ${connectivityProvider.isOnline}");
    final profileProvider = Provider.of<ProfileProvider>(
      context,
      listen: false,
    );
    if (connectivityProvider.isOnline) {
      if (!mounted) return;
      await generalProvider.getGeneralsetting(context);

      /* On Notification Click */
      if (!kIsWeb) {
        OneSignal.Notifications.addClickListener(_handleNotificationOpened);
      }

      widgetOptions = <Widget>[
        Home(key: _homeKey, pageName: ""),
        const Find(viewFrom: ""),
        const MyDownloads(viewFrom: RoutesConstant.homePage),
        const MySpace(),
      ];
      printLog('_getData widgetOptions ===> ${widgetOptions.length}');

      if (!mounted) return;
      if (Constant.userID != null) {
        await profileProvider.getProfile(context);
      } else {
        Utils.updatePremium("0");
        Utils.loadAds(context);
      }
    }

    if (!mounted) return;
    setState(() {});
  }

  Future<void> _onItemTapped(int index) async {
    if (index == 2) {
      if (Constant.userID == null) {
        await Utils.openLogin(context: context, newPage: "");
        return;
      }
      if (Constant.userIsKid == true) return;
    }
    if (!mounted || index >= widgetOptions.length) return;
    FocusScope.of(context).unfocus();
    if (index == 0 && bottombarProvider.bottomNavIndex == 0) {
      final home = _homeKey.currentState;
      if (home != null) {
        await home.returnToHome();
        return;
      }
    }
    await bottombarProvider.setBottomNavIndex(index);
  }

  Future<void> getHomeTabData() async {
    sectionDataProvider.setLoading(true);
    await sectionDataProvider.getSectionBanner("0", "1");
    await sectionDataProvider.getSectionList("0", "1", 1);
  }

  @override
  void dispose() {
    routeObserver.unsubscribe(this);
    LoadingOverlay().hide();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        onBackPressed(didPop);
      },
      child: _buildOnlinePage(),
    );
  }

  Widget _buildOnlinePage() {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: Consumer<BottombarProvider>(
        builder: (context, bottombarProvider, child) {
          return (widgetOptions.isEmpty)
              ? const SizedBox.shrink()
              : Center(child: widgetOptions[bottombarProvider.bottomNavIndex.clamp(0, widgetOptions.length - 1).toInt()]);
        },
      ),
      bottomNavigationBar: MediaQuery.viewInsetsOf(context).bottom > 0
          ? null
          : Consumer<BottombarProvider>(
        builder: (context, bottombarProvider, child) {
          return Visibility(
            visible: bottombarProvider.isShowBottombar,
            maintainAnimation: true,
            maintainState: true,
            child: AnimatedOpacity(
              opacity: bottombarProvider.isShowBottombar ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 800),
              curve: Curves.easeInOut,
              child: BottomNavigationBar(
                  elevation: 0,
                  showSelectedLabels: false,
                  showUnselectedLabels: false,
                  currentIndex: bottombarProvider.bottomNavIndex.clamp(0, 3).toInt(),
                  backgroundColor: appBgColor,
                  landscapeLayout: BottomNavigationBarLandscapeLayout.centered,
                  type: BottomNavigationBarType.fixed,
                  selectedItemColor: colorPrimary,
                  unselectedItemColor: descTextColor,
                  iconSize: 22,
                  items: const [
                    BottomNavigationBarItem(icon: Icon(Icons.home_outlined),
                      activeIcon: Icon(Icons.home_rounded), label: 'Home'),
                    BottomNavigationBarItem(icon: Icon(Icons.search),
                      label: 'Search'),
                    BottomNavigationBarItem(icon: Icon(Icons.download_outlined),
                      label: 'Downloads'),
                    BottomNavigationBarItem(icon: Icon(Icons.person_outline),
                      label: 'My Space'),
                  ],
                  onTap: _onItemTapped,
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> onBackPressed(bool didPop) async {
    if (didPop) return;
    if (bottombarProvider.bottomNavIndex == 0) {
      final home = _homeKey.currentState;
      if (home != null && home.showingCategory) {
        await home.returnToHome();
        return;
      }
      DateTime now = DateTime.now();
      if (currentBackPressTime == null ||
          now.difference(currentBackPressTime!) > const Duration(seconds: 2)) {
        currentBackPressTime = now;
        Utils.showSnackbar(context, "", "exit_warning", true);
        return;
      }
      SystemNavigator.pop();
    } else {
      _onItemTapped(0);
    }
  }
}
