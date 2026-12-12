import 'package:enjogerere/utils/tv_remote_keys.dart';
import 'dart:async';
import 'dart:convert';

import 'package:enjogerere/provider/channelsectionprovider.dart';
import 'package:enjogerere/provider/homeprovider.dart';
import 'package:enjogerere/provider/paymentprovider.dart';
import 'package:enjogerere/provider/profileprovider.dart';
import 'package:enjogerere/provider/showdetailsprovider.dart';
import 'package:enjogerere/provider/videodetailsprovider.dart';
import 'package:enjogerere/utils/color.dart';
import 'package:enjogerere/utils/constant.dart';
import 'package:enjogerere/utils/sharedpre.dart';
import 'package:enjogerere/utils/strings.dart';
import 'package:enjogerere/utils/utils.dart';
import 'package:enjogerere/widget/focusbase.dart';
import 'package:enjogerere/widget/myimage.dart';
import 'package:enjogerere/widget/mytext.dart';
import 'package:enjogerere/widget/nodata.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
// import 'package:flutter_paypal/flutter_paypal.dart';
// import 'package:flutter_stripe/flutter_stripe.dart' as stripe;
import 'package:http/http.dart' as http;
import 'package:google_fonts/google_fonts.dart';
// import 'package:paytm_allinonesdk/paytm_allinonesdk.dart';
import 'package:progress_dialog_null_safe/progress_dialog_null_safe.dart';
import 'package:provider/provider.dart';
// import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:flutterwave_standard_smart/flutterwave.dart';
import 'package:flutterwave_standard_smart/models/requests/standard_request.dart';
import 'package:flutterwave_standard_smart/models/responses/standard_response.dart';
import 'package:uuid/uuid.dart';

class AllPayment extends StatefulWidget {
  final String? payType,
      itemId,
      price,
      itemTitle,
      typeId,
      videoType,
      productPackage,
      currency;
  const AllPayment({
    super.key,
    required this.payType,
    required this.itemId,
    required this.price,
    required this.itemTitle,
    required this.typeId,
    required this.videoType,
    required this.productPackage,
    required this.currency,
  });

  @override
  State<AllPayment> createState() => AllPaymentState();
}

class AllPaymentState extends State<AllPayment> {
  final couponController = TextEditingController();
  late ProgressDialog prDialog;
  late PaymentProvider paymentProvider;
  late HomeProvider homeProvider;
  SharedPre sharedPref = SharedPre();
  String? userId, userName, userEmail, userMobileNo, paymentId;
  String? strCouponCode = "";
  bool isPaymentDone = false;
  int preSidebarExpanded = 0;

  /* Paytm */
  String paytmResult = "";

  /* Stripe */
  // Map<String, dynamic>? paymentIntent;

  @override
  void initState() {
    homeProvider = Provider.of<HomeProvider>(context, listen: false);
    preSidebarExpanded = homeProvider.isSidebarExpanded;
    homeProvider.setSidebarExpanded(7); // Lock sidebar while in payment
    prDialog = ProgressDialog(context);
    _getData();
    super.initState();
  }

  Future<void> _getData() async {
    paymentProvider = Provider.of<PaymentProvider>(context, listen: false);
    await paymentProvider.getPaymentOption();
    paymentProvider.setFinalAmount(widget.price ?? "");

    /* PaymentID */
    paymentId = Utils.generateRandomOrderID();
    debugPrint('paymentId =====================> $paymentId');

    userId = await sharedPref.read("userid");
    userName = await sharedPref.read("username");
    userEmail = await sharedPref.read("useremail");
    userMobileNo = await sharedPref.read("usermobile");
    debugPrint('getUserData userId ==> $userId');
    debugPrint('getUserData userName ==> $userName');
    debugPrint('getUserData userEmail ==> $userEmail');
    debugPrint('getUserData userMobileNo ==> $userMobileNo');

    Future.delayed(Duration.zero).then((value) {
      if (!mounted) return;
      setState(() {});
    });
  }

  @override
  void dispose() {
    couponController.dispose();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      homeProvider.setSidebarExpanded(preSidebarExpanded);
    });
    super.dispose();
  }

  /* add_transaction API */
  Future addTransaction(
      dynamic packageId, description, amount, paymentId, currencyCode) async {
    final videoDetailsProvider =
        Provider.of<VideoDetailsProvider>(context, listen: false);
    final showDetailsProvider =
        Provider.of<ShowDetailsProvider>(context, listen: false);
    final channelSectionProvider =
        Provider.of<ChannelSectionProvider>(context, listen: false);
    final profileProvider =
        Provider.of<ProfileProvider>(context, listen: false);

    Utils.showProgress(context, prDialog);
    await paymentProvider.addTransaction(
        packageId, description, amount, paymentId, currencyCode, strCouponCode);

    if (!paymentProvider.payLoading) {
      await prDialog.hide();

      if (paymentProvider.successModel.status == 200) {
        isPaymentDone = true;
        if (!mounted) return;
        await profileProvider.getProfile();
        videoDetailsProvider.updatePrimiumPurchase();
        showDetailsProvider.updatePrimiumPurchase();
        channelSectionProvider.updatePrimiumPurchase();
        videoDetailsProvider.updateRentPurchase();
        showDetailsProvider.updateRentPurchase();

        if (!mounted) return;
        if (Constant.isTV) {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const _TVSubscriptionNotice()),
          );
          if (!mounted) return;
        }
        Navigator.pop(context, isPaymentDone);
      } else {
        isPaymentDone = false;
        if (!mounted) return;
        Utils.showSnackbar(
            context, "info", paymentProvider.successModel.message ?? "", false);
      }
    }
  }

  /* add_rent_transaction API */
  Future addRentTransaction(dynamic videoId, amount, typeId, videoType) async {
    final videoDetailsProvider =
        Provider.of<VideoDetailsProvider>(context, listen: false);
    final showDetailsProvider =
        Provider.of<ShowDetailsProvider>(context, listen: false);

    Utils.showProgress(context, prDialog);
    await paymentProvider.addRentTransaction(
        videoId, amount, typeId, videoType, strCouponCode);

    if (!paymentProvider.payLoading) {
      await prDialog.hide();

      if (paymentProvider.successModel.status == 200) {
        isPaymentDone = true;
        if (videoType == "1") {
          videoDetailsProvider.updateRentPurchase();
        } else if (videoType == "2") {
          showDetailsProvider.updateRentPurchase();
        }

        if (!mounted) return;
        if (Constant.isTV) {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const _TVSubscriptionNotice()),
          );
          if (!mounted) return;
        }
        Navigator.pop(context, isPaymentDone);
      } else {
        isPaymentDone = false;
        if (!mounted) return;
        Utils.showSnackbar(
            context, "info", paymentProvider.successModel.message ?? "", true);
      }
    }
  }

  /* apply_coupon API */
  Future applyCoupon() async {
    FocusManager.instance.primaryFocus?.unfocus();
    Utils.showProgress(context, prDialog);
    if (widget.payType == "Package") {
      /* Package Coupon */
      await paymentProvider.applyPackageCouponCode(
          strCouponCode, widget.itemId);

      if (!paymentProvider.couponLoading) {
        await prDialog.hide();
        if (paymentProvider.couponModel.status == 200) {
          couponController.clear();
          paymentProvider.setFinalAmount(
              paymentProvider.couponModel.result?.discountAmount.toString());
          strCouponCode =
              paymentProvider.couponModel.result?.uniqueId.toString();
          debugPrint("strCouponCode =============> $strCouponCode");
          debugPrint(
              "finalAmount =============> ${paymentProvider.finalAmount}");
          if (!mounted) return;
          Utils.showSnackbar(context, "success",
              paymentProvider.couponModel.message ?? "", false);
        } else {
          if (!mounted) return;
          Utils.showSnackbar(context, "fail",
              paymentProvider.couponModel.message ?? "", false);
        }
      }
    } else if (widget.payType == "Rent") {
      /* Rent Coupon */
      await paymentProvider.applyRentCouponCode(strCouponCode, widget.itemId,
          widget.typeId, widget.videoType, widget.price);

      if (!paymentProvider.couponLoading) {
        await prDialog.hide();
        if (paymentProvider.couponModel.status == 200) {
          couponController.clear();
          paymentProvider.setFinalAmount(
              paymentProvider.couponModel.result?.discountAmount.toString());
          strCouponCode =
              paymentProvider.couponModel.result?.uniqueId.toString();
          debugPrint("strCouponCode =============> $strCouponCode");
          debugPrint(
              "finalAmount =============> ${paymentProvider.finalAmount}");
          if (!mounted) return;
          Utils.showSnackbar(context, "success",
              paymentProvider.couponModel.message ?? "", false);
        } else {
          if (!mounted) return;
          Utils.showSnackbar(context, "fail",
              paymentProvider.couponModel.message ?? "", false);
        }
      }
    } else {
      await prDialog.hide();
    }
  }

  Future<void> openPayment({required String pgName}) async {
    debugPrint("finalAmount =============> ${paymentProvider.finalAmount}");
    if (paymentProvider.finalAmount != "0") {
      if (pgName == "paypal") {
        _paypalInit();
        // } else if (pgName == "razorpay") {
        //   _initializeRazorpay();
      } else if (pgName == "flutterwave") {
        await _flutterwaveInit();
      } else if (pgName == "payumoney") {
      } else if (pgName == "paytm") {
        _paytmInit();
        // } else if (pgName == "stripe") {
        //   _stripeInit();
      } else if (pgName == "cash") {
        if (!mounted) return;
        Utils.showSnackbar(context, "info", "cash_payment_msg", true);
      }
    } else {
      if (widget.payType == "Package") {
        addTransaction(widget.itemId, widget.itemTitle,
            paymentProvider.finalAmount, paymentId, widget.currency);
      } else if (widget.payType == "Rent") {
        addRentTransaction(widget.itemId, paymentProvider.finalAmount,
            widget.typeId, widget.videoType);
      }
    }
  }

  bool checkKeysAndContinue({
    required String isLive,
    required String liveKey,
    required String testKey,
  }) {
    if (isLive == "1") {
      if (liveKey == "") {
        Utils.showSnackbar(context, "", "payment_not_processed", true);
        return false;
      }
      return true;
    } else {
      if (testKey == "") {
        Utils.showSnackbar(context, "", "payment_not_processed", true);
        return false;
      }
      return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          onBackPressed();
        }
      },
      child: _buildPage(),
    );
  }

  Widget _buildPage() {
    return Scaffold(
      backgroundColor: appBgColor,
      appBar: (kIsWeb)
          ? null
          : Utils.myAppBarWithBack(context, "payment_details", true),
      body: SafeArea(
        child: Center(
          child: _buildMobilePage(),
        ),
      ),
    );
  }

  Widget _buildMobilePage() {
    return Container(
      width:
          ((kIsWeb || Constant.isTV) && MediaQuery.of(context).size.width > 720)
              ? MediaQuery.of(context).size.width * 0.5
              : MediaQuery.of(context).size.width,
      margin: (kIsWeb || Constant.isTV)
          ? const EdgeInsets.fromLTRB(50, 0, 50, 50)
          : const EdgeInsets.all(0),
      alignment: Alignment.center,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          /* Total Amount */
          Container(
            margin: const EdgeInsets.all(8.0),
            child: Card(
              semanticContainer: true,
              clipBehavior: Clip.antiAliasWithSaveLayer,
              elevation: 5,
              color: lightBlack,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.zero,
              ),
              child: Container(
                width: MediaQuery.of(context).size.width,
                constraints: const BoxConstraints(minHeight: 50),
                decoration: Utils.setBackground(colorPrimary, 0),
                padding: const EdgeInsets.fromLTRB(15, 0, 15, 0),
                alignment: Alignment.centerLeft,
                child: Consumer<PaymentProvider>(
                  builder: (context, paymentProvider, child) {
                    return RichText(
                      textAlign: TextAlign.start,
                      text: TextSpan(
                        text: payableAmountIs,
                        style: GoogleFonts.montserrat(
                          textStyle: const TextStyle(
                            color: lightBlack,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            fontStyle: FontStyle.normal,
                            letterSpacing: 0.5,
                          ),
                        ),
                        children: <TextSpan>[
                          TextSpan(
                            text:
                                "${Constant.currencySymbol}${paymentProvider.finalAmount ?? ""}",
                            style: GoogleFonts.montserrat(
                              textStyle: const TextStyle(
                                color: black,
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                fontStyle: FontStyle.normal,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),

          /* PGs */
          Expanded(
            child: SingleChildScrollView(
              child: paymentProvider.loading
                  ? Container(
                      height: 230,
                      padding: const EdgeInsets.all(20),
                      child: Utils.pageLoader(),
                    )
                  : paymentProvider.paymentOptionModel.status == 200
                      ? paymentProvider.paymentOptionModel.result != null
                          ? ((kIsWeb) ? _buildWebPayments() : _buildPayments())
                          : const NoData(
                              title: 'no_payment', subTitle: 'no_payment_desc')
                      : const NoData(
                          title: 'no_payment', subTitle: 'no_payment_desc'),
            ),
          ),
        ],
      ),
    );
  }

  // Widget _buildCouponBox() {
  //   return Container(
  //     width: MediaQuery.of(context).size.width,
  //     height: 50,
  //     margin: const EdgeInsets.fromLTRB(10, 10, 10, 10),
  //     padding: const EdgeInsets.only(right: 10),
  //     decoration: BoxDecoration(
  //       border: Border.all(color: primaryDark, width: 0.5),
  //       borderRadius: BorderRadius.zero,
  //     ),
  //     child: Row(
  //       mainAxisAlignment: MainAxisAlignment.center,
  //       crossAxisAlignment: CrossAxisAlignment.center,
  //       children: [
  //         Expanded(
  //           child: Container(
  //             width: MediaQuery.of(context).size.width,
  //             height: MediaQuery.of(context).size.height,
  //             alignment: Alignment.center,
  //             child: TextField(
  //               onSubmitted: (value) async {
  //                 if (value.isNotEmpty) {
  //                   strCouponCode = value.toString();
  //                   applyCoupon();
  //                 } else {
  //                   strCouponCode = "";
  //                 }
  //                 debugPrint("strCouponCode ===========> $strCouponCode");
  //               },
  //               onChanged: (value) async {
  //                 if (value.isNotEmpty) {
  //                   strCouponCode = value.toString();
  //                 } else {
  //                   strCouponCode = "";
  //                 }
  //                 debugPrint("strCouponCode ===========> $strCouponCode");
  //               },
  //               textInputAction: TextInputAction.done,
  //               obscureText: false,
  //               controller: couponController,
  //               keyboardType: TextInputType.text,
  //               maxLines: 1,
  //               style: const TextStyle(
  //                 color: white,
  //                 fontSize: 16,
  //                 overflow: TextOverflow.ellipsis,
  //                 fontWeight: FontWeight.w600,
  //               ),
  //               decoration: const InputDecoration(
  //                 border: InputBorder.none,
  //                 filled: true,
  //                 fillColor: transparentColor,
  //                 hintStyle: TextStyle(
  //                   color: otherColor,
  //                   fontSize: 14,
  //                   overflow: TextOverflow.ellipsis,
  //                   fontWeight: FontWeight.w500,
  //                 ),
  //                 hintText: couponAddHint,
  //               ),
  //             ),
  //           ),
  //         ),
  //         const SizedBox(width: 10),
  //         InkWell(
  //           borderRadius: BorderRadius.zero,
  //           onTap: () async {
  //             debugPrint("Click on Apply!");
  //             debugPrint("strCouponCode ===========> $strCouponCode");
  //             if (strCouponCode != null && (strCouponCode ?? "").isNotEmpty) {
  //               applyCoupon();
  //             } else {
  //               Utils.showSnackbar(context, "info", emptyCouponMsg, false);
  //             }
  //           },
  //           child: Container(
  //             height: 30,
  //             constraints: const BoxConstraints(minWidth: 50),
  //             padding: const EdgeInsets.fromLTRB(10, 2, 10, 2),
  //             decoration: Utils.setBackground(white, 5),
  //             alignment: Alignment.center,
  //             child: MyText(
  //               color: black,
  //               text: "apply",
  //               multilanguage: true,
  //               fontsizeNormal: 13,
  //               fontsizeWeb: 14,
  //               maxline: 1,
  //               overflow: TextOverflow.ellipsis,
  //               fontweight: FontWeight.w600,
  //               textalign: TextAlign.end,
  //               fontstyle: FontStyle.normal,
  //             ),
  //           ),
  //         ),
  //       ],
  //     ),
  //   );
  // }

  Widget _buildPayments() {
    return Container(
      padding: const EdgeInsets.fromLTRB(15, 20, 15, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          MyText(
            color: whiteLight,
            text: "payment_methods",
            fontsizeNormal: 15,
            fontsizeWeb: 17,
            maxline: 1,
            multilanguage: true,
            overflow: TextOverflow.ellipsis,
            fontweight: FontWeight.w600,
            textalign: TextAlign.center,
            fontstyle: FontStyle.normal,
          ),
          const SizedBox(height: 5),
          MyText(
            color: otherColor,
            text: "choose_a_payment_methods_to_pay",
            multilanguage: true,
            fontsizeNormal: 13,
            fontsizeWeb: 15,
            maxline: 2,
            overflow: TextOverflow.ellipsis,
            fontweight: FontWeight.w500,
            textalign: TextAlign.center,
            fontstyle: FontStyle.normal,
          ),
          const SizedBox(height: 15),
          MyText(
            color: complimentryColor,
            text: "pay_with",
            multilanguage: true,
            fontsizeNormal: 16,
            fontsizeWeb: 16,
            maxline: 1,
            overflow: TextOverflow.ellipsis,
            fontweight: FontWeight.w700,
            textalign: TextAlign.center,
            fontstyle: FontStyle.normal,
          ),
          const SizedBox(height: 20),

          /* /* Payments */ */
          /* In-App purchase */
          // paymentProvider.paymentOptionModel.result?.inAppPurchage != null
          //     ? paymentProvider.paymentOptionModel.result?.inAppPurchage
          //                 ?.visibility ==
          //             "1"
          //         ? ClipRRect(
          //             borderRadius: BorderRadius.zero,
          //             child: FocusBase(
          //               focusColor: white,
          //               onPressed: () async {
          //                 await paymentProvider
          //                     .setCurrentPayment("inapppurchage");
          //                 openPayment(pgName: "inapppurchage");
          //               },
          //               onFocus: (isFocused) {},
          //               child: Card(
          //                 semanticContainer: true,
          //                 clipBehavior: Clip.antiAliasWithSaveLayer,
          //                 elevation: 5,
          //                 color: lightBlack,
          //                 shape: RoundedRectangleBorder(
          //                   borderRadius: BorderRadius.zero,
          //                 ),
          //                 child: InkWell(
          //                   borderRadius: BorderRadius.zero,
          //                   onTap: () async {
          //                     await paymentProvider.setCurrentPayment("inapp");
          //                     openPayment(pgName: "inapppurchage");
          //                   },
          //                   child: _buildPGButton(
          //                       "pg_inapp.png", "InApp Purchase", 35, 110),
          //                 ),
          //               ),
          //             ),
          //           )
          //         : const SizedBox.shrink()
          //     : const SizedBox.shrink(),
          // const SizedBox(height: 5),

          /* Paypal */
          paymentProvider.paymentOptionModel.result?.paypal != null
              ? paymentProvider.paymentOptionModel.result?.paypal?.visibility ==
                      "1"
                  ? ClipRRect(
                      borderRadius: BorderRadius.zero,
                      child: FocusBase(
                        focusColor: white,
                        onPressed: () async {
                          paymentProvider.setCurrentPayment("paypal");
                          openPayment(pgName: "paypal");
                        },
                        onFocus: (isFocused) {},
                        child: Card(
                          semanticContainer: true,
                          clipBehavior: Clip.antiAliasWithSaveLayer,
                          elevation: 5,
                          color: lightBlack,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.zero,
                          ),
                          child: _buildPGButton(
                              "pg_paypal.png", "Paypal", 35, 130),
                        ),
                      ),
                    )
                  : const SizedBox.shrink()
              : const SizedBox.shrink(),
          const SizedBox(height: 5),

          /* Razorpay */
          paymentProvider.paymentOptionModel.result?.razorpay != null
              ? paymentProvider
                          .paymentOptionModel.result?.razorpay?.visibility ==
                      "1"
                  ? ClipRRect(
                      borderRadius: BorderRadius.zero,
                      child: FocusBase(
                        focusColor: white,
                        onPressed: () async {
                          paymentProvider.setCurrentPayment("razorpay");
                          openPayment(pgName: "razorpay");
                        },
                        onFocus: (isFocused) {},
                        child: Card(
                          semanticContainer: true,
                          clipBehavior: Clip.antiAliasWithSaveLayer,
                          elevation: 5,
                          color: lightBlack,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.zero,
                          ),
                          child: _buildPGButton(
                              "pg_razorpay.png", "Razorpay", 35, 130),
                        ),
                      ),
                    )
                  : const SizedBox.shrink()
              : const SizedBox.shrink(),
          const SizedBox(height: 5),

          /* Paytm */
          paymentProvider.paymentOptionModel.result?.payTm != null
              ? paymentProvider.paymentOptionModel.result?.payTm?.visibility ==
                      "1"
                  ? ClipRRect(
                      borderRadius: BorderRadius.zero,
                      child: FocusBase(
                        focusColor: white,
                        onPressed: () async {
                          paymentProvider.setCurrentPayment("paytm");
                          openPayment(pgName: "paytm");
                        },
                        onFocus: (isFocused) {},
                        child: Card(
                          semanticContainer: true,
                          clipBehavior: Clip.antiAliasWithSaveLayer,
                          elevation: 5,
                          color: lightBlack,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.zero,
                          ),
                          child:
                              _buildPGButton("pg_paytm.png", "Paytm", 30, 90),
                        ),
                      ),
                    )
                  : const SizedBox.shrink()
              : const SizedBox.shrink(),
          const SizedBox(height: 5),

          /* Flutterwave */
          paymentProvider.paymentOptionModel.result?.flutterWave != null
              ? paymentProvider
                          .paymentOptionModel.result?.flutterWave?.visibility ==
                      "1"
                  ? ClipRRect(
                      borderRadius: BorderRadius.zero,
                      child: FocusBase(
                        focusColor: white,
                        onPressed: () async {
                          paymentProvider.setCurrentPayment("flutterwave");
                          openPayment(pgName: "flutterwave");
                        },
                        onFocus: (isFocused) {},
                        child: Card(
                          semanticContainer: true,
                          clipBehavior: Clip.antiAliasWithSaveLayer,
                          elevation: 5,
                          color: lightBlack,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.zero,
                          ),
                          child: _buildPGButton(
                              "pg_flutterwave.png", "Flutterwave", 35, 130),
                        ),
                      ),
                    )
                  : const SizedBox.shrink()
              : const SizedBox.shrink(),
          const SizedBox(height: 5),

          /* Stripe */
          paymentProvider.paymentOptionModel.result?.stripe != null
              ? paymentProvider.paymentOptionModel.result?.stripe?.visibility ==
                      "1"
                  ? ClipRRect(
                      borderRadius: BorderRadius.zero,
                      child: FocusBase(
                        focusColor: white,
                        onPressed: () async {
                          paymentProvider.setCurrentPayment("stripe");
                          openPayment(pgName: "stripe");
                        },
                        onFocus: (isFocused) {},
                        child: Card(
                          semanticContainer: true,
                          clipBehavior: Clip.antiAliasWithSaveLayer,
                          elevation: 5,
                          color: lightBlack,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.zero,
                          ),
                          child: _buildPGButton(
                              "pg_stripe.png", "Stripe", 35, 100),
                        ),
                      ),
                    )
                  : const SizedBox.shrink()
              : const SizedBox.shrink(),
          const SizedBox(height: 5),

          /* PayUMoney */
          paymentProvider.paymentOptionModel.result?.payUMoney != null
              ? paymentProvider
                          .paymentOptionModel.result?.payUMoney?.visibility ==
                      "1"
                  ? ClipRRect(
                      borderRadius: BorderRadius.zero,
                      child: FocusBase(
                        focusColor: white,
                        onPressed: () async {
                          paymentProvider.setCurrentPayment("payumoney");
                          openPayment(pgName: "payumoney");
                        },
                        onFocus: (isFocused) {},
                        child: Card(
                          semanticContainer: true,
                          clipBehavior: Clip.antiAliasWithSaveLayer,
                          elevation: 5,
                          color: lightBlack,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.zero,
                          ),
                          child: _buildPGButton(
                              "pg_payumoney.png", "PayU Money", 35, 130),
                        ),
                      ),
                    )
                  : const SizedBox.shrink()
              : const SizedBox.shrink(),

          /* Cash */
          paymentProvider.paymentOptionModel.result?.cash != null
              ? paymentProvider.paymentOptionModel.result?.cash?.visibility ==
                      "1"
                  ? ClipRRect(
                      borderRadius: BorderRadius.zero,
                      child: FocusBase(
                        focusColor: white,
                        onPressed: () async {
                          paymentProvider.setCurrentPayment("cash");
                          openPayment(pgName: "cash");
                        },
                        onFocus: (isFocused) {},
                        child: Card(
                          semanticContainer: true,
                          clipBehavior: Clip.antiAliasWithSaveLayer,
                          elevation: 5,
                          color: lightBlack,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.zero,
                          ),
                          child: _buildPGButton("pg_cash.png", "Cash", 50, 50),
                        ),
                      ),
                    )
                  : const SizedBox.shrink()
              : const SizedBox.shrink(),
        ],
      ),
    );
  }

  Widget _buildWebPayments() {
    return Container(
      padding: const EdgeInsets.fromLTRB(15, 20, 15, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          MyText(
            color: whiteLight,
            text: "payment_methods",
            fontsizeNormal: 15,
            fontsizeWeb: 17,
            maxline: 1,
            multilanguage: true,
            overflow: TextOverflow.ellipsis,
            fontweight: FontWeight.w600,
            textalign: TextAlign.center,
            fontstyle: FontStyle.normal,
          ),
          const SizedBox(height: 5),
          MyText(
            color: otherColor,
            text: "choose_a_payment_methods_to_pay",
            multilanguage: true,
            fontsizeNormal: 13,
            fontsizeWeb: 15,
            maxline: 2,
            overflow: TextOverflow.ellipsis,
            fontweight: FontWeight.w500,
            textalign: TextAlign.center,
            fontstyle: FontStyle.normal,
          ),
          const SizedBox(height: 15),
          MyText(
            color: complimentryColor,
            text: "pay_with",
            multilanguage: true,
            fontsizeNormal: 16,
            fontsizeWeb: 16,
            maxline: 1,
            overflow: TextOverflow.ellipsis,
            fontweight: FontWeight.w700,
            textalign: TextAlign.center,
            fontstyle: FontStyle.normal,
          ),
          const SizedBox(height: 20),

          /* Razorpay */
          paymentProvider.paymentOptionModel.result?.razorpay != null
              ? paymentProvider
                          .paymentOptionModel.result?.razorpay?.visibility ==
                      "1"
                  ? Card(
                      semanticContainer: true,
                      clipBehavior: Clip.antiAliasWithSaveLayer,
                      elevation: 5,
                      color: lightBlack,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.zero,
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.zero,
                        onTap: () async {
                          paymentProvider.setCurrentPayment("razorpay");
                          openPayment(pgName: "razorpay");
                        },
                        child: _buildPGButton(
                            "pg_razorpay.png", "Razorpay", 35, 130),
                      ),
                    )
                  : const SizedBox.shrink()
              : const NoData(title: 'no_payment', subTitle: 'no_payment_desc'),
          const SizedBox(height: 5),
        ],
      ),
    );
  }

  Widget _buildPGButton(
      String imageName, String pgName, double imgHeight, double imgWidth) {
    return Container(
      constraints: const BoxConstraints(minHeight: 85),
      padding: const EdgeInsets.all(12),
      child: Row(
        mainAxisSize: MainAxisSize.max,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          MyImage(
            imagePath: imageName,
            fit: BoxFit.fill,
            height: imgHeight,
            width: imgWidth,
          ),
          const SizedBox(width: 15),
          Expanded(
            child: MyText(
              color: colorPrimary,
              text: pgName,
              multilanguage: false,
              fontsizeNormal: 14,
              fontsizeWeb: 15,
              maxline: 2,
              overflow: TextOverflow.ellipsis,
              fontweight: FontWeight.w600,
              textalign: TextAlign.end,
              fontstyle: FontStyle.normal,
            ),
          ),
          const SizedBox(width: 15),
          MyImage(
            imagePath: "ic_arrow_right.png",
            fit: BoxFit.fill,
            height: 22,
            width: 20,
            color: white,
          ),
        ],
      ),
    );
  }

  /* ********* Razorpay START ********* */
  // void _initializeRazorpay() {
  //   if (paymentProvider.paymentOptionModel.result?.razorpay != null) {
  //     /* Check Keys */
  //     bool isContinue = checkKeysAndContinue(
  //       isLive:
  //           (paymentProvider.paymentOptionModel.result?.razorpay?.isLive ?? ""),
  //       liveKey:
  //           (paymentProvider.paymentOptionModel.result?.razorpay?.liveKey1 ??
  //               ""),
  //       testKey:
  //           (paymentProvider.paymentOptionModel.result?.razorpay?.testKey1 ??
  //               ""),
  //     );
  //     if (!isContinue) return;
  //     /* Check Keys */
  //     if (Constant.currency == "") {
  //       Utils.showSnackbar(context, "", "payment_not_processed", true);
  //       return;
  //     }
  //
  //     Razorpay razorpay = Razorpay();
  //     var options = {
  //       'key':
  //           paymentProvider.paymentOptionModel.result?.razorpay?.isLive == "1"
  //               ? paymentProvider
  //                       .paymentOptionModel.result?.razorpay?.liveKey1 ??
  //                   ""
  //               : paymentProvider
  //                       .paymentOptionModel.result?.razorpay?.testKey1 ??
  //                   "",
  //       'currency': Constant.currency,
  //       'amount': (double.parse(paymentProvider.finalAmount ?? "") * 100),
  //       'name': widget.itemTitle ?? "",
  //       'description': widget.itemTitle ?? "",
  //       'retry': {'enabled': true, 'max_count': 1},
  //       'send_sms_hash': true,
  //       'prefill': {'contact': userMobileNo, 'email': userEmail},
  //       'external': {
  //         'wallets': ['paytm']
  //       }
  //     };
  //     razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, handlePaymentErrorResponse);
  //     razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, handlePaymentSuccessResponse);
  //     razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, handleExternalWalletSelected);
  //
  //     try {
  //       razorpay.open(options);
  //     } catch (e) {
  //       debugPrint('Razorpay Error :=========> $e');
  //     }
  //   } else {
  //     Utils.showSnackbar(context, "", "payment_not_processed", true);
  //   }
  // }
  //
  // void handlePaymentErrorResponse(PaymentFailureResponse response) async {
  //   /*
  //   * PaymentFailureResponse contains three values:
  //   * 1. Error Code
  //   * 2. Error Description
  //   * 3. Metadata
  //   * */
  //   Utils.showSnackbar(context, "fail", "payment_fail", true);
  //   paymentProvider.setCurrentPayment("");
  // }
  //
  // void handlePaymentSuccessResponse(PaymentSuccessResponse response) {
  //   /*
  //   * Payment Success Response contains three values:
  //   * 1. Order ID
  //   * 2. Payment ID
  //   * 3. Signature
  //   * */
  //   // paymentId = response.paymentId;
  //   debugPrint("paymentId ========> $paymentId");
  //   Utils.showSnackbar(context, "success", "payment_success", true);
  //   if (widget.payType == "Package") {
  //     addTransaction(widget.itemId, widget.itemTitle,
  //         paymentProvider.finalAmount, paymentId, widget.currency);
  //   } else if (widget.payType == "Rent") {
  //     addRentTransaction(widget.itemId, paymentProvider.finalAmount,
  //         widget.typeId, widget.videoType);
  //   }
  // }
  //
  // void handleExternalWalletSelected(ExternalWalletResponse response) {
  //   debugPrint("============ External Wallet Selected ============");
  // }
  /* ********* Razorpay END ********* */

  /* ********* Paytm START ********* */
  Future<void> _paytmInit() async {
    if (paymentProvider.paymentOptionModel.result?.payTm != null) {
      /* Check Keys */
      bool isContinue = checkKeysAndContinue(
        isLive:
            (paymentProvider.paymentOptionModel.result?.payTm?.isLive ?? ""),
        liveKey:
            (paymentProvider.paymentOptionModel.result?.payTm?.liveKey1 ?? ""),
        testKey:
            (paymentProvider.paymentOptionModel.result?.payTm?.testKey1 ?? ""),
      );
      if (!isContinue) return;
      /* Check Keys */
      if (Constant.currency == "") {
        Utils.showSnackbar(context, "", "payment_not_processed", true);
        return;
      }

      bool payTmIsStaging;
      String payTmMerchantID,
          payTmOrderId,
          payTmCustmoreID,
          payTmChannelID,
          payTmTxnAmount,
          payTmWebsite,
          payTmCallbackURL,
          payTmIndustryTypeID;

      payTmOrderId = paymentId ?? "";
      payTmCustmoreID = "${Constant.userID}_$paymentId";
      payTmChannelID = "WAP";
      payTmTxnAmount = "${(paymentProvider.finalAmount ?? "")}.00";
      payTmIndustryTypeID = "Retail";

      if (paymentProvider.paymentOptionModel.result?.payTm?.isLive == "1") {
        payTmMerchantID =
            paymentProvider.paymentOptionModel.result?.payTm?.liveKey1 ?? "";
        payTmIsStaging = false;
        payTmWebsite = "DEFAULT";
        payTmCallbackURL =
            "https://securegw-stage.paytm.in/theia/paytmCallback?ORDER_ID=$payTmOrderId";
      } else {
        payTmMerchantID =
            paymentProvider.paymentOptionModel.result?.payTm?.testKey1 ?? "";
        payTmIsStaging = true;
        payTmWebsite = "WEBSTAGING";
        payTmCallbackURL =
            "https://securegw.paytm.in/theia/paytmCallback?ORDER_ID=$payTmOrderId";
      }
      var sendMap = <String, dynamic>{
        "mid": payTmMerchantID,
        "orderId": payTmOrderId,
        "amount": payTmTxnAmount,
        "txnToken": paymentProvider.payTmModel.result?.paytmChecksum ?? "",
        "callbackUrl": payTmCallbackURL,
        "isStaging": payTmIsStaging,
        "restrictAppInvoke": true,
        "enableAssist": true,
      };
      debugPrint("sendMap ===> $sendMap");

      /* Generate CheckSum from Backend */
      await paymentProvider.getPaytmToken(
        payTmMerchantID,
        payTmOrderId,
        payTmCustmoreID,
        payTmChannelID,
        payTmTxnAmount,
        payTmWebsite,
        payTmCallbackURL,
        payTmIndustryTypeID,
      );

      if (!paymentProvider.loading) {
        if (paymentProvider.payTmModel.result != null) {
          if (paymentProvider.payTmModel.result?.paytmChecksum != null) {
            // try {
            //   var response = AllInOneSdk.startTransaction(
            //     payTmMerchantID,
            //     payTmOrderId,
            //     payTmTxnAmount,
            //     paymentProvider.payTmModel.result?.paytmChecksum ?? "",
            //     payTmCallbackURL,
            //     payTmIsStaging,
            //     true,
            //     true,
            //   );
            //   response.then((value) {
            //     debugPrint("value ====> $value");
            //     setState(() {
            //       paytmResult = value.toString();
            //     });
            //   }).catchError((onError) {
            //     if (onError is PlatformException) {
            //       setState(() {
            //         paytmResult = "${onError.message} \n  ${onError.details}";
            //       });
            //     } else {
            //       setState(() {
            //         paytmResult = onError.toString();
            //       });
            //     }
            //   });
            // } catch (err) {
            //   paytmResult = err.toString();
            // }
          } else {
            if (!mounted) return;
            Utils.showSnackbar(context, "", "payment_not_processed", true);
          }
        } else {
          if (!mounted) return;
          Utils.showSnackbar(context, "", "payment_not_processed", true);
        }
      }
    } else {
      Utils.showSnackbar(context, "", "payment_not_processed", true);
    }
  }
  /* ********* Paytm END ********* */

  /* ********* Paypal START ********* */
  Future<void> _paypalInit() async {
    // if (paymentProvider.paymentOptionModel.result?.paypal != null) {
    //   /* Check Keys */
    //   bool isContinue = checkKeysAndContinue(
    //     isLive:
    //         (paymentProvider.paymentOptionModel.result?.paypal?.isLive ?? ""),
    //     liveKey:
    //         (paymentProvider.paymentOptionModel.result?.paypal?.liveKey1 ?? ""),
    //     testKey:
    //         (paymentProvider.paymentOptionModel.result?.paypal?.testKey1 ?? ""),
    //   );
    //   bool is2Continue = checkKeysAndContinue(
    //     isLive:
    //         (paymentProvider.paymentOptionModel.result?.paypal?.isLive ?? ""),
    //     liveKey:
    //         (paymentProvider.paymentOptionModel.result?.paypal?.liveKey2 ?? ""),
    //     testKey:
    //         (paymentProvider.paymentOptionModel.result?.paypal?.testKey2 ?? ""),
    //   );
    //   if (!isContinue || !is2Continue) return;
    //   /* Check Keys */
    //   Navigator.of(context).push(
    //     MaterialPageRoute(
    //       builder: (BuildContext context) => UsePaypal(
    //           sandboxMode: (paymentProvider
    //                           .paymentOptionModel.result?.paypal?.isLive ??
    //                       "") ==
    //                   "1"
    //               ? false
    //               : true,
    //           clientId:
    //               paymentProvider.paymentOptionModel.result?.paypal?.isLive ==
    //                       "1"
    //                   ? paymentProvider
    //                           .paymentOptionModel.result?.paypal?.liveKey1 ??
    //                       ""
    //                   : paymentProvider
    //                           .paymentOptionModel.result?.paypal?.testKey1 ??
    //                       "",
    //           secretKey: paymentProvider
    //                       .paymentOptionModel.result?.paypal?.isLive ==
    //                   "1"
    //               ? paymentProvider
    //                       .paymentOptionModel.result?.paypal?.liveKey2 ??
    //                   ""
    //               : paymentProvider
    //                       .paymentOptionModel.result?.paypal?.testKey2 ??
    //                   "",
    //           returnURL: "return.example.com",
    //           cancelURL: "cancel.example.com",
    //           transactions: [
    //             {
    //               "amount": {
    //                 "total": '${paymentProvider.finalAmount}',
    //                 "currency": "USD" /* Constant.currency */,
    //                 "details": {
    //                   "subtotal": '${paymentProvider.finalAmount}',
    //                   "shipping": '0',
    //                   "shipping_discount": 0
    //                 }
    //               },
    //               "description": "The payment transaction description.",
    //               "item_list": {
    //                 "items": [
    //                   {
    //                     "name": "${widget.itemTitle}",
    //                     "quantity": 1,
    //                     "price": '${paymentProvider.finalAmount}',
    //                     "currency": "USD" /* Constant.currency */
    //                   }
    //                 ],
    //               }
    //             }
    //           ],
    //           note: "Contact us for any questions on your order.",
    //           onSuccess: (params) async {
    //             debugPrint("onSuccess: ${params["paymentId"]}");
    //             if (widget.payType == "Package") {
    //               addTransaction(
    //                   widget.itemId,
    //                   widget.itemTitle,
    //                   paymentProvider.finalAmount,
    //                   params["paymentId"],
    //                   widget.currency);
    //             } else if (widget.payType == "Rent") {
    //               addRentTransaction(widget.itemId, paymentProvider.finalAmount,
    //                   widget.typeId, widget.videoType);
    //             }
    //           },
    //           onError: (params) {
    //             debugPrint("onError: ${params["message"]}");
    //             Utils.showSnackbar(
    //                 context, "fail", params["message"].toString(), false);
    //           },
    //           onCancel: (params) {
    //             debugPrint('cancelled: $params');
    //             Utils.showSnackbar(context, "fail", params.toString(), false);
    //           }),
    //     ),
    //   );
    // } else {
    //   Utils.showSnackbar(context, "", "payment_not_processed", true);
    // }
  }
  /* ********* Paypal END ********* */

  /* ********* Stripe START ********* */
  // Future<void> _stripeInit() async {
  //   if (paymentProvider.paymentOptionModel.result?.stripe != null) {
  //     /* Check Keys */
  //     bool isContinue = checkKeysAndContinue(
  //       isLive:
  //           (paymentProvider.paymentOptionModel.result?.stripe?.isLive ?? ""),
  //       liveKey:
  //           (paymentProvider.paymentOptionModel.result?.stripe?.liveKey1 ?? ""),
  //       testKey:
  //           (paymentProvider.paymentOptionModel.result?.stripe?.testKey1 ?? ""),
  //     );
  //     bool is2Continue = checkKeysAndContinue(
  //       isLive:
  //           (paymentProvider.paymentOptionModel.result?.stripe?.isLive ?? ""),
  //       liveKey:
  //           (paymentProvider.paymentOptionModel.result?.stripe?.liveKey2 ?? ""),
  //       testKey:
  //           (paymentProvider.paymentOptionModel.result?.stripe?.testKey2 ?? ""),
  //     );
  //     if (!isContinue || !is2Continue) return;
  //     stripe.Stripe.publishableKey = paymentProvider
  //                 .paymentOptionModel.result?.stripe?.isLive ==
  //             "1"
  //         ? paymentProvider.paymentOptionModel.result?.stripe?.liveKey1 ?? ""
  //         : paymentProvider.paymentOptionModel.result?.stripe?.testKey1 ?? "";
  //     try {
  //       //STEP 1: Create Payment Intent
  //       paymentIntent = await createPaymentIntent(
  //           paymentProvider.finalAmount ?? "", Constant.currency);
  //
  //       //STEP 2: Initialize Payment Sheet
  //       await stripe.Stripe.instance
  //           .initPaymentSheet(
  //               paymentSheetParameters: stripe.SetupPaymentSheetParameters(
  //             paymentIntentClientSecret: paymentIntent?['client_secret'],
  //             style: ThemeMode.light,
  //             merchantDisplayName: Constant.appName,
  //           ))
  //           .then((value) {});
  //
  //       //STEP 3: Display Payment sheet
  //       displayPaymentSheet();
  //     } catch (err) {
  //       throw Exception(err);
  //     }
  //   } else {
  //     Utils.showSnackbar(context, "", "payment_not_processed", true);
  //   }
  // }
  //
  // Future createPaymentIntent(String amount, String currency) async {
  //   try {
  //     //Request body
  //     Map<String, dynamic> body = {
  //       'amount': calculateAmount(amount),
  //       'currency': currency,
  //       'description': widget.itemTitle,
  //     };
  //
  //     //Make post request to Stripe
  //     var response = await http.post(
  //       Uri.parse('https://api.stripe.com/v1/payment_intents'),
  //       headers: {
  //         'Authorization':
  //             'Bearer ${paymentProvider.paymentOptionModel.result?.stripe?.isLive == "1" ? paymentProvider.paymentOptionModel.result?.stripe?.liveKey2 ?? "" : paymentProvider.paymentOptionModel.result?.stripe?.testKey2 ?? ""}',
  //         'Content-Type': 'application/x-www-form-urlencoded'
  //       },
  //       body: body,
  //     );
  //     return json.decode(response.body);
  //   } catch (err) {
  //     throw Exception(err.toString());
  //   }
  // }
  //
  // String calculateAmount(String amount) {
  //   final calculatedAmout = (int.parse(amount)) * 100;
  //   return calculatedAmout.toString();
  // }
  //
  // Future<void> displayPaymentSheet() async {
  //   try {
  //     await stripe.Stripe.instance.presentPaymentSheet().then((value) {
  //       // ignore: use_build_context_synchronously
  //       Utils.showSnackbar(context, "success", "payment_success", true);
  //       if (widget.payType == "Package") {
  //         addTransaction(widget.itemId, widget.itemTitle,
  //             paymentProvider.finalAmount, paymentId, widget.currency);
  //       } else if (widget.payType == "Rent") {
  //         addRentTransaction(widget.itemId, paymentProvider.finalAmount,
  //             widget.typeId, widget.videoType);
  //       }
  //
  //       paymentIntent = null;
  //     }).onError((error, stackTrace) {
  //       throw Exception(error);
  //     });
  //   } on stripe.StripeException catch (e) {
  //     debugPrint('Error is:---> $e');
  //     const AlertDialog(
  //       content: Column(
  //         mainAxisSize: MainAxisSize.min,
  //         children: [
  //           Row(
  //             children: [
  //               Icon(
  //                 Icons.cancel,
  //                 color: Colors.red,
  //               ),
  //               Text("Payment Failed"),
  //             ],
  //           ),
  //         ],
  //       ),
  //     );
  //   } catch (e) {
  //     debugPrint('$e');
  //   }
  // }
  /* ********* Stripe END ********* */

  /* ********* Flutterwave START ********* */
  Future<void> _flutterwaveInit() async {
    // on TV we can't interact with the hosted form, show informative screen
    if (Constant.isTV) {
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const _TVFlutterwaveNotice()),
      );
      return;
    }

    final flutterCfg = paymentProvider.paymentOptionModel.result?.flutterWave;
    debugPrint("_flutterwaveInit start, flutterCfg: ");
    if (flutterCfg == null) {
      debugPrint("flutterwave config was null");
      Utils.showSnackbar(context, "", "payment_not_processed", true);
      return;
    }
    debugPrint(flutterCfg.toJson().toString());

    /* Check Keys */
    bool isContinue = checkKeysAndContinue(
      isLive: flutterCfg.isLive ?? "",
      liveKey: flutterCfg.liveKey1 ?? "",
      testKey: flutterCfg.testKey1 ?? "",
    );
    debugPrint(
        "flutterwave checkKeys isContinue=$isContinue, liveKey=${flutterCfg.liveKey1}, testKey=${flutterCfg.testKey1}, isLive=${flutterCfg.isLive}");
    if (!isContinue) return;
    /* Check Keys */

    final Customer customer = Customer(
        email: userEmail ?? "",
        name: userName ?? "",
        phoneNumber: userMobileNo ?? '');

    // Build the standard request manually instead of using the plugin's browser
    final StandardRequest request = StandardRequest(
      txRef: const Uuid().v1(),
      amount: paymentProvider.finalAmount.toString().trim(),
      customer: customer,
      paymentOptions: "card, payattitude, barter, bank transfer, ussd",
      customization: Customization(title: widget.itemTitle),
      isTestMode: flutterCfg.isLive != "1",
      publicKey: flutterCfg.isLive == "1"
          ? (flutterCfg.liveKey1 ?? "")
          : (flutterCfg.testKey1 ?? ""),
      redirectUrl: Constant.webDomainURL,
      currency: Constant.currency,
    );

    StandardResponse? standardResponse;
    try {
      standardResponse = await request.execute(http.Client());
    } catch (e) {
      debugPrint("flutterwave standard request error: $e");
      if (!mounted) return;
      Utils.showSnackbar(context, "", "payment_not_processed", true);
      return;
    }

    final String link = standardResponse.data?.link ?? "";
    if (link.isEmpty) {
      if (!mounted) return;
      Utils.showSnackbar(context, "", "payment_not_processed", true);
      return;
    }

    // Push our custom TV-friendly WebView that can handle remote keys
    if (!mounted) return;
    ChargeResponse? response = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => _TVFlutterwaveWebview(url: link)),
    );

    if (!mounted) return;
    debugPrint("Flutterwave response =====> ${response?.toJson()}");
    if (response != null &&
        ((response.status == "success" ||
                response.status == "successful" ||
                (response.status ?? "").contains("success")) &&
            response.success == true)) {
      paymentId = response.transactionId.toString();
      debugPrint("paymentId ========> $paymentId");
      if (!mounted) return;
      Utils.showSnackbar(context, "success", "payment_success", true);

      if (widget.payType == "Package") {
        addTransaction(widget.itemId, widget.itemTitle,
            paymentProvider.finalAmount, paymentId, widget.currency);
      } else if (widget.payType == "Rent") {
        addRentTransaction(widget.itemId, paymentProvider.finalAmount,
            widget.typeId, widget.videoType);
      }
    } else if (response != null &&
        (response.status == "cancel" || response.status == "cancelled")) {
      if (!mounted) return;
      Utils.showSnackbar(context, "info", "payment_cancel", true);
    } else {
      if (!mounted) return;
      Utils.showSnackbar(context, "fail", "payment_fail", true);
    }
  }
  /* ********* Flutterwave END ********* */

  Future<bool> onBackPressed() async {
    if (!mounted) return Future.value(false);
    Navigator.pop(context, isPaymentDone);
    return Future.value(isPaymentDone == true ? true : false);
  }
}

// Simple full‑screen notice telling TV users how to continue after a
// subscription or when Flutterwave isn't navigable.
class _TVSubscriptionNotice extends StatelessWidget {
  const _TVSubscriptionNotice();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black87,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.phone_iphone, size: 80, color: Colors.white),
              const SizedBox(height: 20),
              const Text(
                'Subscription Accepted!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Please complete the process using your phone or by visiting\n'
                'enjogerere.com',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 30),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blueAccent,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
                child: const Text('OK', style: TextStyle(fontSize: 16)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TVFlutterwaveWebview extends StatefulWidget {
  final String url;
  const _TVFlutterwaveWebview({required this.url});

  @override
  _TVFlutterwaveWebviewState createState() => _TVFlutterwaveWebviewState();
}

class _TVFlutterwaveWebviewState extends State<_TVFlutterwaveWebview> {
  InAppWebViewController? _controller;
  final FocusNode _focusNode = FocusNode();

  static const MethodChannel _remoteChannel = MethodChannel('enjogere/remote');

  @override
  void initState() {
    super.initState();
    _remoteChannel.setMethodCallHandler(_nativeKeyHandler);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
  }

  Future<dynamic> _nativeKeyHandler(MethodCall call) async {
    if (call.method == 'keyEvent') {
      final int keyCode = call.arguments as int;
      _handleNativeKey(keyCode);
    }
  }

  void _handleNativeKey(int keyCode) {
    debugPrint("native key event received: $keyCode");
    if (_controller == null) return;
    switch (keyCode) {
      case 19:
      case 20:
      case 21:
      case 22:
      case 23:
      case 66:
        _injectKeyEvent(keyCode);
        break;
      default:
        break;
    }
  }

  void _injectKeyEvent(int keyCode) {
    final keyName = _getKeyName(keyCode);
    if (keyName == null) return;
    _controller!.evaluateJavascript(
      source: """
        (function() {
          const event = new KeyboardEvent('keydown', {
            key: '$keyName',
            keyCode: $keyCode,
            code: '$keyName',
            which: $keyCode,
            bubbles: true,
            cancelable: true,
          });
          document.dispatchEvent(event);
          window.dispatchEvent(event);
        })();
      """,
    );
  }

  String? _getKeyName(int keyCode) {
    switch (keyCode) {
      case 19:
        return 'ArrowUp';
      case 20:
        return 'ArrowDown';
      case 21:
        return 'ArrowLeft';
      case 22:
        return 'ArrowRight';
      case 23:
      case 66:
        return 'Enter';
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Focus(
        focusNode: _focusNode,
        onKeyEvent: (node, event) {
          if (ModalRoute.of(context)?.isCurrent == false)
            return KeyEventResult.ignored;
          if (event is KeyRepeatEvent && !isTvArrow(event.logicalKey))
            return KeyEventResult.handled;

          if (tvRemotePress(event)) {
            _handleNativeKey(event.physicalKey.usbHidUsage);
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: InAppWebView(
          initialUrlRequest: URLRequest(url: WebUri(widget.url)),
          onWebViewCreated: (c) {
            _controller = c;
            _focusNode.requestFocus();
          },
          onLoadStart: (controller, url) {
            if (url != null) _processUrl(Uri.parse(url.toString()));
          },
          onLoadStop: (controller, url) {
            if (url != null) _processUrl(Uri.parse(url.toString()));
          },
          onPermissionRequest: (controller, request) async {
            return PermissionResponse(
                resources: request.resources,
                action: PermissionResponseAction.GRANT) as PermissionResponse?;
          },
        ),
      ),
    );
  }

  void _processUrl(Uri? uri) {
    if (uri == null) return;
    if (uri.queryParameters.containsKey('response')) {
      final response = uri.queryParameters['response']!;
      final decoded = Uri.decodeFull(response);
      final json = jsonDecode(decoded);
      final status = json['status'];
      final txRef = json['txRef'];
      final id = json['id']?.toString();
      final ChargeResponse chargeResponse = ChargeResponse(
          status: status,
          transactionId: "$id",
          txRef: txRef,
          success: status?.contains('success') == true);
      Navigator.pop(context, chargeResponse);
      return;
    }
    if (uri.queryParameters.containsKey('status') &&
        uri.queryParameters.containsKey('tx_ref')) {
      final status = uri.queryParameters['status'];
      final txRef = uri.queryParameters['tx_ref'];
      final id = uri.queryParameters['transaction_id']?.toString();
      final ChargeResponse chargeResponse = ChargeResponse(
          status: status,
          transactionId: id,
          txRef: txRef,
          success: status?.contains('success') == true);
      Navigator.pop(context, chargeResponse);
    }
  }
}

class _TVFlutterwaveNotice extends StatelessWidget {
  const _TVFlutterwaveNotice();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black87,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock, size: 80, color: Colors.white),
              const SizedBox(height: 20),
              const Text(
                'Flutterwave Not Available on TV',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'The payment form cannot be navigated using a remote control.\n'
                'Please use your phone or visit enjogerere.com to pay.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 30),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blueAccent,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
                child: const Text('OK', style: TextStyle(fontSize: 16)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
