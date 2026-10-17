import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'language.dart';

const androidNativeAdUnit = 'ca-app-pub-5537754041902763/6379145395';
const androidTestNativeAdUnit = 'ca-app-pub-3940256099942544/2247696110';

// Even release APKs are previews unless live ads are explicitly enabled.
String nativeAdUnit({required bool release, required bool live}) =>
    release && live ? androidNativeAdUnit : androidTestNativeAdUnit;

abstract interface class AdsGateway {
  Future<void> configure();
  Future<void> updateConsent();
  Future<void> gatherConsent();
  Future<bool> canRequestAds();
  Future<bool> privacyOptionsRequired();
  Future<void> showPrivacyOptions();
  Future<void> initialize();
}

class GoogleAdsGateway implements AdsGateway {
  @override
  Future<void> configure() => MobileAds.instance.updateRequestConfiguration(
    RequestConfiguration(
      // Publisher confirmed a general audience, not directed at children.
      // Do not assert that individual users are adults.
      ageRestrictedTreatment: AgeRestrictedTreatment.unspecified,
      maxAdContentRating: MaxAdContentRating.pg,
    ),
  );

  @override
  Future<void> updateConsent() {
    final done = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () => done.complete(),
      (error) => done.completeError(StateError(error.message)),
    );
    return done.future;
  }

  @override
  Future<void> gatherConsent() async {
    FormError? failure;
    await ConsentForm.loadAndShowConsentFormIfRequired(
      (error) => failure = error,
    );
    if (failure != null) throw StateError(failure!.message);
  }

  @override
  Future<bool> canRequestAds() => ConsentInformation.instance.canRequestAds();

  @override
  Future<bool> privacyOptionsRequired() async =>
      await ConsentInformation.instance.getPrivacyOptionsRequirementStatus() ==
      PrivacyOptionsRequirementStatus.required;

  @override
  Future<void> showPrivacyOptions() async {
    FormError? failure;
    await ConsentForm.showPrivacyOptionsForm((error) => failure = error);
    if (failure != null) throw StateError(failure!.message);
  }

  @override
  Future<void> initialize() async {
    await MobileAds.instance.initialize();
  }
}

/// Owns consent and SDK initialization for one app launch. No ad request may
/// start until the SDK is initialized AND UMP says ads may be requested.
class AdsController extends ChangeNotifier {
  AdsController({required this.gateway, required this.enabled});
  factory AdsController.android() => AdsController(
    gateway: GoogleAdsGateway(),
    enabled:
        !kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android &&
        const bool.fromEnvironment('ADS_ENABLED', defaultValue: true),
  );
  final AdsGateway gateway;
  final bool enabled;
  bool ready = false, busy = false, privacyRequired = false;
  bool _initialized = false, _disposed = false;
  Future<void>? _start;
  String? error;

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  Future<void> start() {
    if (!enabled || _disposed) return Future.value();
    return _start ??= _prepare();
  }

  Future<void> _prepare() async {
    busy = true;
    _changed();
    try {
      await gateway.configure();
      try {
        await gateway.updateConsent();
        if (_disposed) return;
        await gateway.gatherConsent();
      } catch (e) {
        // UMP may still authorize ads using valid consent from a prior launch.
        error = e.toString();
      }
      await _refresh();
    } catch (e) {
      ready = false;
      error = e.toString();
    } finally {
      busy = false;
      _changed();
    }
  }

  Future<void> _refresh() async {
    if (_disposed) return;
    privacyRequired = await gateway.privacyOptionsRequired();
    if (!await gateway.canRequestAds() || _disposed) {
      ready = false;
      return;
    }
    if (!_initialized) {
      await gateway.initialize();
      _initialized = true;
    }
    ready = !_disposed && await gateway.canRequestAds();
  }

  Future<void> openPrivacyOptions() async {
    if (!enabled || busy || !privacyRequired || _disposed) return;
    busy = true;
    ready = false; // Remove/dispose the existing ad before changing consent.
    error = null;
    _changed();
    try {
      await gateway.showPrivacyOptions();
    } catch (e) {
      error = e.toString();
    } finally {
      try {
        await _refresh();
      } catch (e) {
        ready = false;
        error = e.toString();
      }
      busy = false;
      _changed();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// One native small template per content destination, away from quiz controls.
/// The SDK template supplies its own Ad attribution and AdChoices controls.
class NativeAdPanel extends StatefulWidget {
  const NativeAdPanel({
    super.key,
    required this.controller,
    this.active = true,
  });
  final AdsController controller;
  final bool active;
  @override
  State<NativeAdPanel> createState() => _NativeAdPanelState();
}

class _NativeAdPanelState extends State<NativeAdPanel> {
  NativeAd? _ad;
  bool _loaded = false, _attempted = false, _wideEnough = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_statusChanged);
  }

  @override
  void didUpdateWidget(NativeAdPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_statusChanged);
      _clear();
      widget.controller.addListener(_statusChanged);
      _attempted = false;
    }
  }

  void _clear() {
    final old = _ad;
    _ad = null;
    _loaded = false;
    // AdWidget must leave the tree before its native resources are disposed.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      old?.dispose();
    });
  }

  void _statusChanged() {
    if (!mounted) return;
    if (!widget.controller.ready) {
      setState(() {
        _clear();
        _attempted = false;
      });
    } else {
      _load();
    }
  }

  Future<void> _load() async {
    if (!mounted ||
        !widget.active ||
        !_wideEnough ||
        !widget.controller.ready ||
        _attempted) {
      return;
    }
    _attempted = true;
    final ad = NativeAd(
      adUnitId: nativeAdUnit(
        release: kReleaseMode,
        live: const bool.fromEnvironment('ADMOB_LIVE_ADS'),
      ),
      request: const AdRequest(),
      nativeTemplateStyle: NativeTemplateStyle(
        templateType: TemplateType.small,
        mainBackgroundColor: Colors.white,
        cornerRadius: 8,
      ),
      listener: NativeAdListener(
        onAdLoaded: (ad) {
          if (!mounted || _ad != ad || !widget.controller.ready) {
            ad.dispose();
            return;
          }
          setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, failure) {
          if (mounted && _ad == ad) {
            setState(_clear);
          } else {
            ad.dispose();
          }
        },
      ),
    );
    _ad = ad;
    try {
      await ad.load();
    } catch (_) {
      if (mounted && _ad == ad) {
        setState(_clear);
      } else {
        ad.dispose();
      }
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_statusChanged);
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.controller.enabled || !widget.active) {
      return const SizedBox.shrink();
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        _wideEnough = constraints.maxWidth >= 320;
        if (!_wideEnough) return const SizedBox.shrink();
        WidgetsBinding.instance.addPostFrameCallback((_) => _load());
        if (!_loaded || _ad == null || !widget.controller.ready) {
          return const SizedBox.shrink();
        }
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AppText(
                    'Advertisement',
                    style: TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 140,
                    width: double.infinity,
                    child: AdWidget(ad: _ad!),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
