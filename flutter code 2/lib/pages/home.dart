import '../widget/phone_poster_badge.dart';
import 'dart:async';
import 'dart:io';

import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../model/content_title_identity.dart';
import 'package:flutter/services.dart';
import 'package:percent_indicator/linear_percent_indicator.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../model/playermodel.dart';
import '../pages/sectionviewall.dart';
import '../pages/contentbyid.dart';
import '../pages/settings.dart';
import '../provider/bottombarprovider.dart';
import '../provider/connectivityprovider.dart';
import '../provider/profileprovider.dart';
import '../provider/sectionviewallprovider.dart';
import '../provider/videobyidprovider.dart';
import '../routes/routes_constant.dart';
import '../shimmer/shimmerutils.dart';
import '../utils/adhelper.dart';
import '../model/sectionlistmodel.dart';
import '../model/sectiontypemodel.dart' as type;
import '../model/sectionlistmodel.dart' as list;
import '../model/sectionbannermodel.dart' as banner;
import '../utils/constant.dart';
import '../utils/phone_layout.dart';
import '../webservice/apiservices.dart';
import '../utils/dimens.dart';
import '../utils/loadingoverlay.dart';
import '../widget/myusernetworkimg.dart';
import '../widget/nodata.dart';
import '../provider/homeprovider.dart';
import '../provider/sectiondataprovider.dart';
import '../utils/color.dart';
import '../widget/myimage.dart';
import '../widget/mytext.dart';
import '../utils/utils.dart';
import '../widget/catalogue_detail_preview.dart';
import '../widget/mynetworkimg.dart';
import '../widget/ai_section_widget.dart';
import '../widget/content_section_widget.dart';
import '../widget/genre_language_section_widget.dart';
import '../widget/shorts_section_widget.dart';

class Home extends StatefulWidget {
  final String? pageName;
  const Home({super.key, required this.pageName});

  @override
  State<Home> createState() => HomeState();
}

class HomeState extends State<Home> {
  static final Set<String> _countedGreetingSessions = <String>{};
  bool _showGreeting = false;

  Future<void> _prepareGreeting() async {
    if (kIsWeb || Constant.isTV || Constant.userIsKid == true) return;
    final now = DateTime.now();
    final period = now.hour < 12 ? 'morning' : now.hour < 18 ? 'afternoon' : 'evening';
    final key = 'home_greeting_${Constant.userID ?? 'guest'}_${now.year}_${now.month}_${now.day}_$period';
    final prefs = await SharedPreferences.getInstance();
    final count = prefs.getInt(key) ?? 0;
    // Rebuilding or returning to Home during one app session must not consume another open.
    final alreadyCounted = _countedGreetingSessions.contains(key);
    if (!alreadyCounted && count < 2) {
      await prefs.setInt(key, count + 1);
      _countedGreetingSessions.add(key);
    }
    if (mounted) setState(() => _showGreeting = alreadyCounted || count < 2);
  }

  late HomeProvider homeProvider;
  late BottombarProvider bottombarProvider;
  late SectionDataProvider sectionDataProvider;
  late VideoByIDProvider videoByIDProvider;
  late ConnectivityProvider connectivityProvider;
  CarouselSliderController carouselController = CarouselSliderController();
  final nestedScrollController = ScrollController();
  String? currentPage, subscriptionStatus, continueWatchingStatus;
  bool _showAllShelves = false;
  bool get _posterFirst => !kIsWeb && !Constant.isTV && PhoneLayouts.posterFirst;

  Future<void> _nestedScrollListener() async {
    if (!nestedScrollController.hasClients) return;
    if ((_posterFirst && !_showAllShelves) ||
        sectionDataProvider.loadingSection || sectionDataProvider.loadMore) return;
    final position = nestedScrollController.position;
    if (position.hasContentDimensions &&
        position.maxScrollExtent > 0 &&
        position.extentAfter < 240 &&
        !position.outOfRange &&
        sectionDataProvider.isMorePage == true) {
      sectionDataProvider.setLoadMore(true);
      await _fetchSectionData(sectionDataProvider.currentPage);
    }
  }

  Future<void> _fetchSectionData(int? nextPage) async {
    printLog("_fetchSectionData nextPage  ========> $nextPage");
    printLog(
      "_fetchSectionData isMorePage  ======> ${sectionDataProvider.isMorePage}",
    );
    printLog(
      "_fetchSectionData currentPage ======> ${sectionDataProvider.currentPage}",
    );
    printLog(
      "_fetchSectionData totalPage   ======> ${sectionDataProvider.totalPage}",
    );

    await sectionDataProvider.getSectionList(
      (homeProvider.selectedIndex == -1)
          ? 0
          : (homeProvider
                    .sectionTypeModel
                    .result?[homeProvider.selectedIndex]
                    .id ??
                0),
      (homeProvider.selectedIndex == -1) ? "1" : "2",
      (nextPage ?? 0) + 1,
      fetchRemote: connectivityProvider.isOnline,
    );
    printLog(
      "sectionList length ==> ${sectionDataProvider.sectionList?.length}",
    );
    Future.delayed(Duration.zero).then((value) {
      if (!mounted) return;
      setState(() {});
    });
  }

  @override
  void initState() {
    super.initState();
    nestedScrollController.addListener(_nestedScrollListener);
    _prepareGreeting();
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: transparent,
        systemNavigationBarColor: appBgColor,
        statusBarBrightness: Brightness.dark,
        statusBarIconBrightness: Brightness.dark,
      ),
    );
    videoByIDProvider = Provider.of<VideoByIDProvider>(context, listen: false);
    connectivityProvider = Provider.of<ConnectivityProvider>(
      context,
      listen: false,
    );
    sectionDataProvider = Provider.of<SectionDataProvider>(
      context,
      listen: false,
    );
    bottombarProvider = Provider.of<BottombarProvider>(context, listen: false);
    homeProvider = Provider.of<HomeProvider>(context, listen: false);
    currentPage = widget.pageName ?? "";
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _getData();
    });
  }

  Future<void> _getData() async {
    if (!mounted) return;
    final settings = await Future.wait([
      Utils.configByStatus(status: Constant.subscriptionStatus),
      Utils.configByStatus(status: Constant.continueWatchingStatus),
    ]);
    if (!mounted) return;
    subscriptionStatus = settings[0];
    continueWatchingStatus = settings[1];

    Future<void>? firstFeed;
    void startFeed() {
      final sectionTypes = homeProvider.sectionTypeModel;
      if (!mounted ||
          firstFeed != null ||
          sectionTypes.status != 200 ||
          (sectionTypes.result?.isEmpty ?? true)) {
        return;
      }
      firstFeed = getTabData(-1, sectionTypes.result);
    }

    await homeProvider.getSectionType(
      fetchRemote: connectivityProvider.isOnline,
      onCachedSectionType: startFeed,
    );
    if (!mounted) return;
    startFeed();
    Future.delayed(Duration.zero).then((value) {
      if (!mounted) return;
      setState(() {});
    });
    await firstFeed;
    if (!mounted) return;
    if (connectivityProvider.isOnline) {
      await Future.wait([
        homeProvider.getGenres(),
        homeProvider.getChannel(),
        homeProvider.getLanguage(),
      ]);
    }
    Utils.getCurrencySymbol();
  }

  Future<void> setSelectedTab(int tabPos) async {
    printLog("setSelectedTab tabPos ====> $tabPos");
    if (!mounted) return;
    homeProvider.setSelectedTab(tabPos);
    printLog(
      "setSelectedTab selectedIndex ====> ${homeProvider.selectedIndex}",
    );
    printLog(
      "setSelectedTab lastTabPosition ====> ${sectionDataProvider.lastTabPosition}",
    );
    if (sectionDataProvider.lastTabPosition == tabPos) {
      return;
    } else {
      sectionDataProvider.setTabPosition(tabPos);
    }
  }

  Future<void> getTabData(
    int position,
    List<type.Result>? sectionTypeList,
  ) async {
    _showAllShelves = false;
    printLog("getTabData position ====> $position");
    try {
      await sectionDataProvider.clearOldData();
      sectionDataProvider.setLoading(true);
      await bottombarProvider.toggleVisibility(true);

      if (nestedScrollController.hasClients) {
        await nestedScrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 100),
          curve: Curves.linear,
        );
      }

      final isDefaultTab = position == -1;
      final tabId = isDefaultTab
          ? "0"
          : (sectionTypeList?[position].id ?? 0).toString();
      final type = isDefaultTab ? "1" : "2";

      // set selected tab index
      await setSelectedTab(isDefaultTab ? -1 : position);

      // parallel API calls
      await Future.wait([
        sectionDataProvider.getSectionBanner(
          tabId,
          type,
          fetchRemote: connectivityProvider.isOnline,
        ),
        sectionDataProvider.getSectionList(
          tabId,
          type,
          1,
          fetchRemote: connectivityProvider.isOnline,
        ),
      ]);
    } on Exception catch (e) {
      printLog("getTabData Error :====>  $e");
    }
  }

  Future<void> openDetailPage(
    int videoId,
    int subVideoType,
    int videoType,
    int typeId, {
    CatalogueDetailPreview? preview,
  }) async {
    printLog("videoId ========> $videoId");
    printLog("subVideoType ===> $subVideoType");
    printLog("videoType ======> $videoType");
    printLog("typeId =========> $typeId");
    // Let Home artwork finish while details are open. Defer auxiliary requests.
    try {
      ApiService.cancelTrackedRequests([
        'get_category',
        'get_channel',
        'get_language',
        'get_onboarding_screen',
        'general_setting',
      ]);
    } catch (e) {
      printLog('cancelTrackedRequests Exception ==> $e');
    }

    if (!mounted) return;
    AdHelper.checkAndShowAds(
      context: context,
      buttonKey: "",
      adType: Constant.rewardAdType,
      alwaysShowAd: false,
      showOnByClick: true,
      onAdComplete: () async {
        if (!mounted) return;
        Utils.openDetails(
          context: context,
          videoId: videoId,
          subVideoType: subVideoType,
          videoType: videoType,
          typeId: typeId,
          newPage: (videoType == Constant.shortsContentType)
              ? RoutesConstant.clipsEpisodesPage
              : RoutesConstant.contentDetailsPage,
          oldPage: '',
          reqText: '',
          preview: preview,
        );
      },
    );
  }

  /* ========= Open Player ========= */
  Future<void> openPlayer(
    String playType,
    int position,
    List<Datum>? continueWatchingList,
  ) async {
    printLog("position ==========> $position");

    /* CHECK SUBSCRIPTION */
    if (playType != "Trailer") {
      bool? isPrimiumUser = await Utils.checkSubsRentLogin(
        context: context,
        isPremium: continueWatchingList?[position].isPremium ?? 0,
        isBuy: continueWatchingList?[position].isBuy ?? 0,
        isRent: continueWatchingList?[position].isRent ?? 0,
        rentBuy: continueWatchingList?[position].rentBuy ?? 0,
        producerId: (continueWatchingList?[position].producerId ?? 0)
            .toString(),
        videoId: (continueWatchingList?[position].id ?? 0).toString(),
        rentPrice: (continueWatchingList?[position].price ?? 0).toString(),
        vTitle: (continueWatchingList?[position].name ?? 0).toString(),
        typeId: (continueWatchingList?[position].typeId ?? 0).toString(),
        vType: (continueWatchingList?[position].videoType ?? 0).toString(),
        subVideoType: (continueWatchingList?[position].subVideoType ?? 0)
            .toString(),
        rentProductId: (kIsWeb)
            ? (continueWatchingList?[position].webPriceId.toString() ?? '')
            : (Platform.isIOS
                  ? (continueWatchingList?[position].iosProductPackage
                            .toString() ??
                        '')
                  : (continueWatchingList?[position].androidProductPackage
                            .toString() ??
                        '')),
        newPage: '',
        oldPage: '',
        reqText: '',
      );
      printLog("isPrimiumUser =============> $isPrimiumUser");
      if (!isPrimiumUser) return;
    }
    /* CHECK SUBSCRIPTION */

    /* Set-up Quality URLs */
    Utils.setQualityURLs(
      video320: (continueWatchingList?[position].video320 ?? ""),
      video480: (continueWatchingList?[position].video480 ?? ""),
      video720: (continueWatchingList?[position].video720 ?? ""),
      video1080: (continueWatchingList?[position].video1080 ?? ""),
    );

    /* VdoCipher OTP */
    dynamic vdocipherDetails;
    if ((continueWatchingList?[position].videoUploadType ?? "") ==
            Constant.vdocipherPlayType &&
        playType != "Trailer") {
      if (!mounted) return;
      vdocipherDetails = await Utils.getVdoCipherOTP(
        context: context,
        videoId: (continueWatchingList?[position].episode != null)
            ? (continueWatchingList?[position].episode?.video320 ?? "")
            : (continueWatchingList?[position].video320 ?? ""),
      );
      printLog(
        "openPlayer vdocipherDetails ======> ${vdocipherDetails?.result?.otp}",
      );
    }
    /* VdoCipher OTP */

    PlayerModel playerModel = PlayerModel(
      playType:
          ((continueWatchingList?[position].videoType ?? 0) ==
                  Constant.showContentType ||
              (continueWatchingList?[position].subVideoType ?? 0) ==
                  Constant.showContentType)
          ? "Show"
          : "Video",
      isLive:
          ((continueWatchingList?[position].videoUploadType ?? "") ==
                  "live_stream_url" &&
              playType != "Trailer")
          ? true
          : false,
      videoId: (continueWatchingList?[position].id ?? 0),
      videoTitle: continueWatchingList?[position].name ?? "",
      videoType: continueWatchingList?[position].videoType ?? 0,
      subVideoType: continueWatchingList?[position].subVideoType ?? 0,
      typeId: continueWatchingList?[position].typeId ?? 0,
      episodeId: (continueWatchingList?[position].episode != null)
          ? (continueWatchingList?[position].episode?.id ?? 0)
          : 0,
      videoUrl: (continueWatchingList?[position].episode != null)
          ? (continueWatchingList?[position].episode?.video320 ?? "")
          : (continueWatchingList?[position].video320 ?? ""),
      cipherMediaDetails:
          (vdocipherDetails != null && vdocipherDetails.result != null)
          ? (vdocipherDetails.result)
          : null,
      trailerUrl: continueWatchingList?[position].trailerUrl ?? "",
      uploadType: continueWatchingList?[position].videoUploadType ?? "",
      videoThumb: continueWatchingList?[position].landscape ?? "",
      stopTime: continueWatchingList?[position].stopTime ?? 0,
      isPremium: continueWatchingList?[position].isPremium ?? 0,
      isBuy: continueWatchingList?[position].isBuy ?? 0,
      isRent: continueWatchingList?[position].isRent ?? 0,
      rentBuy: continueWatchingList?[position].rentBuy ?? 0,
      securityKey: "",
      securityIVKey: null,
      currentEpiPos: 0,
      episodeList: null,
    );
    if (!mounted) return;
    AdHelper.checkAndShowAds(
      context: context,
      buttonKey: "",
      adType: Constant.interstialAdType,
      alwaysShowAd: false,
      showOnByClick: true,
      onAdComplete: () async {
        dynamic isContinue = await Utils.openPlayer(
          context: context,
          playerModel: playerModel,
        );
        printLog("isContinue ===> $isContinue");
        if (isContinue != null && isContinue == true) {
          await getTabData(-1, homeProvider.sectionTypeModel.result);
          Future.delayed(Duration.zero).then((value) {
            if (!mounted) return;
            setState(() {});
          });
        }
      },
    );
  }
  /* ========= Open Player ========= */

  @override
  void dispose() {
    nestedScrollController.dispose();
    LoadingOverlay().hide();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (kIsWeb || Constant.isTV) return _buildScreen(context);
    return ValueListenableBuilder(
      valueListenable: PhoneLayouts.selected,
      builder: (context, _, child) => _buildScreen(context),
    );
  }

  bool get showingCategory => homeProvider.selectedIndex >= 0;

  Future<void> returnToHome() =>
      getTabData(-1, homeProvider.sectionTypeModel.result);

  Widget _buildScreen(BuildContext context) {
    return Consumer<HomeProvider>(
      builder: (context, provider, _) {
        final types = provider.sectionTypeModel.result;
        final index = provider.selectedIndex;
        final category = index >= 0 && index < (types?.length ?? 0)
            ? types![index].name
            : null;
        return Scaffold(
          backgroundColor: appBgColor,
          appBar: _buildAppBar(category),
          body: SafeArea(top: false, child: _buildPageUI()),
        );
      },
    );
  }

  AppBar _buildAppBar(String? category) {
    return AppBar(
      centerTitle: false,
      automaticallyImplyLeading: false,
      toolbarHeight: 46,
      titleSpacing: 10,
      backgroundColor: appBgColor,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: Container(
        height: kToolbarHeight,
        alignment: Alignment.centerLeft,
        padding: EdgeInsets.zero,
        child: MyImage(imagePath: "appicon.png"),
      ),
      title: category == null ? _buildAppBarSubscribeBtn() : Text(category,
          maxLines: 1, overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 16, color: titleTextColor)),
      actions: [
        if (category != null)
          IconButton(
            tooltip: 'Back to Home',
            icon: const Icon(Icons.arrow_back, color: titleTextColor),
            onPressed: returnToHome,
          )
        else
        Container(
          alignment: Alignment.centerLeft,
          margin: const EdgeInsets.only(right: 15),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            splashColor: transparent,
            highlightColor: transparent,
            onTap: () async {
              await Navigator.push(
                context,
                PageRouteBuilder(
                  pageBuilder: (context, animation, secondaryAnimation) {
                    return const Settings();
                  },
                  transitionsBuilder:
                      (context, animation, secondaryAnimation, child) {
                        return child;
                      },
                ),
              );
            },
            child: Consumer<ProfileProvider>(
              builder: (context, profileProvider, child) {
                if (profileProvider.profileModel.result != null &&
                    (profileProvider.profileModel.result?.length ?? 0) > 0) {
                  return Align(
                    alignment: Alignment.center,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(15),
                      clipBehavior: Clip.antiAliasWithSaveLayer,
                      child: (Constant.userIsKid == true)
                          ? MyImage(
                              imagePath: 'kids.png',
                              fit: BoxFit.cover,
                              width: 23,
                              height: 23,
                            )
                          : MyUserNetworkImage(
                              imageUrl:
                                  profileProvider
                                      .profileModel
                                      .result?[0]
                                      .image ??
                                  "",
                              fit: BoxFit.cover,
                              width: 23,
                              height: 23,
                            ),
                    ),
                  );
                } else {
                  return MyImage(
                    width: 20,
                    height: 20,
                    imagePath: "ic_stuff.png",
                    color: white,
                  );
                }
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAppBarSubscribeBtn() {
    return Consumer<ProfileProvider>(
      builder: (context, profileProvider, child) {
        final profile = profileProvider.profileModel.result?.firstOrNull;
        // Never advertise Subscribe to an already entitled account.
        if (Constant.userIsKid == false &&
            subscriptionStatus == "1" &&
            profile != null &&
            (profile.isBuy ?? 0) != 1) {
          return Container(
            alignment: Alignment.centerLeft,
            child: InkWell(
              borderRadius: BorderRadius.circular(40),
              onTap: () async {
                if (Constant.userID != null) {
                  Utils.openSubscription(
                    context: context,
                    oldPage: RoutesConstant.homePage,
                  );
                } else {
                  Utils.openLogin(context: context, newPage: "");
                }
              },
              child: FittedBox(
                child: Container(
                  height: 30,
                  alignment: Alignment.centerLeft,
                  decoration: Utils.subscribeGradBorderBG(
                    (profileProvider.profileModel.result != null &&
                        (profileProvider.profileModel.result?.length ?? 0) >
                            0 &&
                        (profileProvider.profileModel.result?[0].isBuy ?? 0) ==
                            1),
                    40,
                    1,
                  ),
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      if (profileProvider.profileModel.result != null &&
                          (profileProvider.profileModel.result?.length ?? 0) >
                              0 &&
                          (profileProvider.profileModel.result?[0].isBuy ??
                                  0) !=
                              1)
                        MyImage(
                          width: 15,
                          height: 15,
                          imagePath: "ic_subscribe.png",
                          withShaderMask: true,
                        ),
                      if (profileProvider.profileModel.result != null &&
                          (profileProvider.profileModel.result?.length ?? 0) >
                              0 &&
                          (profileProvider.profileModel.result?[0].isBuy ??
                                  0) !=
                              1)
                        const SizedBox(width: 4),
                      MyText(
                        color:
                            (profileProvider.profileModel.result != null &&
                                (profileProvider.profileModel.result?.length ??
                                        0) >
                                    0 &&
                                (profileProvider
                                            .profileModel
                                            .result?[0]
                                            .isBuy ??
                                        0) ==
                                    1)
                            ? white
                            : colorPrimary,
                        text:
                            (profileProvider.profileModel.result != null &&
                                (profileProvider.profileModel.result?.length ??
                                        0) >
                                    0 &&
                                (profileProvider
                                            .profileModel
                                            .result?[0]
                                            .isBuy ??
                                        0) ==
                                    1)
                            ? (profileProvider
                                      .profileModel
                                      .result?[0]
                                      .packageName ??
                                  "")
                            : "subscribe",
                        multilanguage:
                            (profileProvider.profileModel.result != null &&
                                (profileProvider.profileModel.result?.length ??
                                        0) >
                                    0 &&
                                (profileProvider
                                            .profileModel
                                            .result?[0]
                                            .isBuy ??
                                        0) ==
                                    1)
                            ? false
                            : true,
                        fontsizeNormal: 12,
                        fontsizeWeb: 15,
                        maxline: 1,
                        fontweight: FontWeight.w700,
                        textalign: TextAlign.start,
                        overflow: TextOverflow.ellipsis,
                        fontstyle: FontStyle.normal,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        } else {
          return const SizedBox.shrink();
        }
      },
    );
  }

  Widget _buildCatalogueRetry() {
    final online = connectivityProvider.isOnline;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              online ? 'Catalogue unavailable' : 'You are offline',
              style: const TextStyle(color: Colors.white, fontSize: 18),
            ),
            const SizedBox(height: 8),
            Text(
              online
                  ? 'No catalogue is available from the server yet. Please try again.'
                  : 'Reconnect to load the catalogue.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 16),
            TextButton(onPressed: _getData, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }

  Widget _buildPageUI() {
    if (homeProvider.loading) {
      return ShimmerUtils.buildHomeMobileShimmer(context);
    } else {
      if (homeProvider.sectionTypeModel.status == 200) {
        if (homeProvider.sectionTypeModel.result != null &&
            (homeProvider.sectionTypeModel.result?.length ?? 0) > 0) {
          return _buildHomeFeed();
        } else {
          return _buildCatalogueRetry();
        }
      } else {
        return _buildCatalogueRetry();
      }
    }
  }

  /* Type START ************** */
  Widget _buildCategoryButtons() {
    final types = homeProvider.sectionTypeModel.result ?? const <type.Result>[];
    final movies = types.indexWhere((type) {
      final name = type.name?.trim().toLowerCase();
      return name == 'movies' || name == 'movie';
    });
    final shows = types.indexWhere((type) {
      final name = type.name?.trim().toLowerCase();
      return name == 'tv shows' || name == 'tv show' || name == 'series';
    });
    if (movies < 0 && shows < 0) return const SizedBox.shrink();

    Widget button(String label, int index) => OutlinedButton(
      onPressed: () => getTabData(index, types),
      style: OutlinedButton.styleFrom(
        foregroundColor: titleTextColor,
        minimumSize: const Size(0, 30),
        padding: const EdgeInsets.symmetric(horizontal: 13),
        side: BorderSide(color: white.withValues(alpha: 0.24)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
        textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
      child: Text(label),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      child: Row(
        children: [
          if (shows >= 0) button('TV Shows', shows),
          if (movies >= 0 && shows >= 0) const SizedBox(width: 8),
          if (movies >= 0) button('Movies', movies),
        ],
      ),
    );
  }

  Widget _buildHomeFeed() {
    return RefreshIndicator(
      backgroundColor: appBgColor,
      color: colorPrimary,
      onRefresh: () async {
        final types = homeProvider.sectionTypeModel.result;
        final index = homeProvider.selectedIndex;
        if (index >= (types?.length ?? 0)) return;
        await getTabData(index, types);
      },
      child: Consumer<SectionDataProvider>(
        builder: (context, feed, _) {
          final hasShelves = feed.sectionList?.any((row) =>
              row.data?.isNotEmpty == true &&
              (row.videoType != Constant.continueWatchType ||
                  continueWatchingStatus == null || continueWatchingStatus == '1')) ?? false;
          final banners = feed.sectionBannerModel.status == 200
              ? feed.sectionBannerModel.result : null;
          final hasBanner = banners?.isNotEmpty == true;
          return CustomScrollView(
            key: const PageStorageKey<String>('phone-home-feed'),
            controller: nestedScrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              if (!showingCategory)
                SliverToBoxAdapter(child: _buildCategoryButtons()),
              if (feed.loadingBanner || hasBanner)
                SliverToBoxAdapter(
                  child: feed.loadingBanner
                      ? ShimmerUtils.bannerMobile(context)
                      : _mobileHomeBanner(banners),
                ),
              const SliverToBoxAdapter(
                child: SmartBannerAd(isSpacing: true, topSpace: 10, bottomSpace: 10),
              ),
              if (feed.loadingSection && !feed.loadMore && !hasShelves)
                SliverToBoxAdapter(child: sectionShimmer())
              else if (hasShelves)
                _buildSectionSlivers()
              else if (!hasBanner && !feed.loadingBanner)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: NoData(title: 'no_data', subTitle: 'no_video_show'),
                  ),
                ),
              if (_posterFirst && !_showAllShelves &&
                  ((feed.sectionList?.length ?? 0) > 3 || feed.isMorePage == true))
                SliverToBoxAdapter(
                  child: Center(
                    child: TextButton(
                      onPressed: () {
                        setState(() => _showAllShelves = true);
                        if ((feed.sectionList?.length ?? 0) <= 3 &&
                            feed.isMorePage == true && !feed.loadMore) {
                          feed.setLoadMore(true);
                          unawaited(_fetchSectionData(feed.currentPage));
                        }
                      },
                      child: const Text('Show more collections'),
                    ),
                  ),
                ),
              if (feed.loadMore)
                SliverToBoxAdapter(child: ShimmerUtils.sectionPortraitListView(context)),
              const SliverToBoxAdapter(child: SizedBox(height: 8)),
            ],
          );
        },
      ),
    );
  }

  /* **************** Type END */

  /* Banner START ************** */
  Widget _mobileHomeBanner(List<banner.Result>? sectionBannerList) {
    if ((sectionBannerList?.length ?? 0) == 0) return const SizedBox.shrink();
    final list = sectionBannerList!;
    const viewportFraction = 0.93;
    final bannerHeight = (MediaQuery.sizeOf(context).width * viewportFraction * 12 / 16)
        .clamp(180.0, 420.0)
        .toDouble();
    return SizedBox(
      height: bannerHeight,
      child: CarouselSlider.builder(
        itemCount: list.length,
        carouselController: carouselController,
        options: CarouselOptions(
          initialPage: 0,
          height: bannerHeight,
          enlargeCenterPage: false,
          enableInfiniteScroll: list.length > 1,
          autoPlay: false,
          autoPlayCurve: Curves.easeInOutCubic,
          autoPlayInterval: Duration(milliseconds: Constant.bannerDuration),
          autoPlayAnimationDuration: Duration(
            milliseconds: Constant.animationDuration,
          ),
          viewportFraction: viewportFraction,
          padEnds: true,
          onPageChanged: (val, _) async {
            sectionDataProvider.setCurrentBanner(val);
          },
        ),
        itemBuilder: (BuildContext context, int index, int pageViewIndex) {
          final item = list[index];
          final landscape = item.landscape?.trim() ?? '';
          final hasLandscape = landscape.isNotEmpty && !landscape.contains('no_img');
          final imageUrl = hasLandscape ? landscape : (list[index].thumbnail ?? '');
          final isLive =
              (list[index].videoUploadType ?? "") == "live_stream_url";
          return ClipRRect(
            borderRadius: BorderRadius.circular(16),
            clipBehavior: _posterFirst ? Clip.antiAlias : Clip.antiAliasWithSaveLayer,
            child: InkWell(
              focusColor: white,
              borderRadius: BorderRadius.circular(16),
              onTap: () {
                openDetailPage(
                  list[index].id ?? 0,
                  list[index].subVideoType ?? 0,
                  list[index].videoType ?? 0,
                  list[index].typeId ?? 0,
                );
              },
              child: Stack(
                fit: StackFit.expand,
                children: [
                  /* Poster image */
                  MyNetworkImage(
                    imageUrl: imageUrl,
                    width: MediaQuery.sizeOf(context).width * viewportFraction,
                    height: bannerHeight,
                    fit: hasLandscape ? BoxFit.cover : BoxFit.contain,
                  ),
                  /* Bottom gradient */
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.center,
                        colors: [
                          black.withValues(alpha: 0.88),
                          black.withValues(alpha: 0.68),
                          black.withValues(alpha: 0.20),
                          black.withValues(alpha: 0.10),
                          black.withValues(alpha: 0.08),
                          transparent,
                        ],
                        stops: const [0.0, 0.18, 0.38, 0.58, 0.75, 1.0],
                      ),
                    ),
                  ),
                  PhonePosterBadge(editorial: item.posterTag),
                  PhonePartMarker(title:item.name,explicitPart:item.contentPart,editorial:item.posterTag),
                  if (_showGreeting && !showingCategory)
                    Positioned(
                      top: 12,
                      left: 16,
                      right: 16,
                      child: IgnorePointer(
                        child: Center(child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(color: Colors.black.withValues(alpha: .5),
                            borderRadius: BorderRadius.circular(16)),
                          child: _buildHeroGreeting())),
                      ),
                    ),
                  /* Title + Metadata — bottom-left :: Action buttons — bottom-right */
                  Positioned(
                    left: 14,
                    right: 14,
                    bottom: 10,
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildBannerTitleArt(list[index]),
                              _buildBannerMetaRow(list[index]),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          children: [
                            if (!isLive) ...[
                              _buildBannerCircleBtn(
                                label: item.isBookmark == 1
                                    ? 'Remove from Watchlist' : 'Add to Watchlist',
                                iconPath: (list[index].isBookmark ?? 0) == 1
                                    ? "ic_tick.png"
                                    : "ic_plus.png",
                                onTap: () async {
                                  if (Constant.userID != null) {
                                    await sectionDataProvider.setBookMark(
                                      context,
                                      index,
                                    );
                                  } else {
                                    await Utils.openLogin(
                                      context: context,
                                      newPage: "",
                                    );
                                  }
                                },
                              ),
                              const SizedBox(height: 8),
                            ],
                            _buildBannerCircleBtn(
                              label: 'Open playback options',
                              iconPath: "ic_play.png",
                              onTap: () {
                                openDetailPage(
                                  list[index].id ?? 0,
                                  list[index].subVideoType ?? 0,
                                  list[index].videoType ?? 0,
                                  list[index].typeId ?? 0,
                                );
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeroGreeting() {
    return Consumer<ProfileProvider>(
      builder: (context, provider, _) {
        final hour = TimeOfDay.now().hour;
        final greeting = hour < 12
            ? 'Good morning'
            : hour < 18
                ? 'Good afternoon'
                : 'Good evening';
        final fullName = Constant.userID != null && Constant.userIsKid != true
            ? provider.profileModel.result?.firstOrNull?.fullName?.trim()
            : null;
        final firstName = fullName == null || fullName.isEmpty
            ? null
            : fullName.split(RegExp(r'\s+')).first;
        return Text(
          firstName == null ? greeting : '$greeting, $firstName',
          maxLines: 1,
          textAlign: TextAlign.center,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.w500,
            shadows: [Shadow(color: Colors.black87, blurRadius: 9)],
          ),
        );
      },
    );
  }

  Widget _buildBannerTitleArt(banner.Result item) {
    final name = ContentTitleIdentity.parse(item.name ?? '',explicitPart:item.contentPart).title;
    Widget textFallback() => name.isEmpty
        ? const SizedBox.shrink()
        : Text(
            name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w700,
              shadows: [Shadow(color: Colors.black87, blurRadius: 7)],
            ),
          );
    final id = item.id;
    final type = item.subVideoType == Constant.movieContentType ||
            item.subVideoType == Constant.showContentType
        ? item.subVideoType
        : item.videoType;
    final kind = type == Constant.showContentType
        ? 'series'
        : type == Constant.movieContentType ? 'movie' : null;
    final fallback = id != null && id > 0 && kind != null
        ? '${Constant.baseUrl}designed-title/$kind/$id.png?art=designed2'
        : null;
    final primary = item.titleLogoUrl?.trim().isNotEmpty == true
        ? item.titleLogoUrl
        : fallback;
    if (primary == null) return textFallback();
    final decodeHeight = (52 * MediaQuery.devicePixelRatioOf(context)).round();

    Widget artwork(String url, {String? alternate}) => Image.network(
      url,
      height: 52,
      cacheHeight: kIsWeb ? null : decodeHeight,
      fit: BoxFit.contain,
      alignment: Alignment.centerLeft,
      excludeFromSemantics: true,
      errorBuilder: (_, error, stack) => alternate == null || alternate == url
          ? textFallback()
          : artwork(alternate),
    );
    return artwork(primary, alternate: fallback);
  }

  Widget _buildBannerMetaRow(banner.Result item) {
    final parts = <String>[
      ...item.metadata.labels,
      ...?item.categoryName?.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty),
    ];
    if (parts.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(parts.join('  •  '), maxLines: 2, overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: Colors.white, fontSize: 12,
          fontWeight: FontWeight.w600,
          shadows: [Shadow(color: Colors.black, blurRadius: 6)])),
    );
  }

  Widget _buildBannerCircleBtn({
    required String label,
    required String iconPath,
    required VoidCallback onTap,
  }) {
    return IconButton(
      tooltip: label,
      onPressed: onTap,
      constraints: const BoxConstraints.tightFor(width: 48, height: 48),
      padding: const EdgeInsets.all(13),
      style: IconButton.styleFrom(
        backgroundColor: Colors.black.withValues(alpha: 0.56),
        foregroundColor: Colors.white,
        side: BorderSide(color: Colors.white.withValues(alpha: 0.34)),
        shape: const CircleBorder(),
      ),
      icon: MyImage(imagePath: iconPath, color: Colors.white),
    );
  }

  /* **************** Banner END */

  /* Sections START ************** */
  Widget _buildSectionSlivers() {
    final source = sectionDataProvider.sectionList;
    var selected = source;
    if (_posterFirst && !_showAllShelves && source != null) {
      final eligible = source.where((section) =>
          section.data?.isNotEmpty == true &&
          (section.videoType != Constant.continueWatchType ||
              continueWatchingStatus == null ||
              continueWatchingStatus == '1'));
      final visible = eligible.take(3).toList();
      if (!visible.any((section) => section.sectionType == Constant.aiContentType)) {
        final recommendation = eligible
            .where((section) => section.sectionType == Constant.aiContentType)
            .firstOrNull;
        if (recommendation != null) visible.add(recommendation);
      }
      selected = visible;
    }
    final sectionList = selected;
    return SliverPadding(
      padding: const EdgeInsets.only(top: 16),
      sliver: SliverList.builder(
        itemCount: sectionList?.length ?? 0,
        itemBuilder: (BuildContext context, int index) {
        if (sectionList?[index].data != null &&
            (sectionList?[index].data?.length ?? 0) > 0) {
          if (sectionList?[index].videoType == Constant.continueWatchType &&
              continueWatchingStatus != null &&
              continueWatchingStatus != "1") {
            return const SizedBox.shrink();
          }

          /* AI Recommendation Section */
          if ((sectionList?[index].sectionType ?? 0) ==
              Constant.aiContentType) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 25),
              child: AISectionWidget(
                section: sectionList![index],
                onItemTap: (datum, _) {
                  openDetailPage(
                    datum.id ?? 0,
                    datum.subVideoType ?? 0,
                    datum.videoType ?? 0,
                    datum.typeId ?? 0,
                    preview: _cataloguePreview(datum),
                  );
                },
                onViewAllTap: () async {
                  final sectionViewAllProvider =
                      Provider.of<SectionViewAllProvider>(
                        context,
                        listen: false,
                      );
                  if ((sectionList[index].viewAll ?? 0) == 1) {
                    sectionViewAllProvider.setLoading(true);
                    if (!context.mounted) return;
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => SectionViewAll(
                          appBarTitle: sectionList[index].title ?? "",
                          screenLayout: sectionList[index].screenLayout ?? "",
                          sectionId: sectionList[index].id ?? 0,
                          videoType: sectionList[index].videoType ?? 0,
                        ),
                      ),
                    );
                  }
                },
              ),
            );
          }
          /* ───────────────────────── */

          return Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildTitleViewAll(
                sectionList: sectionList,
                index: index,
                onViewAllClick: () async {
                  printLog("viewAll ====> ${sectionList?[index].viewAll}");
                  final sectionViewAllProvider =
                      Provider.of<SectionViewAllProvider>(
                        context,
                        listen: false,
                      );
                  if ((sectionList?[index].viewAll ?? 0) == 1) {
                    sectionViewAllProvider.setLoading(true);
                    if (!context.mounted) return;
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) {
                          return SectionViewAll(
                            sectionId: sectionList?[index].id ?? 0,
                            appBarTitle: sectionList?[index].title ?? "",
                            screenLayout:
                                sectionList?[index].screenLayout ?? "",
                            videoType: sectionList?[index].videoType ?? 0,
                          );
                        },
                      ),
                    );
                  }
                },
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: MediaQuery.of(context).size.width,
                height: getRemainingDataHeight(
                  sectionList?[index].videoType.toString() ?? "",
                  sectionList?[index].screenLayout ?? "",
                  sectionList,
                  index,
                ),
                child: setSectionData(sectionList: sectionList, index: index),
              ),
              SizedBox(height: index == (sectionList?.length ?? 0) - 1 ? 4 : 20),
            ],
          );
        } else {
          if ((sectionDataProvider.sectionBannerModel.result == null ||
                  (sectionDataProvider.sectionBannerModel.result?.length ??
                          0) ==
                      0) &&
              (sectionDataProvider.sectionList != null &&
                  (sectionDataProvider.sectionList?.length ?? 0) == 1) &&
              !sectionDataProvider.loadingBanner &&
              !sectionDataProvider.loadingSection) {
            return const Center(
              child: NoData(title: 'no_data', subTitle: 'no_video_show'),
            );
          } else {
            return const SizedBox.shrink();
          }
        }
        },
      ),
    );
  }

  Widget _buildTitleViewAll({
    required List<list.Result>? sectionList,
    required int index,
    required Function()? onViewAllClick,
  }) {
    return FittedBox(
      child: Container(
        padding: const EdgeInsets.only(left: 13, right: 13),
        child: InkWell(
          onTap: ((sectionList?[index].viewAll ?? 0) == 1)
              ? onViewAllClick
              : null,
          borderRadius: BorderRadius.circular(3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if ((sectionList?[index].videoType ?? 0) ==
                      Constant.channelType)
                    Container(
                      alignment: Alignment.centerRight,
                      height: 17,
                      width: 17,
                      margin: const EdgeInsets.only(right: 2),
                      child: MyImage(
                        imagePath: "ic_fire.png",
                        fit: BoxFit.contain,
                      ),
                    ),
                  if ((sectionList?[index].videoType ?? 0) ==
                      Constant.shortsContentType)
                    Container(
                      alignment: Alignment.centerRight,
                      height: 17,
                      width: 17,
                      margin: const EdgeInsets.only(right: 2),
                      child: MyImage(
                        imagePath: "ic_clips.png",
                        fit: BoxFit.contain,
                        color: colorAccent,
                      ),
                    ),
                  Container(
                    alignment: Alignment.centerLeft,
                    child: HomeShelfTitle(sectionList?[index].title ?? ''),
                  ),
                  if ((sectionList?[index].viewAll ?? 0) == 1)
                    Container(
                      alignment: Alignment.centerRight,
                      height: 20,
                      margin: const EdgeInsets.only(left: 5, top: 2),
                      padding: const EdgeInsets.all(5),
                      child: MyImage(
                        imagePath: "ic_viewall.png",
                        fit: BoxFit.contain,
                      ),
                    ),
                ],
              ),
              if ((sectionList?[index].shortTitle.toString() ?? "").isNotEmpty)
                Container(
                  alignment: Alignment.centerLeft,
                  child: MyText(
                    color: descTextColor,
                    text: sectionList?[index].shortTitle.toString() ?? "",
                    textalign: TextAlign.start,
                    fontsizeNormal: 12,
                    fontweight: FontWeight.w400,
                    fontsizeWeb: 16,
                    multilanguage: false,
                    maxline: 1,
                    overflow: TextOverflow.ellipsis,
                    fontstyle: FontStyle.normal,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget setSectionData({
    required List<list.Result>? sectionList,
    required int index,
  }) {
    /* screen_layout =>  landscape, big_landscape, index_landscape, portrait, big_portrait, index_portrait, 
                         square, category, language, channel */
    if ((sectionList?[index].screenLayout ?? "") == "landscape") {
      return _buildLandscapeUI(
        sectionList?[index].videoType,
        sectionList?[index].data,
        sectionList?[index].title ?? '',
      );
    } else if ((sectionList?[index].screenLayout ?? "") == "big_landscape") {
      return _buildLandscapeBigUI(
        sectionList?[index].videoType,
        sectionList?[index].data,
        sectionList?[index].title ?? '',
      );
    } else if ((sectionList?[index].screenLayout ?? "") == "index_landscape") {
      return _buildLandscapeIndexUI(
        sectionList?[index].videoType,
        sectionList?[index].data,
        sectionList?[index].title ?? '',
      );
    } else if ((sectionList?[index].screenLayout ?? "") == "portrait") {
      return _buildPortraitUI(
        sectionList?[index].videoType,
        sectionList?[index].data,
        sectionList?[index].title ?? '',
      );
    } else if ((sectionList?[index].screenLayout ?? "") == "big_portrait") {
      return _buildPortraitBigUI(
        sectionList?[index].videoType,
        sectionList?[index].data,
        sectionList?[index].title ?? '',
      );
    } else if ((sectionList?[index].screenLayout ?? "") == "index_portrait") {
      return _buildPortraitIndexUI(
        sectionList?[index].videoType,
        sectionList?[index].data,
        sectionList?[index].title ?? '',
      );
    } else if ((sectionList?[index].screenLayout ?? "") == "square") {
      return _buildSquareUI(
        sectionList?[index].videoType,
        sectionList?[index].data,
        sectionList?[index].title ?? '',
      );
    } else if ((sectionList?[index].screenLayout ?? "") == "shorts") {
      return _buildShortsUI(sectionList?[index].id, sectionList?[index].data);
    } else if ((sectionList?[index].screenLayout ?? "") == "category") {
      return _buildGenresUI(
        sectionList?[index].videoType,
        sectionList?[index].typeId ?? 0,
        sectionList?[index].data,
      );
    } else if ((sectionList?[index].screenLayout ?? "") == "language") {
      return _buildLanguageUI(
        sectionList?[index].videoType,
        sectionList?[index].typeId ?? 0,
        sectionList?[index].data,
      );
    } else if ((sectionList?[index].screenLayout ?? "") == "channel") {
      return _buildChannelUI(
        sectionList?[index].videoType,
        sectionList?[index].typeId ?? 0,
        sectionList?[index].data,
      );
    } else {
      return _buildLandscapeUI(
        sectionList?[index].videoType,
        sectionList?[index].data,
        sectionList?[index].title ?? '',
      );
    }
  }

  double getRemainingDataHeight(
    String? videoType,
    String? layoutType,
    List<list.Result>? sectionList,
    int index,
  ) {
    if (layoutType == "landscape" || layoutType == "index_landscape") {
      return Dimens.heightLand * (_posterFirst ? 1.18 : 1.0);
    } else if (layoutType == "big_landscape") {
      return Dimens.heightLandBig * (_posterFirst ? 1.18 : 1.0);
    } else if (layoutType == "portrait" || layoutType == "index_portrait") {
      return Dimens.heightPort * 1.18;
    } else if (layoutType == "big_portrait") {
      return Dimens.heightPortBig * 1.18;
    } else if (layoutType == "square") {
      return Dimens.heightSquare * (_posterFirst ? 1.18 : 1.0);
    } else if (layoutType == "shorts") {
      return ((sectionList?[index].data?.length ?? 0) < 4)
          ? (Dimens.heightShortsTotal)
          : (Dimens.heightShortsTotal * 2);
    } else if (layoutType == "category") {
      return Dimens.heightGen + 28;
    } else if (layoutType == "language") {
      return Dimens.heightLang + 28;
    } else if (layoutType == "channel") {
      return ((sectionList?[index].data?.length ?? 0) < 4)
          ? (Dimens.heightChannelTotal)
          : (Dimens.heightChannelTotal * 2);
    } else {
      return Dimens.heightLand * (_posterFirst ? 1.18 : 1.0);
    }
  }

  /* Continue Watching START ************** */
  Widget _buildContinueWatchingUI(
    int? videoType,
    int index,
    List<Datum>? sectionDataList,
  ) {
    if (videoType != Constant.continueWatchType) {
      if (sectionDataList?[index].isTitle == 0) {
        return const SizedBox.shrink();
      }
      return Container(
        padding: const EdgeInsets.fromLTRB(2, 2, 2, 2),
        alignment: Alignment.bottomLeft,
        clipBehavior: Clip.antiAliasWithSaveLayer,
        decoration: Utils.setGradTTBBGWithCenter(
          transparent,
          appBgColor.withValues(alpha: 0.1),
          appBgColor,
          0,
        ),
        child: MyText(
          color: white,
          multilanguage: false,
          text: sectionDataList?[index].name.toString() ?? "",
          fontsizeNormal: 13,
          fontweight: FontWeight.w600,
          fontsizeWeb: 15,
          maxline: 1,
          overflow: TextOverflow.ellipsis,
          textalign: TextAlign.start,
          fontstyle: FontStyle.normal,
        ),
      );
    }
    return Stack(
      alignment: Alignment.bottomCenter,
      children: [
        /* Bottom Gradient */
        Container(
          padding: const EdgeInsets.all(0),
          width: MediaQuery.of(context).size.width,
          height: Dimens.getBannerHeight(context),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.center,
              end: Alignment.bottomCenter,
              colors: [
                transparent,
                transparent,
                transparent,
                appBgColor.withValues(alpha: 0.1),
                appBgColor.withValues(alpha: 0.5),
                appBgColor.withValues(alpha: 0.9),
                appBgColor,
              ],
            ),
          ),
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.only(left: 8, bottom: 8, right: 8),
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () async {
                  openPlayer("ContinueWatch", index, sectionDataList);
                },
                child: Row(
                  children: [
                    MyImage(width: 20, height: 20, imagePath: "play.png"),
                    if (sectionDataList?[index].isTitle != 0)
                      const SizedBox(width: 10),
                    if (sectionDataList?[index].isTitle == 0)
                      const SizedBox.shrink()
                    else
                      Expanded(
                        child: Container(
                          alignment: Alignment.centerLeft,
                          child: MyText(
                            color: white,
                            multilanguage: false,
                            text: sectionDataList?[index].name.toString() ?? "",
                            fontsizeNormal: 12,
                            fontweight: FontWeight.w600,
                            fontsizeWeb: 14,
                            maxline: 1,
                            overflow: TextOverflow.ellipsis,
                            textalign: TextAlign.start,
                            fontstyle: FontStyle.normal,
                            isShadowText: true,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Container(
              constraints: BoxConstraints(
                minWidth: MediaQuery.of(context).size.width,
              ),
              padding: const EdgeInsets.all(0),
              child: LinearPercentIndicator(
                padding: const EdgeInsets.all(0),
                barRadius: const Radius.circular(2),
                lineHeight: 4,
                percent: Utils.getPercentage(
                  (sectionDataList?[index].episode != null)
                      ? (sectionDataList?[index].episode?.videoDuration ?? 0)
                      : (sectionDataList?[index].videoDuration ?? 0),
                  sectionDataList?[index].stopTime ?? 0,
                ),
                backgroundColor: secProgressColor,
                progressColor: colorPrimary,
              ),
            ),
          ],
        ),
      ],
    );
  }
  /* **************** Continue Watching END */

  CatalogueDetailPreview? _cataloguePreview(Datum datum) {
    final title = datum.name?.trim() ?? '';
    if (title.isEmpty) return null;
    return CatalogueDetailPreview(
      title: title,
      description: datum.description?.trim() ?? '',
    );
  }

  Widget _buildLandscapeUI(int? videoType, List<Datum>? sectionDataList, [String? sectionTitle]) {
    return ContentSectionWidget(
      items: sectionDataList,
      sectionTitle: sectionTitle,
      posterFirst: _posterFirst,
      showVjBadge: sectionDataProvider.showHomeVjBadge,
      layout: ContentCardLayout.landscape,
      showScrollArrows: false,
      horizontalPadding: 14,
      onItemTap: (datum, index) {
        printLog("Clicked on index ==> $index");
        openDetailPage(
          datum.id ?? 0,
          datum.subVideoType ?? 0,
          datum.videoType ?? 0,
          datum.typeId ?? 0,
          preview: _cataloguePreview(datum),
        );
      },
      continueWatchingBuilder: (datum, index) =>
          _buildContinueWatchingUI(videoType, index, sectionDataList),
    );
  }

  Widget _buildLandscapeIndexUI(int? videoType, List<Datum>? sectionDataList, [String? sectionTitle]) {
    return ContentSectionWidget(
      items: sectionDataList,
      sectionTitle: sectionTitle,
      posterFirst: _posterFirst,
      showVjBadge: sectionDataProvider.showHomeVjBadge,
      layout: ContentCardLayout.indexLandscape,
      showScrollArrows: false,
      horizontalPadding: 14,
      onItemTap: (datum, index) {
        printLog("Clicked on index ==> $index");
        openDetailPage(
          datum.id ?? 0,
          datum.subVideoType ?? 0,
          datum.videoType ?? 0,
          datum.typeId ?? 0,
          preview: _cataloguePreview(datum),
        );
      },
    );
  }

  Widget _buildLandscapeBigUI(int? videoType, List<Datum>? sectionDataList, [String? sectionTitle]) {
    return ContentSectionWidget(
      items: sectionDataList,
      sectionTitle: sectionTitle,
      posterFirst: _posterFirst,
      showVjBadge: sectionDataProvider.showHomeVjBadge,
      layout: ContentCardLayout.bigLandscape,
      showScrollArrows: false,
      horizontalPadding: 14,
      onItemTap: (datum, index) {
        printLog("Clicked on index ==> $index");
        openDetailPage(
          datum.id ?? 0,
          datum.subVideoType ?? 0,
          datum.videoType ?? 0,
          datum.typeId ?? 0,
          preview: _cataloguePreview(datum),
        );
      },
      continueWatchingBuilder: (datum, index) =>
          _buildContinueWatchingUI(videoType, index, sectionDataList),
    );
  }

  Widget _buildPortraitUI(int? videoType, List<Datum>? sectionDataList, [String? sectionTitle]) {
    return ContentSectionWidget(
      items: sectionDataList,
      sectionTitle: sectionTitle,
      posterFirst: _posterFirst,
      showVjBadge: sectionDataProvider.showHomeVjBadge,
      layout: ContentCardLayout.portrait,
      showScrollArrows: false,
      horizontalPadding: 14,
      onItemTap: (datum, index) {
        printLog("Clicked on index ==> $index");
        openDetailPage(
          datum.id ?? 0,
          datum.subVideoType ?? 0,
          datum.videoType ?? 0,
          datum.typeId ?? 0,
          preview: _cataloguePreview(datum),
        );
      },
      continueWatchingBuilder: (datum, index) =>
          _buildContinueWatchingUI(videoType, index, sectionDataList),
    );
  }

  Widget _buildPortraitBigUI(int? videoType, List<Datum>? sectionDataList, [String? sectionTitle]) {
    return ContentSectionWidget(
      items: sectionDataList,
      sectionTitle: sectionTitle,
      posterFirst: _posterFirst,
      showVjBadge: sectionDataProvider.showHomeVjBadge,
      layout: ContentCardLayout.bigPortrait,
      showScrollArrows: false,
      horizontalPadding: 14,
      onItemTap: (datum, index) {
        printLog("Clicked on index ==> $index");
        openDetailPage(
          datum.id ?? 0,
          datum.subVideoType ?? 0,
          datum.videoType ?? 0,
          datum.typeId ?? 0,
          preview: _cataloguePreview(datum),
        );
      },
      continueWatchingBuilder: (datum, index) =>
          _buildContinueWatchingUI(videoType, index, sectionDataList),
    );
  }

  Widget _buildPortraitIndexUI(int? videoType, List<Datum>? sectionDataList, [String? sectionTitle]) {
    return ContentSectionWidget(
      items: sectionDataList,
      sectionTitle: sectionTitle,
      posterFirst: _posterFirst,
      showVjBadge: sectionDataProvider.showHomeVjBadge,
      layout: ContentCardLayout.indexPortrait,
      showScrollArrows: false,
      horizontalPadding: 14,
      onItemTap: (datum, index) {
        printLog("Clicked on index ==> $index");
        openDetailPage(
          datum.id ?? 0,
          datum.subVideoType ?? 0,
          datum.videoType ?? 0,
          datum.typeId ?? 0,
          preview: _cataloguePreview(datum),
        );
      },
    );
  }

  Widget _buildSquareUI(int? videoType, List<Datum>? sectionDataList, [String? sectionTitle]) {
    return ContentSectionWidget(
      items: sectionDataList,
      sectionTitle: sectionTitle,
      posterFirst: _posterFirst,
      showVjBadge: sectionDataProvider.showHomeVjBadge,
      layout: ContentCardLayout.square,
      showScrollArrows: false,
      horizontalPadding: 14,
      onItemTap: (datum, index) {
        printLog("Clicked on index ==> $index");
        openDetailPage(
          datum.id ?? 0,
          datum.subVideoType ?? 0,
          datum.videoType ?? 0,
          datum.typeId ?? 0,
          preview: _cataloguePreview(datum),
        );
      },
      continueWatchingBuilder: (datum, index) =>
          _buildContinueWatchingUI(videoType, index, sectionDataList),
    );
  }

  Widget _buildShortsUI(int? sectionId, List<Datum>? sectionDataList) {
    return ShortsSectionWidget(
      section: list.Result()
        ..data = sectionDataList
        ..id = sectionId,
      showScrollArrows: false,
      twoRowsThreshold: 4,
      horizontalPadding: 14,
      onItemTap: (datum, index) {
        printLog("Clicked on index ======> $index");
        printLog("Clicked on sectionId ==> $sectionId");
        openDetailPage(
          datum.id ?? 0,
          datum.subVideoType ?? 0,
          datum.videoType ?? 0,
          datum.typeId ?? 0,
        );
      },
    );
  }

  Widget _buildChannelUI(
    int? videoType,
    int? typeId,
    List<Datum>? sectionDataList,
  ) {
    return GenreLangSectionWidget(
      items: sectionDataList,
      type: GenreLangType.channel,
      showScrollArrows: false,
      horizontalPadding: 14,
      itemSpacing: Dimens.spaceBetweenChannel,
      onItemTap: (datum, index) async {
        printLog("Clicked on index ==> $index");
        videoByIDProvider.setLoading(true);
        if (!context.mounted) return;
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) {
              return ContentByID(datum.id ?? 0, datum.name ?? "", "ByChannel");
            },
          ),
        );
      },
    );
  }

  Widget _buildLanguageUI(
    int? videoType,
    int? typeId,
    List<Datum>? sectionDataList,
  ) {
    return GenreLangSectionWidget(
      items: sectionDataList,
      type: GenreLangType.language,
      showScrollArrows: false,
      horizontalPadding: 14,
      itemSpacing: Dimens.spaceBetweenLang,
      onItemTap: (datum, index) async {
        printLog("Clicked on index ==> $index");
        videoByIDProvider.setLoading(true);
        if (!context.mounted) return;
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) {
              return ContentByID(datum.id ?? 0, datum.name ?? "", "ByLanguage");
            },
          ),
        );
      },
    );
  }

  Widget _buildGenresUI(
    int? videoType,
    int? typeId,
    List<Datum>? sectionDataList,
  ) {
    return GenreLangSectionWidget(
      items: sectionDataList,
      type: GenreLangType.genre,
      showScrollArrows: false,
      horizontalPadding: 14,
      itemSpacing: Dimens.spaceBetweenCategory,
      onItemTap: (datum, index) async {
        printLog("Clicked on index ==> $index");
        videoByIDProvider.setLoading(true);
        if (!context.mounted) return;
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) {
              return ContentByID(datum.id ?? 0, datum.name ?? "", "ByCategory");
            },
          ),
        );
      },
    );
  }
  /* ***************** Sections END */

  /* Section Shimmer */
  Widget sectionShimmer() {
    return ListView.builder(
      itemCount: 10, // itemCount must be greater than 5
      shrinkWrap: true,
      cacheExtent: 500,
      physics: const NeverScrollableScrollPhysics(),
      itemBuilder: (BuildContext context, int index) {
        if (index == 1) {
          return ShimmerUtils.setHomeSections(context, "portrait");
        } else if (index == 2) {
          return ShimmerUtils.setHomeSections(context, "square");
        } else if (index == 3) {
          return ShimmerUtils.setHomeSections(context, "langGen");
        } else {
          return ShimmerUtils.setHomeSections(context, "landscape");
        }
      },
    );
  }
}
