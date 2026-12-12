import 'package:enjogerere/pages/tv_account_access.dart';
import 'dart:io';
import 'package:enjogerere/model/subscriptionmodel.dart';
import 'package:enjogerere/provider/homeprovider.dart';
import 'package:enjogerere/provider/subscriptionprovider.dart';
import 'package:enjogerere/subscription/allpayment.dart';
import 'package:enjogerere/utils/color.dart';

import 'package:enjogerere/utils/constant.dart';
import 'package:enjogerere/utils/utils.dart';
import 'package:enjogerere/widget/focusbase.dart';
import 'package:enjogerere/widget/myimage.dart';
import 'package:enjogerere/widget/mytext.dart';
import 'package:enjogerere/widget/nodata.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:sidebarx/sidebarx.dart';

class Subscription extends StatefulWidget {
  final SidebarXController controller;
  final String fromPage;
  const Subscription(
      {super.key, required this.controller, required this.fromPage});

  @override
  State<Subscription> createState() => _SubscriptionState();
}

class _SubscriptionState extends State<Subscription> {
  late SubscriptionProvider provider;
  int selectedDuration = 0; // 0=Monthly,1=Quarterly,2=Yearly
  final ScrollController _planScrollController = ScrollController();
  int focusedColumn = 0; // 0 = left panel, 1 = right plans
  int focusedLeftIndex = 0; // duration index
  int focusedPlanIndex = 0; // plan index
  final FocusNode _pageFocusNode = FocusNode();

  bool _initialFocusDone = false;
  @override
  void initState() {
    super.initState();

    provider = context.read<SubscriptionProvider>();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_initialFocusDone) {
        _pageFocusNode.requestFocus();
        _initialFocusDone = true;
        if(!Constant.isTV)provider.getPackages();
      }
    });
  }

  @override
  void dispose() {
    super.dispose();
  }

  void _scrollPlanToCenter(int index) {
    const itemHeight = 420.0 + 24; // card height + spacing

    final offset = (index * itemHeight) -
        (_planScrollController.position.viewportDimension / 2) +
        (itemHeight / 2);

    _planScrollController.animateTo(
      offset.clamp(
        0.0,
        _planScrollController.position.maxScrollExtent,
      ),
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  // ---------------------------------------------------------------------------
  // KEY HANDLER (🔥 CORE LOGIC)
  // ---------------------------------------------------------------------------

  KeyEventResult _onKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent || !mounted) return KeyEventResult.ignored;

    final p = context.read<SubscriptionProvider>();

    switch (event.logicalKey) {
      /// ⬅ LEFT
      case LogicalKeyboardKey.arrowLeft:
        if (focusedColumn == 1) {
          focusedColumn = 0;
          focusedPlanIndex = -1;
          focusedLeftIndex = 0;
          setState(() {});
        } else {
          if (widget.fromPage == "home") {
            context.read<HomeProvider>().setSidebarFocusNode();
          }
        }
        return KeyEventResult.handled;

      /// ➡ RIGHT
      case LogicalKeyboardKey.arrowRight:
        if (focusedColumn == 0 && p.currentPlans.isNotEmpty) {
          focusedColumn = 1;
          focusedPlanIndex = 0;
          focusedLeftIndex = -1;
          _scrollPlanToCenter(focusedPlanIndex);
          setState(() {});
        }
        return KeyEventResult.handled;

      /// ⬆ UP
      case LogicalKeyboardKey.arrowUp:
        if (focusedColumn == 0) {
          moveLeftFocusUp(provider);
          setState(() {});
        } else {
          if (focusedPlanIndex > 0) {
            focusedPlanIndex--;
            _scrollPlanToCenter(focusedPlanIndex);
          }
        }
        setState(() {});
        return KeyEventResult.handled;

      /// ⬇ DOWN
      case LogicalKeyboardKey.arrowDown:
        if (focusedColumn == 0) {
          moveLeftFocusDown(provider);
          setState(() {});
        } else {
          if (focusedPlanIndex < p.currentPlans.length - 1) {
            focusedPlanIndex++;
            _scrollPlanToCenter(focusedPlanIndex);
          }
        }
        setState(() {});
        return KeyEventResult.handled;

      /// ▶ OK / ENTER
      case LogicalKeyboardKey.select:
      case LogicalKeyboardKey.enter:
        if (focusedColumn == 0) {
          p.changePlanType(focusedLeftIndex);
          focusedPlanIndex = 0;
          focusedColumn = 1;
          focusedLeftIndex = -1;
        } else {
          _checkAndPay(p.currentPlans[focusedPlanIndex]);
        }
        setState(() {});
        return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  List<int> getAvailableDurations(SubscriptionProvider p) {
    final List<int> result = [];

    if (p.monthList.isNotEmpty) result.add(0); // Monthly
    if (p.weekList.isNotEmpty) result.add(1); // Weekly
    if (p.yearList.isNotEmpty) result.add(2); // Yearly
    if (p.dayList.isNotEmpty) result.add(3); // Daily

    return result;
  }

  void moveLeftFocusDown(SubscriptionProvider p) {
    final available = getAvailableDurations(p);

    final currentPos = available.indexOf(focusedLeftIndex);

    if (currentPos == -1) {
      // safety fallback
      focusedLeftIndex = available.first;
      return;
    }

    // wrap-around
    final nextPos = (currentPos + 1) % available.length;
    focusedLeftIndex = available[nextPos];
  }

  void moveLeftFocusUp(SubscriptionProvider p) {
    final available = getAvailableDurations(p);

    final currentPos = available.indexOf(focusedLeftIndex);

    if (currentPos == -1) {
      focusedLeftIndex = available.first;
      return;
    }

    final prevPos = (currentPos - 1 + available.length) % available.length;
    focusedLeftIndex = available[prevPos];
  }

  @override
  Widget build(BuildContext context) {
    if(Constant.isTV)return const TvAccountAccess();
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Consumer<SubscriptionProvider>(
          builder: (_, p, __) {
            if (p.loading) {
              return const SubscriptionShimmer();
            }

            final plans = p.subscriptionModel.result ?? [];
            if (plans.isEmpty) {
              return const NoData(title: "", subTitle: "");
            }

            return Focus(
              focusNode: _pageFocusNode,
              autofocus: true,
              onKeyEvent: _onKeyEvent,
              onFocusChange: (a) {
                if (a) {
                  focusedColumn = 0; // 0 = left panel, 1 = right plans
                  focusedLeftIndex = 0; // duration index
                  focusedPlanIndex = -1;
                  setState(() {});
                } else {
                  focusedColumn = 0; // 0 = left panel, 1 = right plans
                  focusedLeftIndex = -1; // duration index
                  focusedPlanIndex = -1;
                  setState(() {});
                }
              },
              child: Row(
                children: [
                  /// LEFT PANEL
                  ///
                  _leftPanel(p),

                  /// RIGHT SUBSCRIPTION CARD
                  /// RIGHT SUBSCRIPTION CARD (VERTICAL LIST)
                  Expanded(
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(30, 30, 30, 10),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              ShaderMask(
                                shaderCallback: (bounds) {
                                  return const LinearGradient(
                                    colors: [
                                      Color(0xFF00E5FF), // Cyan
                                      Color(0xFF00E676), // Green
                                      Color(0xFFFFEB3B), // Yellow
                                      Color(0xFFFFA726), // Orange
                                    ],
                                    stops: [0.0, 0.35, 0.65, 1.0],
                                    begin: Alignment.centerLeft,
                                    end: Alignment.centerRight,
                                  ).createShader(bounds);
                                },
                                child: const Text(
                                  "Ffe Tusinga",
                                  style: TextStyle(
                                    color: Colors.white, // IMPORTANT
                                    fontSize: 28,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                              ),
                              MyImage(
                                imagePath: "appicon.png",
                                height: 40,
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.all(30),
                            child: Consumer<SubscriptionProvider>(
                              builder: (_, p, __) {
                                /// 🔄 LOADING
                                if (p.planLoading) {
                                  return _verticalPlanLoader();
                                }

                                /// ❌ EMPTY
                                if (p.currentPlans.isEmpty) {
                                  return const Center(
                                    child: Text(
                                      "No Plans Available",
                                      style: TextStyle(color: Colors.white70),
                                    ),
                                  );
                                }

                                /// ✅ VERTICAL SCROLLING LIST
                                return ListView.separated(
                                  controller: _planScrollController,
                                  itemCount: p.currentPlans.length,
                                  padding: const EdgeInsets.only(right: 10),
                                  separatorBuilder: (_, __) =>
                                      const SizedBox(height: 24),
                                  itemBuilder: (context, index) {
                                    final plan = p.currentPlans[index];
                                    bool focused = focusedPlanIndex == index;

                                    return AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 150),
                                      decoration: BoxDecoration(
                                        color: focused
                                            ? Colors.grey.shade700
                                            : Colors.grey.shade800,
                                        borderRadius: BorderRadius.zero,
                                        border: Border.all(
                                          color: focused
                                              ? Colors.white
                                              : Colors.transparent,
                                          width: 2,
                                        ),
                                      ),
                                      child: _subscriptionCard(plan),
                                    );
                                  },
                                );
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // LEFT PANEL
  // ---------------------------------------------------------------------------

  Widget _leftPanel(SubscriptionProvider p) {
    return SizedBox(
      width: 350,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(30, 40, 20, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (p.monthList.isNotEmpty) ...[
              _durationButton(p, "Monthly", 0, focusedLeftIndex == 0),
              const SizedBox(height: 10),
            ],
            if (p.weekList.isNotEmpty) ...[
              _durationButton(p, "Weekly", 1, focusedLeftIndex == 1),
              const SizedBox(height: 10),
            ],
            if (p.yearList.isNotEmpty) ...[
              _durationButton(p, "Yearly", 2, focusedLeftIndex == 2),
              const SizedBox(height: 10),
            ],
            if (p.dayList.isNotEmpty) ...[
              _durationButton(p, "Daily", 3, focusedLeftIndex == 3),
              const SizedBox(height: 10),
            ],
            _featureItem(
              "1000+",
              "More shows & movies than anywhere",
              "popcorn.png",
            ),
            const Divider(color: gray),
            _featureItem(
              "Full HD",
              "Stream in up to Full HD quality",
              "hd.png",
            ),
            const Divider(color: gray),
            _featureItem(
              "Multi-Screen",
              "Multiple device connectivity available",
              "multiscreen.jpg",
            ),
            const SizedBox(height: 20),
            _titleDivider("Available On"),
            const SizedBox(height: 5),
            Wrap(
              spacing: 10,
              children: [
                _availableOn("androidtv.png"),
                _availableOn("appletv.png"),
                _availableOn("firetvstick.png"),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _titleDivider(String text) {
    return Row(
      children: [
        const Expanded(child: Divider(color: gray)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Text(
            text,
            style: const TextStyle(color: Colors.white70),
          ),
        ),
        const Expanded(child: Divider(color: gray)),
      ],
    );
  }

  Widget _durationButton(
      SubscriptionProvider p, String title, int index, bool focused) {
    final selected = p.selectedDuration == index;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      height: 42,
      alignment: Alignment.center,
      decoration: BoxDecoration(
          color: focused ? Colors.white : Colors.grey.shade900,
          borderRadius: BorderRadius.zero,
          border: Border.all(color: selected ? white : transparentColor)),
      child: Text(
        title,
        style: TextStyle(
          color: focused
              ? black
              : selected
                  ? Colors.white
                  : Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _featureItem(
    String text,
    String decoration,
    String icon,
  ) {
    return Row(
      children: [
        MyImage(
          imagePath: icon,
          width: 35,
          height: 35,
          color: white,
        ),
        const SizedBox(width: 20),
        SizedBox(
          width: 200,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MyText(
                text: text,
                color: white,
                fontsizeNormal: 16,
                fontsizeWeb: 16,
                fontweight: FontWeight.bold,
              ),
              MyText(
                text: decoration,
                color: grayDark,
                maxline: 2,
                fontsizeNormal: 16,
                fontsizeWeb: 14,
                fontweight: FontWeight.w600,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _availableOn(
    String icon,
  ) {
    return Container(
      height: 40,
      width: 80,
      decoration: BoxDecoration(
          color: const Color.fromARGB(255, 24, 24, 24),
          borderRadius: BorderRadius.zero),
      child: MyImage(
        imagePath: icon,
        width: 40,
        height: 40,
        fit: BoxFit.contain,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // SUBSCRIPTION CARD
  // ---------------------------------------------------------------------------

  Widget _subscriptionCard(Result plan) {
    final isActive = plan.isActivePlan == 1;

    return Container(
      decoration: BoxDecoration(
        color: Colors.grey.shade800,
        borderRadius: BorderRadius.zero,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min, // ✅ IMPORTANT
          children: [
            /// TITLE
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 30),
              child: Text(
                plan.name ?? "",
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 34,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            const SizedBox(height: 20),

            /// BENEFITS
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 30),
              child: Column(
                children: _buildPlanBenefits(plan),
              ),
            ),

            const Divider(
              indent: 30,
              endIndent: 30,
            ),

            /// PRICE + BUTTON
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 30),
              child: Row(
                children: [
                  Text(
                    "UGX${plan.price} / ${plan.time}",
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  FocusBase(
                    focusColor: Colors.white,
                    onPressed: () => _checkAndPay(plan),
                    onFocus: (_) {},
                    child: Container(
                      height: 50,
                      padding: const EdgeInsets.symmetric(horizontal: 26),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isActive ? Colors.grey : Colors.greenAccent,
                        borderRadius: BorderRadius.zero,
                      ),
                      child: Text(
                        isActive ? "Current Plan" : "",
                        style: TextStyle(
                          color: isActive ? Colors.black54 : Colors.black,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  )
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildPlanBenefits(Result plan) {
    return (plan.data ?? [])
        .map(
          (e) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                // We removed the condition; now it's always a green check
                const Icon(
                  Icons.check_circle,
                  color: Colors.greenAccent,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    e.packageKey ?? "", // The benefit name
                    style: const TextStyle(color: Colors.white70),
                  ),
                )
              ],
            ),
          ),
        )
        .toList();
  }

  Widget _verticalPlanLoader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _shimmerBox(height: 40, width: 200),
        const SizedBox(height: 20),
        _shimmerBox(height: 24, width: double.infinity),
        const SizedBox(height: 14),
        _shimmerBox(height: 24, width: double.infinity),
        const SizedBox(height: 14),
        _shimmerBox(height: 24, width: double.infinity),
        const SizedBox(height: 30),
        _shimmerBox(height: 50, width: 180),
      ],
    );
  }

  Widget _shimmerBox({required double height, required double width}) {
    return Container(
      height: height,
      width: width,
      decoration: BoxDecoration(
        color: Colors.grey.shade800,
        borderRadius: BorderRadius.zero,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // PAYMENT
  // ---------------------------------------------------------------------------

  Future<void> _checkAndPay(Result plan) async {
    if (Constant.userID == null) {
      Utils.openLogin(context: context, controller: widget.controller);
      return;
    }

    if (plan.isBuy == 1) {
      Utils.showSnackbar(context, "info", "Already purchased", true);
      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AllPayment(
          payType: 'Package',
          itemId: plan.id.toString(),
          price: plan.price.toString(),
          itemTitle: plan.name ?? "",
          typeId: '',
          videoType: '',
          productPackage: Platform.isIOS
              ? plan.iosProductPackage ?? ""
              : plan.androidProductPackage ?? "",
          currency: Constant.currencySymbol,
        ),
      ),
    );
  }
}

class SubscriptionShimmer extends StatelessWidget {
  const SubscriptionShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        /// LEFT PANEL SHIMMER
        Container(
          width: 350,
          padding: const EdgeInsets.fromLTRB(30, 40, 20, 40),
          child: Column(
            children: [
              _shimmerBox(height: 52),
              const SizedBox(height: 14),
              _shimmerBox(height: 52),
              const SizedBox(height: 14),
              _shimmerBox(height: 52),
              const SizedBox(height: 40),
              _shimmerBox(height: 70),
              const SizedBox(height: 14),
              _shimmerBox(height: 70),
            ],
          ),
        ),

        /// RIGHT PANEL SHIMMER
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(30),
            child: ListView.separated(
              itemCount: 3,
              separatorBuilder: (_, __) => const SizedBox(height: 24),
              itemBuilder: (_, __) => _subscriptionCardShimmer(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _shimmerBox({required double height}) {
    return Container(
      width: double.infinity,
      height: height,
      decoration: BoxDecoration(
        color: Colors.grey.shade800,
        borderRadius: BorderRadius.zero,
      ),
    );
  }

  Widget _subscriptionCardShimmer() {
    return Container(
      height: 420,
      decoration: BoxDecoration(
        color: Colors.grey.shade800,
        borderRadius: BorderRadius.zero,
      ),
      padding: const EdgeInsets.all(30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _shimmerLine(width: 200, height: 34),
          const SizedBox(height: 24),
          _shimmerLine(width: double.infinity),
          const SizedBox(height: 14),
          _shimmerLine(width: double.infinity),
          const SizedBox(height: 14),
          _shimmerLine(width: double.infinity),
          const Spacer(),
          Row(
            children: [
              _shimmerLine(width: 120, height: 26),
              const Spacer(),
              _shimmerButton(),
            ],
          ),
        ],
      ),
    );
  }

  Widget _shimmerLine({double width = double.infinity, double height = 18}) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.grey.shade700,
        borderRadius: BorderRadius.zero,
      ),
    );
  }

  Widget _shimmerButton() {
    return Container(
      height: 50,
      width: 160,
      decoration: BoxDecoration(
        color: Colors.grey.shade700,
        borderRadius: BorderRadius.zero,
      ),
    );
  }
}
