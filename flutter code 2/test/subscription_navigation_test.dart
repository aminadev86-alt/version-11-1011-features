import 'dart:async';

import 'package:enjogerere/model/subscriptionmodel.dart';
import 'package:enjogerere/provider/subscriptionprovider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('navigation spinner permits the first plan request and blocks duplicates', () async {
    final pending = Completer<SubscriptionModel>();
    var calls = 0;
    final provider = SubscriptionProvider(loadPackages: () {
      calls++;
      return pending.future;
    });
    await provider.setLoading(true); // Existing Utils.openSubscription route.
    final first = provider.getPackages();
    await provider.getPackages();
    expect(calls, 1);
    pending.complete(SubscriptionModel(status: 200, result: []));
    await first;
    expect(provider.loading, false);
    expect(provider.subscriptionModel.status, 200);
    provider.dispose();
  });

  test('navigation reset ignores the old request without releasing a newer request', () async {
    final old = Completer<SubscriptionModel>();
    final current = Completer<SubscriptionModel>();
    var calls = 0;
    final provider = SubscriptionProvider(loadPackages: () => ++calls == 1 ? old.future : current.future);
    final first = provider.getPackages();
    provider.clearProvider();
    await provider.setLoading(true);
    final second = provider.getPackages();
    old.complete(SubscriptionModel(status: 500));
    await first;
    expect(provider.loading, true);
    expect(provider.error, isNull);
    expect(provider.subscriptionModel.status, isNull);
    await provider.getPackages();
    expect(calls, 2);
    current.complete(SubscriptionModel(status: 200, result: []));
    await second;
    expect(provider.loading, false);
    expect(provider.subscriptionModel.status, 200);
    provider.dispose();
  });

  test('plan response after provider disposal is ignored', () async {
    final pending = Completer<SubscriptionModel>();
    final provider = SubscriptionProvider(loadPackages: () => pending.future);
    final request = provider.getPackages();
    provider.dispose();
    pending.complete(SubscriptionModel(status: 200));
    await request;
    expect(provider.subscriptionModel.status, isNull);
  });
}
