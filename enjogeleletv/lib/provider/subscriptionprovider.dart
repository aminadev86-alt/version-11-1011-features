import 'package:enjogerere/model/subscriptionmodel.dart';
import 'package:enjogerere/webservice/apiservices.dart';
import 'package:flutter/material.dart';

class SubscriptionProvider extends ChangeNotifier {
  SubscriptionModel subscriptionModel = SubscriptionModel();

  bool loading = false; // full page
  bool planLoading = false; // RIGHT SIDE ONLY
  int selectedDuration = 0;
  List<Result> monthList = [];
  List<Result> weekList = [];
  List<Result> yearList = [];
  List<Result> dayList = [];

  List<Result> currentPlans = [];
  int availableDurations = 0;
  Future<void> getPackages() async {
    loading = true;
    notifyListeners();

    subscriptionModel = await ApiService().subscriptionPackage();

    if (subscriptionModel.status == 200) {
      monthList.clear();
      weekList.clear();
      yearList.clear();
      dayList.clear();

      for (var item in subscriptionModel.result ?? []) {
        switch (item.type) {
          case "Month":
            monthList.add(item);
            break;
          case "Week":
            weekList.add(item);
            break;
          case "Year":
            yearList.add(item);
            break;
          case "Day":
            dayList.add(item);
            break;
        }
      }

      /// default
      currentPlans =
          monthList.isNotEmpty ? monthList : subscriptionModel.result!;
    }

    loading = false;
    notifyListeners();
  }

  /// 🔥 CHANGE PLAN TYPE
  void changePlanType(int index) async {
    planLoading = true;
    selectedDuration = index;
    notifyListeners();

    await Future.delayed(const Duration(milliseconds: 600)); // smooth UX

    switch (index) {
      case 0:
        currentPlans = monthList;
        break;
      case 1:
        currentPlans = weekList;
        break;
      case 2:
        currentPlans = yearList;
        break;
      case 3:
        currentPlans = dayList;
        break;
    }

    planLoading = false;
    notifyListeners();
  }
}
