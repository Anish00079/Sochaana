import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nepal_quiz/mobile_ads.dart';

class FakeAds implements AdsGateway {
  final calls = <String>[];
  bool allowed = true,
      privacy = true,
      failUpdate = false,
      failConfigure = false;
  Completer<void>? form;
  @override
  Future<void> configure() async {
    calls.add('configure');
    if (failConfigure) throw StateError('configuration failed');
  }

  @override
  Future<void> updateConsent() async {
    calls.add('update');
    if (failUpdate) throw StateError('network unavailable');
  }

  @override
  Future<void> gatherConsent() async {
    calls.add('form');
    await form?.future;
  }

  @override
  Future<bool> canRequestAds() async {
    calls.add('eligible');
    return allowed;
  }

  @override
  Future<bool> privacyOptionsRequired() async => privacy;
  @override
  Future<void> showPrivacyOptions() async {
    calls.add('privacy');
    await form?.future;
  }

  @override
  Future<void> initialize() async {
    calls.add('initialize');
  }
}

void main() {
  testWidgets('only the active page loads; returning does not reload its ad', (
    tester,
  ) async {
    final controller = AdsController(gateway: FakeAds(), enabled: true);
    await controller.start();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    var requests = 0;
    messenger.setMockMessageHandler('plugins.flutter.io/google_mobile_ads', (
      _,
    ) async {
      requests++;
      return const StandardMethodCodec().encodeSuccessEnvelope(null);
    });
    addTearDown(() {
      messenger.setMockMessageHandler(
        'plugins.flutter.io/google_mobile_ads',
        null,
      );
      controller.dispose();
    });
    Future<void> select(int page) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 400,
              child: Column(
                children: [
                  NativeAdPanel(
                    key: const ValueKey('home-ad'),
                    controller: controller,
                    active: page == 0,
                  ),
                  NativeAdPanel(
                    key: const ValueKey('world-ad'),
                    controller: controller,
                    active: page == 1,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await select(-1);
    expect(requests, 0);
    await select(0);
    expect(requests, 1);
    await select(1);
    expect(requests, 2);
    await select(0);
    expect(requests, 2);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  test('only explicit live release uses the publisher ad unit', () {
    for (final release in [false, true]) {
      for (final live in [false, true]) {
        expect(
          nativeAdUnit(release: release, live: live),
          release && live ? androidNativeAdUnit : androidTestNativeAdUnit,
        );
      }
    }
  });

  test(
    'configuration and completed consent precede one SDK initialization',
    () async {
      final gateway = FakeAds()..form = Completer<void>();
      final controller = AdsController(gateway: gateway, enabled: true);
      addTearDown(controller.dispose);
      final first = controller.start();
      final second = controller.start();
      await Future<void>.delayed(Duration.zero);
      expect(gateway.calls, ['configure', 'update', 'form']);
      expect(controller.ready, isFalse);
      gateway.form!.complete();
      await Future.wait([first, second]);
      await controller.start();
      expect(gateway.calls.where((c) => c == 'initialize').length, 1);
      expect(controller.ready, isTrue);
      expect(controller.privacyRequired, isTrue);
    },
  );

  test(
    'denied consent or an offline first launch never initializes ads',
    () async {
      for (final fail in [false, true]) {
        final gateway = FakeAds()
          ..allowed = false
          ..failUpdate = fail;
        final controller = AdsController(gateway: gateway, enabled: true);
        await controller.start();
        expect(controller.ready, isFalse);
        expect(gateway.calls, isNot(contains('initialize')));
        expect(controller.busy, isFalse);
        controller.dispose();
      }
    },
  );

  test(
    'valid cached UMP permission permits initialization after an update error',
    () async {
      final gateway = FakeAds()..failUpdate = true;
      final controller = AdsController(gateway: gateway, enabled: true);
      addTearDown(controller.dispose);
      await controller.start();
      expect(controller.ready, isTrue);
      expect(gateway.calls, contains('initialize'));
    },
  );

  test('request configuration failure fails closed', () async {
    final gateway = FakeAds()..failConfigure = true;
    final controller = AdsController(gateway: gateway, enabled: true);
    addTearDown(controller.dispose);
    await controller.start();
    expect(controller.ready, isFalse);
    expect(gateway.calls, ['configure']);
  });

  test('privacy changes immediately hide ads and respect withdrawal without reinitializing', () async {
    final gateway = FakeAds();
    final controller = AdsController(gateway: gateway, enabled: true);
    addTearDown(controller.dispose);
    await controller.start();
    gateway.form = Completer<void>();
    final updating = controller.openPrivacyOptions();
    expect(controller.ready, isFalse);
    expect(controller.busy, isTrue);
    await controller
        .openPrivacyOptions(); // Concurrent taps must not open a second form.
    gateway.allowed = false;
    gateway.form!.complete();
    await updating;
    expect(controller.ready, isFalse);
    expect(gateway.calls.where((c) => c == 'privacy').length, 1);
    gateway.allowed = true;
    await controller.openPrivacyOptions();
    expect(controller.ready, isTrue);
    expect(gateway.calls.where((c) => c == 'initialize').length, 1);
  });

  test(
    'late consent callback after disposal cannot initialize the SDK',
    () async {
      final gateway = FakeAds()..form = Completer<void>();
      final controller = AdsController(gateway: gateway, enabled: true);
      final starting = controller.start();
      await Future<void>.delayed(Duration.zero);
      controller.dispose();
      gateway.form!.complete();
      await starting;
      expect(gateway.calls, isNot(contains('initialize')));
    },
  );

  testWidgets('disabled platforms show no ad and make no SDK calls', (
    tester,
  ) async {
    final gateway = FakeAds();
    final controller = AdsController(gateway: gateway, enabled: false);
    addTearDown(controller.dispose);
    await controller.start();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: NativeAdPanel(controller: controller)),
      ),
    );
    await tester.pumpAndSettle();
    expect(gateway.calls, isEmpty);
    expect(find.text('Advertisement'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a narrow container does not request or clip a native ad', (
    tester,
  ) async {
    final controller = AdsController(gateway: FakeAds(), enabled: true);
    addTearDown(controller.dispose);
    await controller.start();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 280,
            child: NativeAdPanel(controller: controller),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Advertisement'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
