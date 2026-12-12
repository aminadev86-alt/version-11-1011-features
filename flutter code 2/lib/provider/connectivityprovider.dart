import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../utils/utils.dart';

class ConnectivityProvider extends ChangeNotifier {
  final Connectivity connectivity = Connectivity();
  List<ConnectivityResult> connectivityResults = [ConnectivityResult.none];
  bool isOnline = true;

  Timer? _offlineTimer;
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  Future<void>? _initialization;
  bool _disposed = false;

  // Startup and splash share one initial check and one listener.
  Future<void> initConnectivity(BuildContext _) =>
      _initialization ??= _initializeConnectivity();

  Future<void> _initializeConnectivity() async {
    try {
      final results = await connectivity.checkConnectivity();
      _updateStatus(results, initial: true);
    } on PlatformException catch (e) {
      printLog("Couldn't check connectivity status: $e");
    } finally {
      if (!_disposed) {
        _subscription ??= connectivity.onConnectivityChanged.listen(
          (results) => _updateStatus(results, initial: false),
        );
      }
    }
  }

  void _updateStatus(List<ConnectivityResult> results, {required bool initial}) {
    if (_disposed) return;
    connectivityResults = results;
    final hasConnection = results.any(
      (result) => result == ConnectivityResult.mobile ||
          result == ConnectivityResult.wifi ||
          result == ConnectivityResult.ethernet,
    );

    if (hasConnection) {
      _offlineTimer?.cancel();
      if (!isOnline) {
        isOnline = true;
        printLog('Connectivity restored');
        notifyListeners();
      }
      return;
    }

    if (initial) {
      // An offline cold start must not attempt the network bootstrap.
      if (isOnline) {
        isOnline = false;
        notifyListeners();
      }
      return;
    }

    // Smooth transient handovers without destroying player/navigation state.
    _offlineTimer?.cancel();
    if (!isOnline) return;
    _offlineTimer = Timer(const Duration(seconds: 3), () {
      if (_disposed || !isOnline) return;
      isOnline = false;
      printLog('Connection unavailable');
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _offlineTimer?.cancel();
    final subscription = _subscription;
    if (subscription != null) unawaited(subscription.cancel());
    super.dispose();
  }
}
