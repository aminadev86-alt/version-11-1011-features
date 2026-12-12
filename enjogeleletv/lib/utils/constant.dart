import 'package:enjogerere/model/qualitymodel.dart';
import 'package:enjogerere/model/subtitlemodel.dart';

class Constant {
  static const String baseurl =
      'https://admin.enjogerere.com/api/'; //Copy from the Admin Panel and paste here
  static String? apiToken = "";

  static String? appName = "Enjogerere Test";
  static String? appPackageName = "com.enjogerere.app.test";
  static String? appleAppId = "";

  /* Constant for TV check */
  static bool isTV = false;

  static String? userID;
  static String currencySymbol = "";
  static String currency = "";

  static const String webDomainURL = 'https://enjogerere.com/';

  static String androidAppShareUrlDesc =
      "Let me recommend you this application\n\n$androidAppUrl";
  static String iosAppShareUrlDesc =
      "Let me recommend you this application\n\n$iosAppUrl";

  static String androidAppUrl =
      "https://play.google.com/store/apps/details?id=${Constant.appPackageName}";
  static String iosAppUrl =
      "https://apps.apple.com/us/app/id${Constant.appleAppId}";
  static String facebookUrl = "https://www.facebook.com/enjogerere";
  static String instagramUrl = "https://www.instagram.com/enjogerere/";

  static List<QualityModel> resolutionsUrls = [];
  static List<SubTitleModel> subtitleUrls = [];
  static Map<String, int> detailIDList = <String, int>{};

  static bool userIsKid = false;

  /* Download config */
  static String videoDownloadPort = 'video_downloader_send_port';
  static String showDownloadPort = 'show_downloader_send_port';
  static String hawkVIDEOList = "myVideoList_";
  static String hawkKIDSVIDEOList = "myKidsVideoList_";
  static String hawkSHOWList = "myShowList_";
  static String hawkSEASONList = "mySeasonList_";
  static String hawkEPISODEList = "myEpisodeList_";
  /* Download config */

  /* OneSignal App ID keyId*/
  static String? oneSignalAppId;
  static const String oneSignalAppIdKey = "onesignal_app_id";
  static const String companyLogoKey = "company_logo";
  static const String companyNameKey = "company_name";

  static int fixFourDigit = 1317;
  static int fixSixDigit = 161613;
  static int bannerDuration = 10000; // in milliseconds
  static int animationDuration = 800; // in milliseconds

  static String otpMobileNumber = "";

  //Video Type :
// 1- Movies, 2- TVShow, 3- Category, 4-Language, 5- Upcoming Content, 6- Channel Content, 7- Kids Content, 8- Shorts,
// 101- Continue Watching, 102- Channel List, 103- Rent content

  static int movieContentType = 1;
  static int showContentType = 2;
  static int genresType = 3; //Category Type
  static int languageType = 4;
  static int upcomingContentType = 5;
  static int channelContentType = 6;
  static int kidsContentType = 7;
  static int clipsContentType = 8;
  static int continueWatchType = 101;
  static int channelType = 102;
  static int rentContentType = 103;

  static int sectionDetailPageSize = 10;

  static String deviceName = "";
  static String currentDeviceId = "";
  static String hiveHomeCacheBox = 'HOME_CACHE';
  static const String macLoginStatus = "mac_login_status";
}
