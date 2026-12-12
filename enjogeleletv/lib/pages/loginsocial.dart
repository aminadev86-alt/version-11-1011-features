import 'dart:io';
import 'package:enjogerere/model/countrymodel.dart';
import 'package:enjogerere/pages/home.dart';
import 'package:enjogerere/provider/generalprovider.dart';
import 'package:enjogerere/provider/profileprovider.dart';
import 'dart:async';
import 'package:enjogerere/provider/homeprovider.dart';
import 'package:enjogerere/provider/sectiondataprovider.dart';
import 'package:enjogerere/utils/constant.dart';
import 'package:enjogerere/utils/sharedpre.dart';
import 'package:enjogerere/utils/utils.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:progress_dialog_null_safe/progress_dialog_null_safe.dart';
import 'package:provider/provider.dart';
import 'package:sidebarx/sidebarx.dart';

import 'package:enjogerere/widget/tv_login_view.dart';
import 'package:enjogerere/widget/tv_dialog.dart';

class LoginSocial extends StatefulWidget {
  const LoginSocial({super.key, required SidebarXController controller})
      : _controller = controller;

  final SidebarXController _controller;

  @override
  State<LoginSocial> createState() => LoginSocialState();
}

class LoginSocialState extends State<LoginSocial> with RouteAware {
  late GeneralProvider generalProvider;
  late ProgressDialog prDialog;
  SharedPre sharePref = SharedPre();
  final numberController = TextEditingController();

  String? mobileNumber,
      email,
      userName,
      strType,
      strPrivacyAndTNC,
      privacyUrl,
      termsConditionUrl,
      strDeviceToken = "",
      strDeviceType = "1";
  File? mProfileImg;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  final FocusNode _mainFocusNode = FocusNode();

  late HomeProvider homeProvider;
  int preSidebarExpanded = 0;
  String tvLoginCode = "";
  Timer? _pollingTimer;
  bool showMacLogin = true;
  CountryModel? selectedCountry;
  bool isLoading = true;

  bool _refreshing = false, _polling = false, _authNavigating = false;
  bool _otpStage=false,_phoneBusy=false,_phoneMode=false;
  String _otp='',_phoneError='',_verificationId='';int? _resendToken;int _challenge=0;
  DateTime? _sentAt;
  bool _serverPhone(String mobile)=>mobile.contains('777777777');
  void initState() {
    generalProvider = Provider.of<GeneralProvider>(context, listen: false);
    // numberController.text = "9898989898";
    homeProvider = Provider.of<HomeProvider>(context, listen: false);
    super.initState();
    prDialog = ProgressDialog(context);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        generalProvider.setCurrentIndex(-1);
        unawaited(generalProvider.loadCountries());
        preSidebarExpanded = homeProvider.isSidebarExpanded;
        homeProvider.setSidebarExpanded(7);
        _mainFocusNode.requestFocus();
      }
    });
    _getData();
    _refreshCode();
  }

  void didChangeDependencies() {
    super.didChangeDependencies();
    routeObserver.subscribe(this, ModalRoute.of(context)!);
  }

  Future<void> didPopNext() async {
    homeProvider.setSidebarExpanded(7);
    _mainFocusNode.requestFocus();
  }

  Future<void> _getData() async {
    String? privacyUrl, termsConditionUrl;
    await generalProvider.getPages();
    if (!generalProvider.loading) {
      if (generalProvider.pagesModel.status == 200 &&
          generalProvider.pagesModel.result != null) {
        if ((generalProvider.pagesModel.result?.length ?? 0) > 0) {
          for (var i = 0;
              i < (generalProvider.pagesModel.result?.length ?? 0);
              i++) {
            if ((generalProvider.pagesModel.result?[i].pageName ?? "")
                .toLowerCase()
                .contains("privacy")) {
              privacyUrl = generalProvider.pagesModel.result?[i].url;
            }
            if ((generalProvider.pagesModel.result?[i].pageName ?? "")
                .toLowerCase()
                .contains("terms")) {
              termsConditionUrl = generalProvider.pagesModel.result?[i].url;
            }
          }
        }
      }
    }

    strPrivacyAndTNC = await Utils.getPrivacyTandCText(
      privacyUrl ?? "",
      termsConditionUrl ?? "",
    );
    try {
      strDeviceToken = await FirebaseMessaging.instance.getToken();
    } catch (e) {}

    Future.delayed(Duration.zero).then((value) {
      if (!mounted) return;
      setState(() {});
    });
  }

  Future<void> _getDataForActivetv() async {
    try {
      strDeviceToken = await FirebaseMessaging.instance.getToken();
    } catch (e) {}
    await generalProvider.getTVLoginCode(strDeviceToken);

    if (!mounted) return;
    if (!generalProvider.loading) {
      if (generalProvider.tvCodeModel.status == 200) {
        if (generalProvider.tvCodeModel.result != null &&
            (generalProvider.tvCodeModel.result?.length ?? 0) > 0) {
          setState(() {
            tvLoginCode =
                generalProvider.tvCodeModel.result?[0].uniqueCode ?? "";
          });
        }
      }
    }

    // Register MAC/Device ID on backend if available
    if (Constant.currentDeviceId.isNotEmpty) {
      await generalProvider.registerTvMac(
          strDeviceToken ?? 'no_token', Constant.currentDeviceId);
    }

    // Always start background status polling for TV code activation
    _startPolling();

    Future.delayed(Duration.zero).then((value) {
      if (!mounted) return;
      setState(() {});
    });
  }

  void _startPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 3), (timer) async {
      if (_polling || !mounted) return;
      _polling = true;
      try {
        await _checkAuthorizationStatus();
      } finally {
        _polling = false;
      }
    });
  }

  Future<void> _checkAuthorizationStatus() async {
    if (!mounted||_phoneMode||_authNavigating) return;
    try {
      // 1. Primary check: check using tvLoginCode (unique_code)
      if (tvLoginCode.isNotEmpty) {
        final resp = await generalProvider.checkTvMacStatus(tvLoginCode);
        if (resp['status'] == 200 &&
            resp['result'] != null &&
            resp['result'].isNotEmpty) {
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

      // 2. Secondary fallback: check using currentDeviceId
      if (Constant.currentDeviceId.isNotEmpty) {
        final resp =
            await generalProvider.checkTvMacStatus(Constant.currentDeviceId);
        if (resp['status'] == 200 &&
            resp['result'] != null &&
            resp['result'].isNotEmpty) {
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
    } catch (e) {}
  }

  Future<void> _fetchProfileAndLogin(int userId) async {
    if(_authNavigating||!mounted)return;
    _authNavigating=true;
    try {
      _pollingTimer?.cancel();
      Constant.userID = userId.toString();
      await Utils.setUserId(userId.toString());

      if (!mounted) return;
      try {
        final profileProvider =
            Provider.of<ProfileProvider>(context, listen: false);
        await profileProvider.getProfile();
      } catch (e) {}

      if (!mounted) return;
      await homeProvider.updateSideMenu();

      if (!mounted) return;
      Utils.showToast("TV Activated successfully!");

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
            builder: (BuildContext context) => const Home(pageName: '')),
        (Route<dynamic> route) => false,
      );
    } catch (e) {_authNavigating=false;if(mounted)_startPolling();}
  }

  void _appendDigit(String digit) {
    if (numberController.text.length ==
        generalProvider.selectedCountry.numberLength) {
      return;
    }

    setState(() => numberController.text += digit);
  }

  void _clearNumber() {
    setState(() => numberController.text = "");
  }

  void _removeLastDigit() {
    if (numberController.text.isEmpty) return;

    setState(() {
      numberController.text =
          numberController.text.substring(0, numberController.text.length - 1);
    });
  }

  void dispose() {
    ++_challenge;
    _pollingTimer?.cancel();
    _mainFocusNode.dispose();
    routeObserver.unsubscribe(this);
    numberController.dispose();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      homeProvider.setSidebarExpanded(preSidebarExpanded);
    });
    super.dispose();
  }

  Future<void> _login({bool resend=false}) async {
    if(_phoneBusy||_authNavigating)return;
    final dial=generalProvider.selectedCountry.dialCode ?? '';
    if(dial.isEmpty||numberController.text.length!=generalProvider.selectedCountry.numberLength){setState(()=>_phoneError='Check the country code and mobile number.');return;}
    if(resend&&_sentAt!=null&&DateTime.now().difference(_sentAt!).inSeconds<30){setState(()=>_phoneError='Please wait 30 seconds before resending.');return;}
    final number='${dial.startsWith('+')?dial:'+$dial'}${numberController.text}';
    final challenge=++_challenge;
    setState((){_phoneBusy=true;_phoneError='';_otp='';});
    try{
      if(_serverPhone(number)){
        final response=await generalProvider.sendPhoneOTP(number);
        if(!mounted||challenge!=_challenge)return;
        if(response.status!=200)throw StateError('The verification code could not be sent.');
        setState((){_otpStage=true;_phoneBusy=false;_sentAt=DateTime.now();});
      }else{
        await _auth.verifyPhoneNumber(phoneNumber:number,timeout:const Duration(seconds:60),forceResendingToken:resend?_resendToken:null,
          verificationCompleted:(credential){if(mounted&&challenge==_challenge&&credential.smsCode!=null)setState(()=>_otp=credential.smsCode!);},
          verificationFailed:(_){if(mounted&&challenge==_challenge)setState((){_phoneBusy=false;_phoneError='Could not send the code. Check your number and try again.';});},
          codeSent:(id,token){if(mounted&&challenge==_challenge)setState((){_verificationId=id;_resendToken=token;_otpStage=true;_phoneBusy=false;_sentAt=DateTime.now();});},
          codeAutoRetrievalTimeout:(id){if(mounted&&challenge==_challenge)setState((){_verificationId=id;_phoneBusy=false;});});
      }
    }catch(_){if(mounted&&challenge==_challenge)setState((){_phoneBusy=false;_phoneError='Could not send the code. Please try again.';});}
  }
  Future<void> _verifyInlineOtp()async{
    if(_phoneBusy||_authNavigating||_otp.length!=6)return;
    final dial=generalProvider.selectedCountry.dialCode ?? '';
    final mobile='${dial.startsWith('+')?dial:'+$dial'}${numberController.text}';
    setState((){_phoneBusy=true;_phoneError='';});
    try{
      if(_serverPhone(mobile)){await generalProvider.verifyPhoneOTP(mobile,_otp,Platform.isAndroid?1:2);}
      else{
        if(_verificationId.isEmpty)throw StateError('No challenge');
        final auth=await _auth.signInWithCredential(PhoneAuthProvider.credential(verificationId:_verificationId,smsCode:_otp));
        if(auth.user?.phoneNumber!=mobile)throw StateError('Phone verification mismatch');
        if(!mounted)return;
        await generalProvider.loginWithOTP(mobile,Platform.isAndroid?1:2,strDeviceToken ?? '');
      }
      if(!mounted||_authNavigating)return;
      final result=generalProvider.loginOTPModel.result?.firstOrNull;
      if(generalProvider.loginOTPModel.status!=200||(result?.id ?? 0)<1)throw StateError('Sign in rejected');
      _authNavigating=true;_pollingTimer?.cancel();
      await Utils.saveUserCreds(authenticatedLogin:true,userID:'${result!.id}',userName:result.fullName ?? '',userEmail:result.email ?? '',userMobile:result.mobileNumber ?? mobile,userImage:result.image ?? '',userPremium:'${result.isBuy ?? 0}',userType:'${result.type ?? 1}');
      Constant.userID='${result.id}';
      if(!mounted)return;
      context.read<SectionDataProvider>().clearLoadedData();homeProvider.clearLoadedData();await homeProvider.updateSideMenu();
      if(!mounted)return;
      Navigator.pushAndRemoveUntil(context,MaterialPageRoute(builder:(_)=>const Home(pageName:'')),(_)=>false);
    }catch(_){if(mounted)setState((){_authNavigating=false;_phoneBusy=false;_phoneError='The code could not be verified. Check it or request a new code.';});}
  }

  Future<void> _gmailLogin() async {
    final googleUser = await GoogleSignIn().signIn();
    if (googleUser == null) return;

    GoogleSignInAccount user = googleUser;

    if (!mounted) return;
    Utils.showProgress(context, prDialog);

    UserCredential userCredential;
    try {
      GoogleSignInAuthentication googleSignInAuthentication =
          await user.authentication;
      AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleSignInAuthentication.accessToken,
        idToken: googleSignInAuthentication.idToken,
      );

      userCredential = await _auth.signInWithCredential(credential);
      assert(await userCredential.user?.getIdToken() != null);

      /* Save PhotoUrl in File */
      mProfileImg = await Utils.saveImageInStorage(
        userCredential.user?.photoURL ?? "",
      );

      checkAndNavigate(user.email, user.displayName ?? "", "2");
    } on FirebaseAuthException catch (e) {
      if (e.code.toString() == "user-not-found") {
      } else if (e.code == 'wrong-password') {
        // Hide Progress Dialog
        await prDialog.hide();
        Utils.showToast('Wrong password provided.');
      } else {
        // Hide Progress Dialog
        await prDialog.hide();
      }
    }
  }

  Future<void> checkAndNavigate(
    String mail,
    String displayName,
    String type,
  ) async {
    email = mail;
    userName = displayName;
    strType = type;
    if (!prDialog.isShowing()) {
      Utils.showProgress(context, prDialog);
    }
    final homeProvider = Provider.of<HomeProvider>(context, listen: false);
    final sectionDataProvider = Provider.of<SectionDataProvider>(
      context,
      listen: false,
    );
    final generalProvider = Provider.of<GeneralProvider>(
      context,
      listen: false,
    );
    try {
      await generalProvider.loginWithSocial(
        email,
        userName,
        strType,
        mProfileImg,
        Platform.isAndroid ? 1 : 2,
      );
    } catch (e) {
      prDialog.hide();
    }

    if (!generalProvider.loading) {
      if (generalProvider.loginGmailModel.status == 200) {
        await Utils.saveUserCreds(
          authenticatedLogin: true,
          userID: generalProvider.loginGmailModel.result?[0].id.toString(),
          userName:
              generalProvider.loginGmailModel.result?[0].fullName.toString(),
          userEmail:
              generalProvider.loginGmailModel.result?[0].email.toString(),
          userMobile: generalProvider.loginGmailModel.result?[0].mobileNumber
              .toString(),
          userImage:
              generalProvider.loginGmailModel.result?[0].image.toString(),
          userPremium:
              generalProvider.loginGmailModel.result?[0].isBuy.toString(),
          userType: generalProvider.loginGmailModel.result?[0].type.toString(),
        );

        // Set UserID for Next
        // Constant.userID =
        //     generalProvider.loginGmailModel.result?[0].id.toString();

        homeProvider.setSelectedTab(0);
        await sectionDataProvider.getSectionBanner("0", "1");
        await sectionDataProvider.getSectionList("0", "1");

        // Hide Progress Dialog
        prDialog.hide();
        if (!mounted) return;
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (BuildContext context) => const Home(pageName: ''),
          ),
          (Route<dynamic> route) => false,
        );
      } else {
        // Hide Progress Dialog
        prDialog.hide();
        if (!mounted) return;
        Utils.showSnackbar(
          context,
          "fail",
          "${generalProvider.loginGmailModel.message}",
          false,
        );
      }
    }
  }

  Future<void> _refreshCode() async {
    if (_refreshing) return;
    _refreshing = true;
    try {
      await _getDataForActivetv();
    } catch (_) {
      if (mounted)
        Utils.showToast('Unable to refresh the TV code. Please try again.');
    } finally {
      _refreshing = false;
    }
  }

  Future<void> _chooseCountry() async {
    final selected = await showTvChoices<CountryModel>(context,
        title: 'Country code',
        options: [
          for (final country in generalProvider.countries)
            TvChoice(
                '${country.name ?? ''}  ${country.dialCode ?? ''}', country,
                selected: country.dialCode ==
                    generalProvider.selectedCountry.dialCode)
        ]);
    if (selected != null && mounted) {
      generalProvider.setSelectedCountry(selected);
      setState(() => numberController.clear());
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
      animation: generalProvider,
      builder: (context, _) => TvLoginView(
            initialFocus: _mainFocusNode,
            dialCode: generalProvider.selectedCountry.dialCode ?? '',
            number: numberController.text,
            code: tvLoginCode,
            valid: numberController.text.isNotEmpty &&
                numberController.text.length ==
                    generalProvider.selectedCountry.numberLength,
            onCountry: _chooseCountry,
            onContinue: (){_login();},
            otpStage:_otpStage,busy:_phoneBusy,otp:_otp,error:_phoneError,
            onPhoneMode:(value){_phoneMode=value;},
            onVerify:_verifyInlineOtp,onResend:(){_login(resend:true);},
            onEditNumber:(){++_challenge;setState((){_otpStage=false;_phoneBusy=false;_otp='';_phoneError='';});},
            onOtpDigit:(digit){if(!_phoneBusy&&_otp.length<6)setState(()=>_otp+=digit);},
            onOtpDelete:(){if(!_phoneBusy&&_otp.isNotEmpty)setState(()=>_otp=_otp.substring(0,_otp.length-1));},
            onOtpClear:(){if(!_phoneBusy)setState(()=>_otp='');},
            onBack: () => Navigator.maybePop(context),
            onRefresh: _refreshCode,
            onDigit: _appendDigit,
            onDelete: _removeLastDigit,
            onClear: _clearNumber,
          ));
}

