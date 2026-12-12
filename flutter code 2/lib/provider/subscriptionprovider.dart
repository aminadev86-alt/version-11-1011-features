import 'dart:async';

import '../utils/utils.dart';
import '../model/subscriptionmodel.dart';
import '../webservice/apiservices.dart';

import 'package:flutter/material.dart';

class SubscriptionProvider extends ChangeNotifier {
  SubscriptionProvider({Future<SubscriptionModel> Function()? loadPackages})
    : _loadPackages =
          loadPackages ?? (() => ApiService().subscriptionPackage());
  final Future<SubscriptionModel> Function() _loadPackages;
  String? error;
  int _generation = 0;
  bool _requestActive = false;

  SubscriptionModel subscriptionModel = SubscriptionModel();

  bool loading = false;

  Future setLoading(bool loading) async {
    this.loading = loading;
    notifyListeners();
  }

  Future<void> getPackages() async {
    // Navigation primes the spinner before this screen starts its request.
    if (_requestActive) return;
    _requestActive = true;
    final generation = ++_generation;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final model = await _loadPackages().timeout(const Duration(seconds: 25));
      if (generation != _generation) return;
      subscriptionModel = model;
      if (model.status != 200)
        error = 'Subscription plans are unavailable. Please retry.';
    } catch (_) {
      if (generation != _generation) return;
      error = 'Unable to load plans. Check your connection and retry.';
    } finally {
      if (generation == _generation) {
        _requestActive = false;
        loading = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    ++_generation;
    _requestActive = false;
    super.dispose();
  }

  void clearProvider() {
    ++_generation;
    _requestActive = false;
    error = null;
    printLog("<================ clearSubscriptionProvider ================>");
    subscriptionModel = SubscriptionModel();
    loading = false;
  }
}
