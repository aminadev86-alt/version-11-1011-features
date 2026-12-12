import 'dart:async';
import 'package:enjogerere/services/tv_presentation.dart';
import 'package:enjogerere/widget/tv_glass_surface.dart';
import 'package:enjogerere/pages/confirmactiondialog.dart';
import 'package:enjogerere/provider/generalprovider.dart';
import 'package:enjogerere/provider/homeprovider.dart';

import 'package:enjogerere/provider/sectiondataprovider.dart';
import 'package:enjogerere/utils/constant.dart';
import 'package:enjogerere/utils/color.dart';
import 'package:enjogerere/utils/sharedpre.dart';
import 'package:enjogerere/widget/mypagebuilder.dart';
import 'package:enjogerere/utils/utils.dart';
import 'package:enjogerere/widget/sidemenu.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:sidebarx/sidebarx.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:provider/provider.dart';

class Home extends StatefulWidget {
  final String? pageName;
  const Home({super.key, required this.pageName});

  @override
  State<Home> createState() => HomeState();
}

class HomeState extends State<Home> {
  late HomeProvider homeProvider;
  late SectionDataProvider sectionDataProvider;
  // final _controller = SidebarXController(
  //     selectedIndex: Constant.userID == null ? 2 : 3, extended: true);
  final FirebaseAuth auth = FirebaseAuth.instance;
  SharedPre sharedPref = SharedPre();
  String? currentPage;

  @override
  void initState() {
    homeProvider = Provider.of<HomeProvider>(context, listen: false);
    sectionDataProvider =
        Provider.of<SectionDataProvider>(context, listen: false);
    currentPage = widget.pageName ?? "";
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if(mounted)_getData();
    });
    if (!kIsWeb) {
      OneSignal.Notifications.addClickListener(_handleNotificationOpened);
    }
  }

  // What to do when the user opens/taps on a notification
  Future<void> _handleNotificationOpened(
      OSNotificationClickEvent result) async {
    /* id, video_type, type_id, user_id */
    {} // Sensitive diagnostics omitted.
    {} // Sensitive diagnostics omitted.
    // Notification payloads may navigate, but never authenticate an account.

    {} // Sensitive diagnostics omitted.
    {} // Sensitive diagnostics omitted.
    {} // Sensitive diagnostics omitted.
    {} // Sensitive diagnostics omitted.

    if (result.notification.additionalData != null &&
        result.notification.additionalData?['id'] != null &&
        result.notification.additionalData?['upcoming_type'] != null &&
        result.notification.additionalData?['video_type'] != null &&
        result.notification.additionalData?['type_id'] != null) {
      String? videoID =
          result.notification.additionalData?['id'].toString() ?? "";
      String? subVideoType =
          result.notification.additionalData?['upcoming_type'].toString() ?? "";
      String? videoType =
          result.notification.additionalData?['video_type'].toString() ?? "";
      String? typeID =
          result.notification.additionalData?['type_id'].toString() ?? "";
    {} // Sensitive diagnostics omitted.
    {} // Sensitive diagnostics omitted.
    {} // Sensitive diagnostics omitted.
    {} // Sensitive diagnostics omitted.

      final parsedVideo = int.tryParse(videoID);
      final parsedSubType = int.tryParse(subVideoType);
      final parsedType = int.tryParse(videoType);
      final parsedTypeId = int.tryParse(typeID);
      if (parsedVideo == null || parsedSubType == null || parsedType == null || parsedTypeId == null) return;
      homeProvider.controller.selectIndex(0);
      if (!mounted) return;
      Utils.openDetails(
        context: context,
        controller: homeProvider.controller,
        videoId: parsedVideo,
        subVideoType: parsedSubType,
        videoType: parsedType,
        typeId: parsedTypeId,
      );
    }
  }

  Future<void> _getData() async {
    Utils.getCurrencySymbol();
    final generalProvider =
        Provider.of<GeneralProvider>(context, listen: false);
    final before=Constant.userID;final restoredUser=await sharedPref.read("userid");
    if(!mounted||Constant.userID!=before)return;
    Constant.userID=restoredUser;
    {} // Sensitive diagnostics omitted.
    final kids=await sharedPref.read('userIsKid');
    if(!mounted)return;
    if(kids=='0'||kids=='1')Constant.userIsKid=kids=='1';
    final restored=await homeProvider.restoreSectionType();
    if(!mounted)return;
    if(restored)unawaited(getTabData(homeProvider.homePageIndex));
    await homeProvider.getSectionType();
    if(!mounted)return;

    if (!homeProvider.loading) {
      if (homeProvider.sectionTypeModel.status == 200 &&
          homeProvider.sectionTypeModel.result != null) {
        if ((homeProvider.sectionTypeModel.result?.length ?? 0) > 0) {
          if(!restored)getTabData(homeProvider.homePageIndex);
        }
      }
    }

    Future.delayed(Duration.zero).then((value) {
      if (!mounted) return;
      setState(() {});
    });
    generalProvider.getGeneralsetting();
  }

  Future<void> setSelectedTab(int tabPos) async {
    if (!mounted) return;
    homeProvider.setSelectedTab(tabPos);
    {} // Sensitive diagnostics omitted.
    sectionDataProvider.setTabPosition(tabPos);
  }

  Future<void> getTabData(int position) async {
    final items = homeProvider.sectionTypeModel.result ?? [];
    if (!mounted || position < 0 || position >= items.length) return;
    final id = items[position].id;
    sectionDataProvider.setTabPosition(position);
    await sectionDataProvider.loadCatalogue(id, id == 0 ? '1' : '2',
        includeShelves: (Constant.userID ?? '').trim().isNotEmpty);
  }

  @override
  void dispose() {
    if(!kIsWeb)OneSignal.Notifications.removeClickListener(_handleNotificationOpened);
    super.dispose();
  }

  bool _exitDialogOpen=false;
  Future<void> _showExitDialog(BuildContext context) async {
    if(_exitDialogOpen)return;
    _exitDialogOpen=true;
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => ConfirmActionDialog(
        title: "exit_app_title",
        subtitle: "exit_app_subtitle",
        icon: Icons.exit_to_app,
        onConfirm: () {
          SystemNavigator.pop();
        },
      ),
    );
    _exitDialogOpen=false;
    if (mounted) {
      homeProvider.setSidebarExpanded(1);
      homeProvider.setContentFocusNode();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        backgroundColor: tvUiColor(context,'background',appBgColor),
        body: Selector<
            HomeProvider,
            ({
              SidebarXController controller,
              int isSidebarExpanded,
              int selectedIndex,
              int homePageIndex,
              FocusNode contentFocusNode,
              FocusNode sidebarFocusNode,
            })>(
          selector: (context, provider) => (
            controller: provider.controller,
            isSidebarExpanded: provider.isSidebarExpanded,
            selectedIndex: provider.selectedIndex,
            homePageIndex: provider.homePageIndex,
            contentFocusNode: provider.contentFocusNode,
            sidebarFocusNode: provider.sidebarFocusNode,
          ),
          builder: (context, state, _) {
            final controller = state.controller;
            final isSidebarExpanded = state.isSidebarExpanded;
            final selectedIndex = controller.selectedIndex;
            final homePageIndex = state.homePageIndex;
            final contentFocusNode = state.contentFocusNode;
            final sidebarFocusNode = state.sidebarFocusNode;

            final viewport = MediaQuery.sizeOf(context);
            final safeX = viewport.width * .05;
            final safeY = viewport.height * .05;
            final pages = homeProvider.sectionTypeModel.result ?? [];
            final name = selectedIndex >= 0 && selectedIndex < pages.length
                ? pages[selectedIndex].name
                : 'Home';
            final isBrowse = !const {
              'Search',
              'My Profile',
              'Subscribe',
              'Subscription',
              'Watchlist',
              'Store',
              'Settings'
            }.contains(name);
            final atHome = controller.selectedIndex == homePageIndex ||
                homePageIndex < 0 ||
                homePageIndex >= pages.length;
            return PopScope(
              canPop: false,
              onPopInvokedWithResult: (didPop, result) {
                if (!didPop) {
                  if (homeProvider.isSidebarExpanded == 0) {
                    homeProvider.setSidebarExpanded(1);
                    homeProvider.setContentFocusNode();
                  } else if (name == 'Watchlist') {
                    homeProvider.setSidebarExpanded(0);
                    WidgetsBinding.instance.addPostFrameCallback((_){if(mounted&&homeProvider.isSidebarExpanded==0)homeProvider.setSidebarFocusNode();});
                  } else if (homeProvider.tvHeaderFocused && atHome) {
                    homeProvider.setTVHeaderFocus(false);
                    homeProvider.setContentFocusNode();
                  } else if (homeProvider.tvHeaderFocused) {
                    homeProvider.setTVHeaderFocus(false);
                    homeProvider.setSelectedTab(homePageIndex);
                    controller.selectIndex(homePageIndex);
                    homeProvider.setTVBrowseFocus(-1,-1,showHero:true);
                    homeProvider.setSidebarExpanded(1);
                    getTabData(homePageIndex);
                    homeProvider.setContentFocusNode();
                  } else if (isBrowse &&
                      (!homeProvider.showBanner ||
                          homeProvider.homeFocusedIndex != -1 ||
                          homeProvider.sectionItemFocusedIndex != -1)) {
                    homeProvider.setTVBrowseFocus(-1,-1,showHero:true);
                    homeProvider.setSidebarExpanded(1);homeProvider.setContentFocusNode();
                  } else if (atHome) {
                    homeProvider.setSidebarExpanded(2);
                    _showExitDialog(context);
                  } else {
                    final bool isAlreadyLoaded = (sectionDataProvider
                                .lastTabPosition ==
                            homePageIndex) &&
                        (sectionDataProvider.sectionListModel.result != null &&
                            sectionDataProvider
                                .sectionListModel.result!.isNotEmpty);

                    homeProvider.setSelectedTab(homePageIndex);
                    homeProvider.setFocusedSectionIndex(0);
                    controller.selectIndex(homePageIndex);
                    if (!isAlreadyLoaded) {
                      homeProvider.clearLoadedData();
                      sectionDataProvider.clearLoadedData();
                      getTabData(homePageIndex);
                    }
                    homeProvider.setContentFocusNode();
                  }
                } else {
                  homeProvider.setSidebarExpanded(1);
                }
              },
              child: SafeArea(
                child: Stack(
                  children: [
                    /// 🔹 MAIN CONTENT (FULL SCREEN)
                    AnimatedPositioned(
                      duration:MediaQuery.disableAnimationsOf(context)?Duration.zero:const Duration(milliseconds:180),
                      top:0,right:0,bottom:0,
                      left:0,
                      child: Focus(
                        focusNode: contentFocusNode,
                        autofocus: true,
                        onFocusChange: (hasFocus) {
                          if (hasFocus && homeProvider.isSidebarExpanded != 0) {
                            homeProvider.setSidebarExpanded(1);
                            homeProvider.setFocused(-1);
                          }
                        },
                        child: MyPageBuilder(
                          controller: controller,
                        ),
                      ),
                    ),

                    /// 🔹 SIDEBAR (OVERLAY)
                    if (name != 'Login' && ModalRoute.of(context)?.isCurrent != false && (isSidebarExpanded == 0 || (isBrowse && isSidebarExpanded == 1)))
                      Positioned(
                        left:0,
                        top:0,
                        bottom:0,
                        child: Focus(
                          focusNode: sidebarFocusNode,
                          onFocusChange: (hasFocus) {
                            if (hasFocus) {
                              homeProvider.setSidebarExpanded(0);
                              homeProvider.setFocused(selectedIndex);
                            } else {
                              homeProvider.setFocused(-1);
                            }
                          },
                          child: AnimatedContainer(
                            duration: MediaQuery.disableAnimationsOf(context)
                                ? Duration.zero
                                : const Duration(milliseconds: 180),
                            curve: Curves.easeOut,
                            width:40,
                            child:OverflowBox(alignment:Alignment.topLeft,minWidth:0,maxWidth:220,
                              child:SizedBox(width:isSidebarExpanded==0?220:40,
                                child:DecoratedBox(
                                  key:const ValueKey('tv-navigation-glass'),
                                  decoration:BoxDecoration(gradient:LinearGradient(colors:isSidebarExpanded==0?const [Color(0xf508101b),Color(0xe608101b),Color(0x0008101b)]:const [Colors.transparent,Colors.transparent,Colors.transparent],stops:const [0,.46,1])),
                              child:Padding(padding:EdgeInsets.only(left:8,top:safeY,bottom:safeY),child:SideMenu(
                                controller: controller,
                                isExpanded: isSidebarExpanded == 0,
                              )))),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ));
  }
}

