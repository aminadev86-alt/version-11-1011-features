import 'dart:async';

import 'package:dio/dio.dart';
import 'package:enjogerere/model/paymentoptionmodel.dart';
import 'package:enjogerere/model/subscriptionmodel.dart' as plans;
import 'package:enjogerere/provider/paymentprovider.dart';
import 'package:enjogerere/provider/subscriptionprovider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('navigation loading still permits the first gateway request', () async {
    var calls = 0;
    final provider = PaymentProvider(
      loadOptions: (_) async {
        calls++;
        return PaymentOptionModel(status: 200);
      },
    );
    await provider.setLoading(true);
    await provider.getPaymentOption();
    expect(calls, 1);
    expect(provider.loading, false);
    provider.dispose();
  });
  test('checkout guard blocks double taps and unresolved payment retry', () {
    final guard = PaymentCheckoutGuard();
    expect(guard.begin(), true);
    expect(guard.begin(), false);
    guard.finish(unresolved: false); // definitive cancellation
    expect(guard.begin(), true);
    guard.finish(unresolved: true); // interruption/pending/server rejection
    expect(guard.begin(), false);
  });
  test(
    'only exact provider success plus transaction ID permits verification',
    () {
      expect(flutterwaveSucceeded('successful', true, '123'), true);
      expect(flutterwaveSucceeded('success', true, '123'), true);
      for (final status in [
        'unsuccessful',
        'pending',
        'cancelled',
        'failed',
        null,
      ]) {
        expect(flutterwaveSucceeded(status, true, '123'), false);
      }
      expect(flutterwaveSucceeded('success', false, '123'), false);
      expect(flutterwaveSucceeded('success', true, null), false);
      expect(flutterwaveSucceeded('success', true, ''), false);
    },
  );

  test(
    'empty and absent gateway results are valid; malformed results fail',
    () {
      for (final result in [null, [], <String, dynamic>{}]) {
        expect(
          PaymentOptionModel.fromJson({'status': 200, 'result': result}).result,
          isNotNull,
        );
      }
      for (final result in [
        [1],
        'broken',
        42,
      ]) {
        expect(
          () => PaymentOptionModel.fromJson({'result': result}),
          throwsFormatException,
        );
      }
      expect(
        () => PaymentOptionModel.fromJson({
          'result': {'flutterwave': 'broken'},
        }),
        throwsFormatException,
      );
    },
  );
  test('gateway number/string representations parse without exposing keys', () {
    final result = PaymentOptionModel.fromJson({
      'status': '200',
      'result': {
        'flutterwave': {
          'id': '1',
          'visibility': 1,
          'is_live': 1,
          'key_1': 'public-fixture',
        },
      },
    });
    expect(result.status, 200);
    expect(result.result!.flutterWave!.visibility, '1');
    expect(result.result!.flutterWave!.isLive, '1');
    expect(result.result!.flutterWave!.id, 1);
  });
  test('failed parse clears loading and explicit retry succeeds', () async {
    var calls = 0;
    final provider = PaymentProvider(
      loadOptions: (_) async {
        if (++calls == 1) throw const FormatException();
        return PaymentOptionModel(status: 200);
      },
    );
    await provider.getPaymentOption();
    expect(provider.loading, false);
    expect(provider.optionError, isNotNull);
    await provider.getPaymentOption();
    expect(calls, 2);
    expect(provider.optionError, isNull);
    provider.dispose();
  });
  test(
    'timeout cancels transport; overlapping loads do not duplicate requests',
    () async {
      final pending = Completer<PaymentOptionModel>();
      CancelToken? token;
      var calls = 0;
      final provider = PaymentProvider(
        optionTimeout: const Duration(milliseconds: 5),
        loadOptions: (t) {
          token = t;
          calls++;
          return pending.future;
        },
      );
      final first = provider.getPaymentOption();
      await provider.getPaymentOption();
      await first;
      expect(calls, 1);
      expect(token!.isCancelled, true);
      expect(provider.loading, false);
      expect(provider.optionError, contains('timed out'));
      pending.complete(PaymentOptionModel(status: 200));
      await Future<void>.delayed(Duration.zero);
      expect(provider.paymentOptionModel.status, isNull);
      provider.dispose();
    },
  );
  test(
    'HTTP authorization rejection is actionable and clears loading',
    () async {
      final provider = PaymentProvider(
        loadOptions: (_) async => throw DioException(
          requestOptions: RequestOptions(),
          response: Response(requestOptions: RequestOptions(), statusCode: 403),
        ),
      );
      await provider.getPaymentOption();
      expect(provider.loading, false);
      expect(provider.optionError, contains('rejected'));
      provider.dispose();
    },
  );
  test('clear cancels outstanding fetch and ignores late response', () async {
    final pending = Completer<PaymentOptionModel>();
    final provider = PaymentProvider(loadOptions: (_) => pending.future);
    final load = provider.getPaymentOption();
    provider.clearProvider();
    pending.complete(PaymentOptionModel(status: 200));
    await load;
    expect(provider.loading, false);
    expect(provider.paymentOptionModel.status, isNull);
    provider.dispose();
  });
  test('plans preserve backend eligibility for active, upcoming and upgrade choices', () {
    final model = plans.SubscriptionModel.fromJson({
      'status': '200',
      'result': [
        {
          'id': '1',
          'time': 30,
          'type_id': 1,
          'is_buy': '1',
          'is_active_plan': '1',
        },
        {'id': 2, 'is_buy': 1, 'is_active_plan': 0},
        {'id': 3, 'is_buy': 0, 'is_active_plan': 0},
      ],
    });
    expect(model.result!.map((p) => p.isBuy), [1, 1, 0]);
    expect(model.result!.map((p) => p.isActivePlan), [1, 0, 0]);
    expect(model.result!.first.time, '30');
  });
  test(
    'plan request failure clears loading and retry restores catalogue',
    () async {
      var calls = 0;
      final provider = SubscriptionProvider(
        loadPackages: () async {
          if (++calls == 1) throw const FormatException();
          return plans.SubscriptionModel(status: 200, result: []);
        },
      );
      await provider.getPackages();
      expect(provider.loading, false);
      expect(provider.error, isNotNull);
      await provider.getPackages();
      expect(provider.error, isNull);
      expect(provider.subscriptionModel.status, 200);
      provider.dispose();
    },
  );
}
