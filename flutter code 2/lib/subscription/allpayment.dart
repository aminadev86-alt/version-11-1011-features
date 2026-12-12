import '../model/paymentoptionmodel.dart'
    show PaymentCheckoutGuard, flutterwaveSucceeded;
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_locales/flutter_locales.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:flutterwave_standard_smart/flutterwave.dart';

import '../provider/bottombarprovider.dart';
import '../provider/paymentprovider.dart';
import '../provider/profileprovider.dart';
import '../routes/routes_constant.dart';
import '../utils/color.dart';
import '../utils/constant.dart';
import '../utils/dimens.dart';
import '../utils/loadingoverlay.dart';
import '../utils/sharedpre.dart';
import '../utils/utils.dart';
import 'couponlist.dart';
import '../subscription/wallet.dart';
import '../widget/myimage.dart';
import '../widget/mytext.dart';
import '../widget/nodata.dart';

class AllPayment extends StatefulWidget {
  final dynamic reqText;
  final String? payType,
      newPage,
      oldPage,
      producerId,
      itemId,
      price,
      itemTitle,
      typeId,
      videoType,
      subVideoType,
      productPackage,
      currency;
  const AllPayment({
    super.key,
    required this.newPage,
    required this.oldPage,
    required this.reqText,
    required this.payType,
    required this.producerId,
    required this.itemId,
    required this.price,
    required this.itemTitle,
    required this.typeId,
    required this.videoType,
    required this.subVideoType,
    required this.productPackage,
    required this.currency,
  });

  @override
  State<AllPayment> createState() => AllPaymentState();
}

class AllPaymentState extends State<AllPayment> {
  SharedPre sharedPref = SharedPre();

  late PaymentProvider paymentProvider;
  late BottombarProvider bottombarProvider;
  late ProfileProvider profileProvider;

  final couponController = TextEditingController();

  String? userId, userName, userEmail, userMobileNo;
  String? strCouponCode = "", couponStatus;
  bool isPaymentDone = false;
  bool _useWallet = false;
  String? _couponErrorMsg;
  String? _appliedCouponCode;
  String? _appliedCouponSaving;
  int? _selectedPaymentIndex;

  /// Holds the actual gateway transaction ID captured in each success callback.
  /// Used for wallet_topup to credit the wallet with the real transaction ID.
  String? _gatewayTxnId;

  /* ── Wallet helpers ─────────────────────────────────────── */
  int get _walletBalance =>
      profileProvider.profileModel.result?[0].walletAmount ?? 0;

  double get _totalAmount =>
      double.tryParse(paymentProvider.finalAmount ?? '0') ?? 0;

  bool get _walletCoversAll => _walletBalance >= _totalAmount;

  bool get _couponApplied =>
      strCouponCode != null &&
      (strCouponCode ?? "").isNotEmpty &&
      paymentProvider.finalAmount != null &&
      paymentProvider.finalAmount != "" &&
      widget.price != null &&
      widget.price != "" &&
      double.parse(paymentProvider.finalAmount ?? "0") <
          double.parse(widget.price ?? "0");

  bool get _isFreeCheckout =>
      double.tryParse(paymentProvider.finalAmount ?? "0") == 0.0;

  @override
  void initState() {
    super.initState();
    paymentProvider = Provider.of<PaymentProvider>(context, listen: false);
    bottombarProvider = Provider.of<BottombarProvider>(context, listen: false);
    profileProvider = Provider.of<ProfileProvider>(context, listen: false);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _getData();
    });
  }

  Future<void> _getData() async {
    printLog('_getData paymentId ==> ${paymentProvider.paymentId}');
    printLog('_getData itemId =====> ${widget.itemId}');
    /* Save Params */
    if (paymentProvider.paymentId == null) {
      paymentProvider.setFinalAmount(widget.price ?? "");
      printLog('_getData finalAmount ==> ${paymentProvider.finalAmount}');

      await paymentProvider.setCurrentPayParams(
        payType: widget.payType ?? "",
        itemId: widget.itemId ?? "",
        price: paymentProvider.finalAmount ?? "",
        itemTitle: widget.itemTitle ?? "",
        typeId: widget.typeId ?? "",
        videoType: widget.videoType ?? "",
        productPackage: widget.productPackage ?? "",
        currency: Constant.currency,
        paymentId: Utils.generateRandomOrderID(),
      );

      await paymentProvider.getPaymentOption();

      userId = await sharedPref.read("userid");
      userName = await sharedPref.read("userfullname");
      userEmail = await sharedPref.read("useremail");
      userMobileNo = await sharedPref.read("usermobile");
      printLog('_getData userId ==> $userId');
      printLog('_getData userName ==> $userName');
      printLog('_getData userEmail ==> $userEmail');
      printLog('_getData userMobileNo ==> $userMobileNo');

      couponStatus = await Utils.configByStatus(status: Constant.couponStatus);
      printLog('_getData couponStatus ==> $couponStatus');

      Future.delayed(Duration.zero).then((value) {
        if (!mounted) return;
        setState(() {});
      });
    } else {
      printLog('_getData payment params already set in provider.');
    }
  }

  @override
  void dispose() {
    LoadingOverlay().hide();
    paymentProvider.clearProvider();
    couponController.dispose();
    super.dispose();
  }

  /* add_transaction API */
  Future addTransaction(
    dynamic pgName,
    packageId,
    description,
    amount,
    paymentId, {
    int paymentType = 0,
    int walletAmount = 0,
  }) async {
    printLog("addTransaction packageId :=====> $packageId");
    printLog("addTransaction description :===> $description");
    printLog("addTransaction amount :========> $amount");
    printLog("addTransaction paymentId :=====> $paymentId");
    printLog("addTransaction paymentType :===> $paymentType");
    printLog("addTransaction walletAmount :==> $walletAmount");
    printLog("addTransaction strCouponCode :=> $strCouponCode");
    await paymentProvider.addTransaction(
      packageId,
      description,
      amount,
      paymentId,
      (pgName == "inapp") ? "" : strCouponCode,
      paymentType: paymentType,
    );

    if (!paymentProvider.payLoading) {
      if (!mounted) return;
      printLog(
        "addTransaction status :===> ${paymentProvider.transSuccessModel.status}",
      );
    }
  }

  /* add_rent_transaction API */
  Future addRentTransaction(
    dynamic pgName,
    videoId,
    amount,
    typeId,
    videoType, {
    int paymentType = 0,
    int walletAmount = 0,
  }) async {
    printLog("addRentTransaction videoId :======> $videoId");
    printLog("addRentTransaction typeId :=======> $typeId");
    printLog("addRentTransaction amount :=======> $amount");
    printLog("addRentTransaction videoType :====> $videoType");
    printLog("addRentTransaction paymentType :==> $paymentType");
    printLog("addRentTransaction walletAmount :=> $walletAmount");
    printLog("addRentTransaction strCouponCode :> $strCouponCode");
    await paymentProvider.addRentTransaction(
      widget.producerId,
      videoId,
      amount,
      typeId,
      videoType,
      widget.subVideoType,
      paymentProvider.paymentId,
      widget.itemTitle,
      (pgName == "inapp") ? "" : strCouponCode,
      paymentType: paymentType,
    );

    if (!paymentProvider.payLoading) {
      if (!mounted) return;
      printLog(
        "addRentTransaction status :===> ${paymentProvider.transSuccessModel.status}",
      );
    }
  }

  /* apply_coupon API */
  Future applyCoupon() async {
    FocusManager.instance.primaryFocus?.unfocus();
    _couponErrorMsg = null;
    _appliedCouponCode = couponController.text.trim();
    if (widget.payType == "Package") {
      await paymentProvider.applyPackageCouponCode(
        strCouponCode,
        widget.itemId,
      );
      if (!paymentProvider.couponLoading) {
        if (paymentProvider.couponModel.status == 200) {
          final double original = double.tryParse(widget.price ?? "0") ?? 0;
          final double discounted =
              double.tryParse(
                paymentProvider.couponModel.result?.discountAmount.toString() ??
                    "0",
              ) ??
              0;
          _appliedCouponSaving =
              "${Constant.currencySymbol}${(original - discounted).toStringAsFixed(2)}";
          couponController.clear();
          paymentProvider.setFinalAmount(
            paymentProvider.couponModel.result?.discountAmount.toString(),
          );
          strCouponCode = paymentProvider.couponModel.result?.uniqueId
              .toString();
          Utils.showToast(paymentProvider.couponModel.message ?? "");
        } else {
          _couponErrorMsg =
              paymentProvider.couponModel.message ?? "Invalid coupon code.";
          _appliedCouponCode = null;
          Utils.showToast(paymentProvider.couponModel.message ?? "");
        }
        if (mounted) setState(() {});
      }
    } else if (widget.payType == "Rent") {
      await paymentProvider.applyRentCouponCode(
        strCouponCode,
        widget.itemId,
        widget.typeId,
        widget.videoType,
        widget.price,
      );
      if (!paymentProvider.couponLoading) {
        if (paymentProvider.couponModel.status == 200) {
          final double original = double.tryParse(widget.price ?? "0") ?? 0;
          final double discounted =
              double.tryParse(
                paymentProvider.couponModel.result?.discountAmount.toString() ??
                    "0",
              ) ??
              0;
          _appliedCouponSaving =
              "${Constant.currencySymbol}${(original - discounted).toStringAsFixed(2)}";
          couponController.clear();
          paymentProvider.setFinalAmount(
            paymentProvider.couponModel.result?.discountAmount.toString(),
          );
          strCouponCode = paymentProvider.couponModel.result?.uniqueId
              .toString();
          Utils.showToast(paymentProvider.couponModel.message ?? "");
        } else {
          _couponErrorMsg =
              paymentProvider.couponModel.message ?? "Invalid coupon code.";
          _appliedCouponCode = null;
          Utils.showToast(paymentProvider.couponModel.message ?? "");
        }
        if (mounted) setState(() {});
      }
    }
  }

  void _removeCoupon() {
    strCouponCode = "";
    _couponErrorMsg = null;
    _appliedCouponCode = null;
    _appliedCouponSaving = null;
    paymentProvider.setFinalAmount(widget.price ?? "");
    if (mounted) {
      setState(() {});
      Utils.showToast(Locales.string(context, "coupon_removed"));
    }
  }

  void _openCouponList() async {
    final String? code = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => CouponList(payType: widget.payType ?? ""),
      ),
    );
    if (code != null && code.isNotEmpty) {
      couponController.text = code;
      strCouponCode = code;
      applyCoupon();
    }
  }

  /* update_transaction_status API — Package / Rent only */
  Future updateTransStatus(dynamic transStatus) async {
    /* Wallet top-up bypasses add_transaction and update_transaction_status.
       Route to the dedicated handler instead. */
    if (widget.payType == "wallet_topup") {
      if (transStatus == 2) {
        final String txnId = _gatewayTxnId ?? "";
        _gatewayTxnId = null;
        await _handleWalletTopupSuccess(txnId);
      } else {
        _gatewayTxnId = null;
        LoadingOverlay().hide();
        // Gateway callback already showed the failure toast
      }
      return;
    }

    LoadingOverlay().show(context);

    int transId = paymentProvider.transSuccessModel.result?[0].id ?? 0;
    printLog("updateTransStatus transId ===> $transId");

    await paymentProvider.updateTransStatus(
      (paymentProvider.payType == "Rent")
          ? 2
          : 1, // 1-Package Transaction, 2-Rent Transaction
      transId,
      transStatus, // 1-Processing, 2-Success, 3-Failed
    );

    if (!paymentProvider.payLoading) {
      if (!mounted) return;
      LoadingOverlay().hide();

      if (paymentProvider.updateStatusModel.status == 200 && transStatus == 2) {
        isPaymentDone = true;
        if (!mounted) return;
        await profileProvider.getProfile(context);

        if (!mounted) return;
        if (kIsWeb) {
          if (context.canPop()) {
            context.pop(isPaymentDone);
          }
          context.pushReplacementNamed(RoutesConstant.homePage);
        } else {
          await bottombarProvider.setBottomNavIndex(0);
          if (!mounted) return;
          Utils.redirectToMainPage(context: context);
        }
      } else {
        if (transStatus == 3) {
          await paymentProvider.setCurrentPayParams(
            payType: widget.payType ?? "",
            itemId: widget.itemId ?? "",
            price: paymentProvider.finalAmount ?? "",
            itemTitle: widget.itemTitle ?? "",
            typeId: widget.typeId ?? "",
            videoType: widget.videoType ?? "",
            productPackage: widget.productPackage ?? "",
            currency: Constant.currency,
            paymentId: Utils.generateRandomOrderID(),
          );
        }
        isPaymentDone = false;
        Utils.showToast(paymentProvider.updateStatusModel.message ?? "");
      }
    }
  }

  /* Wallet top-up success — calls add_wallet_amount via PaymentProvider */
  Future<void> _handleWalletTopupSuccess(String gatewayTxnId) async {
    if (!mounted) return;
    if (gatewayTxnId.isEmpty) {
      LoadingOverlay().hide();
      Utils.showToast(Locales.string(context, "payment_not_processed"));
      return;
    }
    LoadingOverlay().show(context);
    final bool success = await paymentProvider.addWalletAmount(
      userId: Constant.userID?.toString() ?? "",
      amount: paymentProvider.finalAmount ?? "",
      transactionId: gatewayTxnId,
    );
    if (!mounted) return;
    LoadingOverlay().hide();
    if (success) {
      if (!mounted) return;
      await profileProvider.getProfile(context);
      if (!mounted) return;
      final int newBalance =
          paymentProvider.addWalletAmountModel.walletAmount ?? 0;
      printLog("TopupSuccess newBalance ===> $newBalance");
      Utils.showToast(Locales.string(context, "wallet_topup_success"));
      Utils.exitPage(context);
    } else {
      Utils.showToast(paymentProvider.addWalletAmountModel.message ?? "");
    }
  }

  /* ── Wallet-only payment ───────────────────────────────── */
  Future<void> _payWithWallet() async {
    if (!_walletCoversAll) {
      Utils.showToast(Locales.string(context, "insufficient_wallet_balance"));
      return;
    }
    try {
      LoadingOverlay().show(context);
      if (widget.payType == "Package") {
        await addTransaction(
          "wallet",
          paymentProvider.itemId,
          paymentProvider.itemTitle,
          paymentProvider.finalAmount,
          paymentProvider.paymentId,
          paymentType: 1,
        );
      } else if (widget.payType == "Rent") {
        await addRentTransaction(
          "wallet",
          paymentProvider.itemId,
          paymentProvider.finalAmount,
          paymentProvider.typeId,
          paymentProvider.videoType,
          paymentType: 1,
        );
      }
      LoadingOverlay().hide();
      if (paymentProvider.transSuccessModel.result != null &&
          (paymentProvider.transSuccessModel.result?.length ?? 0) > 0) {
        await updateTransStatus(2);
      } else {
        Utils.showToast(paymentProvider.transSuccessModel.message ?? "");
      }
    } on Exception catch (e) {
      printLog("_payWithWallet Exception =====> $e");
      LoadingOverlay().hide();
      if (!mounted) return;
      Utils.showToast(Locales.string(context, "payment_not_processed"));
    }
  }

  void _navigateToWallet() {
    if (kIsWeb) {
      context.go("/${RoutesConstant.walletPage}");
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const Wallet()),
      );
    }
  }

  /* ── Online gateway payment ─────────────────────────────── */
  Future<void> openPayment({required String pgName}) async {
    printLog("openPayment finalAmount ===> ${paymentProvider.finalAmount}");
    try {
      LoadingOverlay().show(context);

      /* ── WALLET TOP-UP: skip add_transaction, open gateway directly ── */
      if (widget.payType == "wallet_topup") {
        LoadingOverlay().hide();
        _launchGateway(pgName);
        return;
      }

      if (_isFreeCheckout) {
        /* ── FREE PACKAGE / RENT: record transaction and mark success immediately ── */
        if (widget.payType == "Package") {
          await addTransaction(
            pgName,
            paymentProvider.itemId,
            paymentProvider.itemTitle,
            paymentProvider.finalAmount,
            paymentProvider.paymentId,
          );
        } else if (widget.payType == "Rent") {
          await addRentTransaction(
            pgName,
            paymentProvider.itemId,
            paymentProvider.finalAmount,
            paymentProvider.typeId,
            paymentProvider.videoType,
          );
        }
        LoadingOverlay().hide();
        await updateTransStatus(2);
      } else {
        /* ── PAID PACKAGE / RENT: open gateway first. Transaction will be recorded on success ── */
        LoadingOverlay().hide();
        _launchGateway(pgName);
      }
    } on Exception catch (e) {
      printLog("openPayment Exception =====> $e");
      LoadingOverlay().hide();
      if (!mounted) return;
      Utils.showToast(Locales.string(context, "cash_payment_msg"));
    }
  }

  /* Shared gateway initializer used by both Package/Rent and Wallet top-up */
  void _launchGateway(String pgName) {
    if (pgName == "flutterwave") {
      _flutterwaveInit();
    }
  }

  bool checkKeysAndContinue({
    required String isLive,
    required bool isBothKeyReq,
    required String key1,
    required String key2,
  }) {
    if (isBothKeyReq) {
      if (key1 == "" || key2 == "") {
        Utils.showToast(Locales.string(context, "payment_not_processed"));
        return false;
      }
    } else {
      if (key1 == "") {
        Utils.showToast(Locales.string(context, "payment_not_processed"));
        return false;
      }
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        await onBackPressed(didPop);
      },
      child: _buildPage(),
    );
  }

  Widget _buildPage() {
    return Scaffold(
      backgroundColor: appBgColor,
      appBar: (kIsWeb || Constant.isTV)
          ? null
          : Utils.myAppBarWithBack(context, "payment_details", true),
      body: SafeArea(child: Center(child: _buildMobilePage())),
    );
  }

  Widget _buildMobilePage() {
    return Container(
      width: Dimens.isBigScreen(context)
          ? MediaQuery.of(context).size.width * 0.5
          : MediaQuery.of(context).size.width,
      margin: Dimens.isBigScreen(context)
          ? const EdgeInsets.fromLTRB(50, 0, 50, 50)
          : const EdgeInsets.all(0),
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (widget.payType != "wallet_topup") ...[
                    _buildPlanCard(),
                    const SizedBox(height: 20),
                  ],
                  if (!_useWallet &&
                      couponStatus != null &&
                      couponStatus == "1" &&
                      widget.payType != "wallet_topup") ...[
                    _buildCouponSection(),
                    const SizedBox(height: 20),
                  ],
                  _buildPriceBreakdown(),
                  const SizedBox(height: 20),
                  if (!_isFreeCheckout && widget.payType != "wallet_topup")
                    _buildPaymentMethodSelector(),
                  if (_isFreeCheckout) const SizedBox(height: 8),
                  if (_useWallet && widget.payType != "wallet_topup")
                    _buildWalletPaymentView(),
                ],
              ),
            ),
          ),
          _buildBottomCTA(),
        ],
      ),
    );
  }

  Widget _buildPlanCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: secondaryBgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: MyText(
              color: white,
              text: widget.itemTitle ?? "",
              multilanguage: false,
              fontsizeNormal: 18,
              fontsizeWeb: 20,
              fontweight: FontWeight.w800,
              maxline: 2,
              overflow: TextOverflow.ellipsis,
              textalign: TextAlign.start,
              fontstyle: FontStyle.normal,
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              MyText(
                color: colorPrimary,
                text: "${Constant.currencySymbol}${widget.price}",
                multilanguage: false,
                fontsizeNormal: 20,
                fontsizeWeb: 22,
                fontweight: FontWeight.w700,
                maxline: 1,
                overflow: TextOverflow.ellipsis,
                textalign: TextAlign.end,
                fontstyle: FontStyle.normal,
              ),
              MyText(
                color: descTextColor,
                text: widget.payType == "Rent" ? "rent" : "per_month",
                multilanguage: true,
                fontsizeNormal: 12,
                fontsizeWeb: 13,
                fontweight: FontWeight.w500,
                maxline: 1,
                overflow: TextOverflow.ellipsis,
                textalign: TextAlign.end,
                fontstyle: FontStyle.normal,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCouponSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            MyText(
              color: white,
              text: "have_a_promo_code",
              multilanguage: true,
              fontsizeNormal: 14,
              fontsizeWeb: 15,
              fontweight: FontWeight.w600,
              maxline: 1,
              overflow: TextOverflow.ellipsis,
              textalign: TextAlign.start,
              fontstyle: FontStyle.normal,
            ),
            const Spacer(),
            GestureDetector(
              onTap: _openCouponList,
              child: MyText(
                color: colorPrimary,
                text: "browse_coupons",
                multilanguage: true,
                fontsizeNormal: 12,
                fontsizeWeb: 13,
                fontweight: FontWeight.w600,
                maxline: 1,
                overflow: TextOverflow.ellipsis,
                textalign: TextAlign.end,
                fontstyle: FontStyle.normal,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (_couponApplied) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: greenColor.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: greenColor.withValues(alpha: 0.3),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  color: greenColor,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      MyText(
                        color: greenColor,
                        text: _appliedCouponCode ?? "",
                        multilanguage: false,
                        fontsizeNormal: 14,
                        fontsizeWeb: 15,
                        fontweight: FontWeight.w700,
                        maxline: 1,
                        overflow: TextOverflow.ellipsis,
                        textalign: TextAlign.start,
                        fontstyle: FontStyle.normal,
                      ),
                      if (_appliedCouponSaving != null)
                        MyText(
                          color: greenColor,
                          text:
                              "${Locales.string(context, "coupon_applied_savings")} ${_appliedCouponSaving!}",
                          multilanguage: false,
                          fontsizeNormal: 12,
                          fontsizeWeb: 13,
                          fontweight: FontWeight.w500,
                          maxline: 1,
                          overflow: TextOverflow.ellipsis,
                          textalign: TextAlign.start,
                          fontstyle: FontStyle.normal,
                        ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: _removeCoupon,
                  child: const Icon(Icons.close, color: greenColor, size: 18),
                ),
              ],
            ),
          ),
        ] else ...[
          Consumer<PaymentProvider>(
            builder: (context, paymentProvider, child) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.only(right: 4),
                    decoration: BoxDecoration(
                      color: secondaryBgColor,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: _couponErrorMsg != null
                            ? redColor.withValues(alpha: 0.6)
                            : descTextColor.withValues(alpha: 0.2),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: couponController,
                            textInputAction: TextInputAction.done,
                            keyboardType: TextInputType.text,
                            maxLines: 1,
                            style: const TextStyle(
                              color: white,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              overflow: TextOverflow.ellipsis,
                            ),
                            decoration: InputDecoration(
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              hintStyle: TextStyle(
                                color: descTextColor,
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                              hintText: Locales.string(
                                context,
                                "coupon_code_hint",
                              ),
                            ),
                            onChanged: (value) {
                              strCouponCode = value.isNotEmpty ? value : "";
                              if (_couponErrorMsg != null) {
                                setState(() => _couponErrorMsg = null);
                              }
                            },
                            onSubmitted: (value) {
                              if (value.isNotEmpty) {
                                strCouponCode = value;
                                applyCoupon();
                              }
                            },
                          ),
                        ),
                        paymentProvider.couponLoading
                            ? Container(
                                width: 70,
                                height: 36,
                                alignment: Alignment.center,
                                child: const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: colorPrimary,
                                  ),
                                ),
                              )
                            : GestureDetector(
                                onTap: () {
                                  if (strCouponCode != null &&
                                      (strCouponCode ?? "").isNotEmpty) {
                                    applyCoupon();
                                  } else {
                                    Utils.showToast(
                                      Locales.string(
                                        context,
                                        "enter_coupon_code",
                                      ),
                                    );
                                  }
                                },
                                child: Container(
                                  margin: const EdgeInsets.all(4),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colorPrimary,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: MyText(
                                    color: black,
                                    text: "apply",
                                    multilanguage: true,
                                    fontsizeNormal: 13,
                                    fontsizeWeb: 14,
                                    fontweight: FontWeight.w700,
                                    maxline: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textalign: TextAlign.center,
                                    fontstyle: FontStyle.normal,
                                  ),
                                ),
                              ),
                      ],
                    ),
                  ),
                  if (_couponErrorMsg != null) ...[
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(
                          Icons.cancel_rounded,
                          color: redColor,
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: MyText(
                            color: redColor,
                            text: _couponErrorMsg!,
                            multilanguage: false,
                            fontsizeNormal: 12,
                            fontsizeWeb: 13,
                            fontweight: FontWeight.w500,
                            maxline: 2,
                            overflow: TextOverflow.ellipsis,
                            textalign: TextAlign.start,
                            fontstyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (paymentProvider.couponLoading) ...[
                    const SizedBox(height: 6),
                    MyText(
                      color: descTextColor,
                      text: "validating_coupon",
                      multilanguage: true,
                      fontsizeNormal: 12,
                      fontsizeWeb: 13,
                      fontweight: FontWeight.w400,
                      maxline: 1,
                      overflow: TextOverflow.ellipsis,
                      textalign: TextAlign.start,
                      fontstyle: FontStyle.italic,
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ],
    );
  }

  Widget _buildPriceBreakdown() {
    return Consumer<PaymentProvider>(
      builder: (context, paymentProvider, child) {
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: secondaryBgColor,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              _buildPriceRow(
                label: "plan_price",
                value: "${Constant.currencySymbol}${widget.price}",
                labelColor: descTextColor,
                valueColor: white,
                isMultilang: true,
              ),
              if (_couponApplied) ...[
                const SizedBox(height: 8),
                _buildPriceRow(
                  label:
                      "${Locales.string(context, "discount")} (${_appliedCouponCode ?? ""})",
                  value:
                      "− ${Constant.currencySymbol}${((double.tryParse(widget.price ?? "0") ?? 0) - (double.tryParse(paymentProvider.finalAmount ?? "0") ?? 0)).toStringAsFixed(2)}",
                  labelColor: greenColor,
                  valueColor: greenColor,
                  isMultilang: false,
                ),
              ],
              const SizedBox(height: 12),
              Divider(color: descTextColor.withValues(alpha: 0.15), height: 1),
              const SizedBox(height: 12),
              _buildPriceRow(
                label: "total",
                value:
                    "${Constant.currencySymbol}${paymentProvider.finalAmount ?? widget.price}",
                labelColor: white,
                valueColor: colorPrimary,
                isMultilang: true,
                isBold: true,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPriceRow({
    required String label,
    required String value,
    required Color labelColor,
    required Color valueColor,
    required bool isMultilang,
    bool isBold = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        MyText(
          color: labelColor,
          text: label,
          multilanguage: isMultilang,
          fontsizeNormal: isBold ? 15 : 14,
          fontsizeWeb: isBold ? 16 : 15,
          fontweight: isBold ? FontWeight.w700 : FontWeight.w500,
          maxline: 1,
          overflow: TextOverflow.ellipsis,
          textalign: TextAlign.start,
          fontstyle: FontStyle.normal,
        ),
        MyText(
          color: valueColor,
          text: value,
          multilanguage: false,
          fontsizeNormal: isBold ? 16 : 14,
          fontsizeWeb: isBold ? 18 : 15,
          fontweight: isBold ? FontWeight.w700 : FontWeight.w500,
          maxline: 1,
          overflow: TextOverflow.ellipsis,
          textalign: TextAlign.end,
          fontstyle: FontStyle.normal,
        ),
      ],
    );
  }

  /* ── Payment Method Selector ────────────────────────────── */
  Widget _buildPaymentMethodSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MyText(
          color: descTextColor,
          text: "select_payment_method",
          multilanguage: true,
          fontsizeNormal: 12,
          fontsizeWeb: 13,
          fontweight: FontWeight.w500,
          maxline: 1,
          overflow: TextOverflow.ellipsis,
          textalign: TextAlign.start,
          fontstyle: FontStyle.normal,
        ),
        const SizedBox(height: 8),
        _buildGatewayList(),
      ],
    );
  }

  Widget _buildGatewayList() {
    if (paymentProvider.loading) {
      return Container(
        height: 120,
        padding: const EdgeInsets.all(20),
        child: Utils.pageLoader(),
      );
    }
    final result = paymentProvider.paymentOptionModel.result;
    if (result == null) {
      return const NoData(title: 'no_payment', subTitle: 'no_payment_desc');
    }

    final List<_GatewayItem> gateways = [];
    if (result.flutterWave?.visibility == "1") {
      gateways.add(
        const _GatewayItem("flutterwave", "download.jpg", "MobileMoney"),
      );
    }

    if (gateways.isEmpty) {
      return const NoData(title: 'no_payment', subTitle: 'no_payment_desc');
    }

    if (_selectedPaymentIndex == null && gateways.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {
            _selectedPaymentIndex = 0;
            paymentProvider.setCurrentPayment(gateways[0].pgName);
          });
        }
      });
    }

    return Column(
      children: List.generate(
        gateways.length,
        (i) => _buildGatewayCard(gateways[i], i),
      ),
    );
  }

  Widget _buildGatewayCard(_GatewayItem item, int index) {
    final bool selected = _selectedPaymentIndex == index;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedPaymentIndex = index;
          paymentProvider.setCurrentPayment(item.pgName);
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: selected
              ? colorPrimary.withValues(alpha: 0.06)
              : secondaryBgColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? colorPrimary
                : descTextColor.withValues(alpha: 0.15),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            MyImage(
              imagePath: item.imageName,
              width: 60,
              height: 28,
              fit: BoxFit.contain,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: MyText(
                color: selected ? colorPrimary : titleTextColor,
                text: item.displayName,
                multilanguage: false,
                fontsizeNormal: 14,
                fontsizeWeb: 15,
                fontweight: FontWeight.w600,
                maxline: 1,
                overflow: TextOverflow.ellipsis,
                textalign: TextAlign.start,
                fontstyle: FontStyle.normal,
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected
                      ? colorPrimary
                      : descTextColor.withValues(alpha: 0.4),
                  width: 2,
                ),
                color: selected
                    ? colorPrimary.withValues(alpha: 0.15)
                    : transparent,
              ),
              child: selected
                  ? Center(
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: colorPrimary,
                          shape: BoxShape.circle,
                        ),
                      ),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomCTA() {
    return Consumer<PaymentProvider>(
      builder: (context, paymentProvider, child) {
        final bool isFree = _isFreeCheckout;
        final bool canProceed =
            isFree || _useWallet || _selectedPaymentIndex != null;
        return Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          decoration: BoxDecoration(
            color: appBgColor,
            border: Border(
              top: BorderSide(color: descTextColor.withValues(alpha: 0.1)),
            ),
          ),
          child: SizedBox(
            width: double.infinity,
            height: 52,
            child: Material(
              color: canProceed ? colorPrimary : grayDark,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: canProceed
                    ? () {
                        if (_useWallet && widget.payType != "wallet_topup") {
                          _payWithWallet();
                        } else {
                          openPayment(
                            pgName: paymentProvider.currentPayment ?? "",
                          );
                        }
                      }
                    : null,
                child: Center(
                  child: MyText(
                    color: black,
                    text: isFree
                        ? "activate_free_subscription"
                        : _useWallet
                        ? "pay_now"
                        : "proceed_to_pay",
                    multilanguage: true,
                    fontsizeNormal: 16,
                    fontsizeWeb: 17,
                    fontweight: FontWeight.w700,
                    maxline: 1,
                    overflow: TextOverflow.ellipsis,
                    textalign: TextAlign.center,
                    fontstyle: FontStyle.normal,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /* ── Wallet Payment View ─────────────────────────────────── */
  Widget _buildWalletPaymentView() {
    final int balance = _walletBalance;
    final bool sufficient = _walletCoversAll;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          /* Available balance card */
          Container(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
            decoration: BoxDecoration(
              color: secondaryBgColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: sufficient
                    ? colorPrimary.withValues(alpha: 0.4)
                    : redColor.withValues(alpha: 0.3),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: sufficient
                        ? colorPrimary.withValues(alpha: 0.12)
                        : redColor.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.account_balance_wallet_rounded,
                    color: sufficient ? colorPrimary : redColor,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      MyText(
                        color: descTextColor,
                        text: "available_balance",
                        multilanguage: true,
                        fontsizeNormal: 12,
                        fontsizeWeb: 13,
                        fontweight: FontWeight.w500,
                        maxline: 1,
                        overflow: TextOverflow.ellipsis,
                        textalign: TextAlign.start,
                        fontstyle: FontStyle.normal,
                      ),
                      const SizedBox(height: 2),
                      MyText(
                        color: sufficient ? colorPrimary : redColor,
                        text: "${Constant.currencySymbol}$balance",
                        multilanguage: false,
                        fontsizeNormal: 20,
                        fontsizeWeb: 22,
                        fontweight: FontWeight.bold,
                        maxline: 1,
                        overflow: TextOverflow.ellipsis,
                        textalign: TextAlign.start,
                        fontstyle: FontStyle.normal,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          if (!sufficient) ...[
            /* Insufficient balance warning */
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: redColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    color: redColor,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: MyText(
                      color: redColor,
                      text: "insufficient_wallet_balance",
                      multilanguage: true,
                      fontsizeNormal: 13,
                      fontsizeWeb: 14,
                      fontweight: FontWeight.w500,
                      maxline: 3,
                      overflow: TextOverflow.ellipsis,
                      textalign: TextAlign.start,
                      fontstyle: FontStyle.normal,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            /* Recharge wallet button */
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: _navigateToWallet,
              child: Container(
                width: double.infinity,
                height: 48,
                decoration: BoxDecoration(
                  border: Border.all(color: colorPrimary, width: 1),
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.add_circle_outline_rounded,
                      color: colorPrimary,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    MyText(
                      color: colorPrimary,
                      text: "recharge_wallet",
                      multilanguage: true,
                      fontsizeNormal: 14,
                      fontsizeWeb: 15,
                      fontweight: FontWeight.w600,
                      maxline: 1,
                      overflow: TextOverflow.ellipsis,
                      textalign: TextAlign.center,
                      fontstyle: FontStyle.normal,
                    ),
                  ],
                ),
              ),
            ),
          ] else ...[
            /* Pay with wallet button */
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: _payWithWallet,
              child: Container(
                width: double.infinity,
                height: 52,
                decoration: Utils.setGradLTRBGWithBorder(
                  colorPrimary,
                  colorPrimaryDark,
                  transparent,
                  10,
                  0,
                ),
                alignment: Alignment.center,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.account_balance_wallet_rounded,
                      color: appBgColor,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    MyText(
                      color: appBgColor,
                      text: "pay_now",
                      multilanguage: true,
                      fontsizeNormal: 16,
                      fontsizeWeb: 17,
                      fontweight: FontWeight.w600,
                      maxline: 1,
                      overflow: TextOverflow.ellipsis,
                      textalign: TextAlign.center,
                      fontstyle: FontStyle.normal,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /* ********* Flutterwave START ********* */
  final _checkoutGuard = PaymentCheckoutGuard();
  bool _checkoutUnresolved = false;
  Future<void> _flutterwaveInit() async {
    if (paymentProvider.loading || paymentProvider.optionError != null) {
      return;
    }

    /* Check Keys */
    bool isContinue = checkKeysAndContinue(
      isLive:
          paymentProvider.paymentOptionModel.result?.flutterWave?.isLive ?? "",
      isBothKeyReq: false,
      key1: paymentProvider.paymentOptionModel.result?.flutterWave?.key1 ?? "",
      key2: "",
    );
    if (!isContinue) return;
    /* Check Keys */

    final gateway = paymentProvider.paymentOptionModel.result?.flutterWave;
    if (gateway?.visibility != '1' ||
        !['0', '1'].contains(gateway?.isLive) ||
        (double.tryParse(paymentProvider.finalAmount ?? '') ?? 0) <= 0 ||
        (userEmail ?? '').trim().isEmpty ||
        Constant.currency.isEmpty ||
        (!const bool.fromEnvironment('ENJOGERERE_ROMANO_STAGING') &&
            (gateway?.isLive != '1' ||
                (gateway?.key1 ?? '').contains('TEST')))) {
      Utils.showToast(
        'Payment configuration or customer details are incomplete.',
      );
      return;
    }
    if (!_checkoutGuard.begin()) return;
    try {
      final Customer customer = Customer(
        email: userEmail ?? "",
        name: userName ?? "",
        phoneNumber: userMobileNo ?? '',
      );

      final Flutterwave flutterwave = Flutterwave(
        context: context,
        publicKey:
            paymentProvider.paymentOptionModel.result?.flutterWave?.key1 ?? "",
        currency: Constant.currency,
        redirectUrl: 'https://www.enjogerere.com',
        txRef: paymentProvider.paymentId ?? const Uuid().v1(),
        amount: paymentProvider.finalAmount.toString().trim(),
        customer: customer,
        paymentOptions: Constant.currency.toUpperCase() == "UGX"
            ? "card,mobilemoneyuganda"
            : "card",
        customization: Customization(title: widget.itemTitle),
        isTestMode:
            paymentProvider.paymentOptionModel.result?.flutterWave?.isLive !=
            "1",
      );
      ChargeResponse? response = await flutterwave.charge();
      if (!mounted) return;
      if (flutterwaveSucceeded(
        response.status,
        response.success,
        response.transactionId?.toString(),
      )) {
        _checkoutUnresolved = true;
        paymentProvider.paymentId = response.transactionId.toString();
        _gatewayTxnId = response.transactionId
            ?.toString(); // Flutterwave transaction ID
        printLog("paymentId ========> ${paymentProvider.paymentId}");
        if (!mounted) return;
        Utils.showToast("Confirming payment with the server...");

        if (widget.payType != "wallet_topup") {
          LoadingOverlay().show(context);
          try {
            if (widget.payType == "Package") {
              await addTransaction(
                "flutterwave",
                paymentProvider.itemId,
                paymentProvider.itemTitle,
                paymentProvider.finalAmount,
                paymentProvider.paymentId,
              );
            } else if (widget.payType == "Rent") {
              await addRentTransaction(
                "flutterwave",
                paymentProvider.itemId,
                paymentProvider.finalAmount,
                paymentProvider.typeId,
                paymentProvider.videoType,
              );
            }
          } finally {
            LoadingOverlay().hide();
          }
        }

        await updateTransStatus(2);
      } else if (response.status == "cancel" ||
          response.status == "cancelled") {
        if (!mounted) return;
        Utils.showToast(Locales.string(context, "payment_cancel"));
      } else {
        _checkoutUnresolved = true;
        Utils.showToast(
          'Payment is unconfirmed. Check your subscription or contact support before paying again.',
        );
      }
    } catch (_) {
      _checkoutUnresolved = true;
      if (mounted)
        Utils.showToast(
          'Checkout was interrupted. Check your subscription or contact support before paying again.',
        );
    } finally {
      _checkoutGuard.finish(unresolved: _checkoutUnresolved);
      LoadingOverlay().hide();
    }
  }
  /* ********* Flutterwave END ********* */

  Future<void> onBackPressed(bool didPop) async {
    if (didPop) return;
    if (kIsWeb) {
      if (context.canPop()) {
        context.pop(isPaymentDone);
      }
    } else {
      if (Navigator.canPop(context)) {
        Navigator.pop(context, isPaymentDone);
      }
    }
  }
}

class _GatewayItem {
  final String pgName;
  final String imageName;
  final String displayName;
  const _GatewayItem(this.pgName, this.imageName, this.displayName);
}

class SuccessPage extends StatefulWidget {
  const SuccessPage({super.key});

  @override
  State<SuccessPage> createState() => _SuccessPageState();
}

class _SuccessPageState extends State<SuccessPage> {
  SharedPre sharedPref = SharedPre();
  late PaymentProvider paymentProvider;
  late BottombarProvider bottombarProvider;
  late ProfileProvider profileProvider;

  @override
  void initState() {
    super.initState();
    paymentProvider = Provider.of<PaymentProvider>(context, listen: false);
    bottombarProvider = Provider.of<BottombarProvider>(context, listen: false);
    profileProvider = Provider.of<ProfileProvider>(context, listen: false);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      String? payType = await sharedPref.read("payType");
      String? itemId = await sharedPref.read("itemId");
      String? price = await sharedPref.read("price");
      String? itemTitle = await sharedPref.read("itemTitle");
      String? typeId = await sharedPref.read("typeId");
      String? videoType = await sharedPref.read("videoType");
      String? productPackage = await sharedPref.read("productPackage");
      String? currency = await sharedPref.read("currency");
      String? paymentId = await sharedPref.read("paymentId");

      /* Save Params */
      await paymentProvider.setCurrentPayParams(
        payType: payType ?? "",
        itemId: itemId ?? "",
        price: price ?? "",
        itemTitle: itemTitle ?? "",
        typeId: typeId ?? "",
        videoType: videoType ?? "",
        productPackage: productPackage ?? "",
        currency: currency ?? "",
        paymentId: paymentId ?? "",
      );
      printLog('_getData payType =========> ${paymentProvider.payType}');
      printLog('_getData itemId ==========> ${paymentProvider.itemId}');
      printLog('_getData finalAmount =====> ${paymentProvider.finalAmount}');
      printLog('_getData itemTitle =======> ${paymentProvider.itemTitle}');
      printLog('_getData typeId ==========> ${paymentProvider.typeId}');
      printLog('_getData videoType =======> ${paymentProvider.videoType}');
      printLog('_getData productPackage ==> ${paymentProvider.productPackage}');
      printLog('_getData currency ========> ${paymentProvider.currency}');
      printLog('_getData paymentId =======> ${paymentProvider.paymentId}');
      Future.delayed(const Duration(milliseconds: 500)).then((value) {
        if (!mounted) return;
        _redirectTo();
      });
    });
  }

  /* update_transaction_status API */
  Future<void> _redirectTo() async {
    LoadingOverlay().show(context);

    int transId = paymentProvider.transSuccessModel.result?[0].id ?? 0;
    printLog("updateTransStatus transId ===> $transId");

    try {
      await paymentProvider.updateTransStatus(
        (paymentProvider.payType == "Rent")
            ? 2
            : 1, // 1-Package Transaction, 2-Rent Transaction
        transId,
        2, // 1-Processing, 2-Success, 3-Failed
      );

      if (!paymentProvider.payLoading) {
        if (!mounted) return;
        LoadingOverlay().hide();

        if (paymentProvider.updateStatusModel.status == 200) {
          await profileProvider.getProfile(context);
          if (!(context.mounted)) return;
          Utils.clearPayParams();
          paymentProvider.clearProvider();
          if (!mounted) return;
          if (kIsWeb) {
            Utils.exitPage(context);
            if (!mounted) return;
            context.pushReplacementNamed(RoutesConstant.homePage);
          } else {
            await bottombarProvider.setBottomNavIndex(0);
            if (!mounted) return;
            Utils.redirectToMainPage(context: context);
          }
        } else {
          Utils.showToast(paymentProvider.updateStatusModel.message ?? "");
        }
      }
    } on Exception catch (e) {
      printLog("updateTransStatus Error ===> ${e.toString()}");
      if (!mounted) return;
      LoadingOverlay().hide();
    }
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: MyText(
          color: greenColor,
          text: "Payment Successful.",
          multilanguage: false,
          fontsizeNormal: 30,
          fontsizeWeb: 40,
          maxline: 1,
          overflow: TextOverflow.ellipsis,
          fontweight: FontWeight.w700,
          textalign: TextAlign.center,
          fontstyle: FontStyle.normal,
        ),
      ),
    );
  }
}

class CancelPage extends StatefulWidget {
  const CancelPage({super.key});

  @override
  State<CancelPage> createState() => _CancelPageState();
}

class _CancelPageState extends State<CancelPage> {
  late PaymentProvider paymentProvider;
  late BottombarProvider bottombarProvider;
  late ProfileProvider profileProvider;

  @override
  void initState() {
    super.initState();
    paymentProvider = Provider.of<PaymentProvider>(context, listen: false);
    bottombarProvider = Provider.of<BottombarProvider>(context, listen: false);
    profileProvider = Provider.of<ProfileProvider>(context, listen: false);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.delayed(const Duration(milliseconds: 500)).then((value) {
        if (!mounted) return;
        _redirectTo();
      });
    });
  }

  /* update_transaction_status API */
  Future<void> _redirectTo() async {
    LoadingOverlay().show(context);

    int transId = paymentProvider.transSuccessModel.result?[0].id ?? 0;
    printLog("updateTransStatus transId ===> $transId");

    try {
      await paymentProvider.updateTransStatus(
        (paymentProvider.payType == "Rent")
            ? 2
            : 1, // 1-Package Transaction, 2-Rent Transaction
        transId,
        3, // 1-Processing, 2-Success, 3-Failed
      );

      if (!paymentProvider.payLoading) {
        if (!mounted) return;
        LoadingOverlay().hide();

        if (paymentProvider.updateStatusModel.status == 200) {
          await profileProvider.getProfile(context);

          Utils.clearPayParams();
          paymentProvider.clearProvider();
          if (!mounted) return;
          if (kIsWeb) {
            Utils.exitPage(context);
            if (!mounted) return;
            context.pushReplacementNamed(RoutesConstant.homePage);
          } else {
            await bottombarProvider.setBottomNavIndex(0);
            if (!mounted) return;
            Utils.redirectToMainPage(context: context);
          }
        } else {
          Utils.showToast(paymentProvider.updateStatusModel.message ?? "");
        }
      }
    } on Exception catch (e) {
      printLog("updateTransStatus Error ===> ${e.toString()}");
      if (!mounted) return;
      LoadingOverlay().hide();
    }
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: MyText(
          color: redColor,
          text: "Payment Cancelled.",
          multilanguage: false,
          fontsizeNormal: 30,
          fontsizeWeb: 40,
          maxline: 1,
          overflow: TextOverflow.ellipsis,
          fontweight: FontWeight.w700,
          textalign: TextAlign.center,
          fontstyle: FontStyle.normal,
        ),
      ),
    );
  }
}
