import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../common/constants/app_ad_ids.dart';
import '../../data/helpers/ad_helper.dart';
import '../../data/helpers/firebase_helper.dart';

class CommonInterstitialAd extends StatefulWidget {
  const CommonInterstitialAd({
    super.key,
    required this.slot,
    required this.child,
    this.enabled = true,
    this.adService,
  });

  final InterstitialAdSlot slot;
  final Widget child;
  final bool enabled;
  final TablaAdService? adService;

  static Future<bool> showAndProceed(
    BuildContext context, {
    required InterstitialAdSlot slot,
    required VoidCallback onProceed,
    Duration waitTimeout = const Duration(milliseconds: 1500),
    TablaAdService? adService,
  }) async {
    final firebaseService =
        TablaFirebaseScope.maybeOf(context) ?? FirebaseTelemetryService.instance;
    if (!firebaseService.isAdEnabled) {
      if (context.mounted) {
        onProceed();
      }
      return false;
    }

    final service = adService ?? TablaAdScope.of(context);
    final showed = await service.showInterstitialIfReady(
      slot,
      waitTimeout: waitTimeout,
    );
    if (context.mounted) {
      onProceed();
    }
    return showed;
  }

  @override
  State<CommonInterstitialAd> createState() => _CommonInterstitialAdState();
}

class _CommonInterstitialAdState extends State<CommonInterstitialAd> {
  TablaAdService? _service;
  TablaFirebaseService? _firebaseService;
  ValueListenable<bool>? _adEnabledListenable;
  InterstitialAdSlot? _preloadedSlot;
  bool _wasEnabled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextFirebase =
        TablaFirebaseScope.maybeOf(context) ?? FirebaseTelemetryService.instance;
    if (!identical(nextFirebase, _firebaseService)) {
      _adEnabledListenable?.removeListener(_syncPreload);
      _firebaseService = nextFirebase;
      _adEnabledListenable = nextFirebase.adEnabledListenable;
      _adEnabledListenable?.addListener(_syncPreload);
    }
    _syncPreload();
  }

  @override
  void didUpdateWidget(covariant CommonInterstitialAd oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.slot != widget.slot ||
        oldWidget.enabled != widget.enabled ||
        !identical(oldWidget.adService, widget.adService)) {
      _syncPreload();
    }
  }

  @override
  void dispose() {
    _adEnabledListenable?.removeListener(_syncPreload);
    _adEnabledListenable = null;
    super.dispose();
  }

  void _syncPreload() {
    if (!mounted) return;
    final nextService = widget.adService ?? TablaAdScope.of(context);
    final effectiveEnabled =
        widget.enabled && (_firebaseService?.isAdEnabled ?? true);
    final serviceChanged = !identical(nextService, _service);
    final slotChanged = _preloadedSlot != widget.slot;
    final enabledNow =
        effectiveEnabled && (!_wasEnabled || serviceChanged || slotChanged);

    _service = nextService;
    _wasEnabled = effectiveEnabled;

    if (!effectiveEnabled) {
      return;
    }

    if (enabledNow) {
      _preloadedSlot = widget.slot;
      final current = nextService.watchInterstitialSlot(widget.slot).value;
      if (current.status == InterstitialAdLoadStatus.idle ||
          current.status == InterstitialAdLoadStatus.failed ||
          (current.status == InterstitialAdLoadStatus.loaded &&
              !current.isFresh)) {
        unawaited(nextService.preloadInterstitial(widget.slot));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}

class CommonBackPressInterstitial extends StatefulWidget {
  const CommonBackPressInterstitial({
    super.key,
    required this.child,
    this.slot = InterstitialAdSlot.backPress,
    this.enabled = true,
    this.waitTimeout = const Duration(milliseconds: 3000),
    this.onBeforePop,
    this.onDidPop,
    this.popResult,
    this.adService,
  });

  final Widget child;
  final InterstitialAdSlot slot;
  final bool enabled;
  final Duration waitTimeout;
  final VoidCallback? onBeforePop;
  final ValueChanged<Object?>? onDidPop;
  final Object? popResult;
  final TablaAdService? adService;

  @override
  State<CommonBackPressInterstitial> createState() =>
      _CommonBackPressInterstitialState();
}

class _CommonBackPressInterstitialState
    extends State<CommonBackPressInterstitial> {
  bool _isHandlingBack = false;

  void _handlePopInvoked(bool didPop, Object? result) {
    if (didPop) {
      widget.onDidPop?.call(result);
      return;
    }
    final firebaseService =
        TablaFirebaseScope.maybeOf(context) ?? FirebaseTelemetryService.instance;
    if (_isHandlingBack || !widget.enabled || !firebaseService.isAdEnabled) {
      return;
    }
    _isHandlingBack = true;
    widget.onBeforePop?.call();

    unawaited(
      CommonInterstitialAd.showAndProceed(
        context,
        slot: widget.slot,
        waitTimeout: widget.waitTimeout,
        adService: widget.adService,
        onProceed: () {
          _isHandlingBack = false;
          final navigator = Navigator.of(context);
          if (navigator.canPop()) {
            navigator.pop(result ?? widget.popResult);
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final firebaseService =
        TablaFirebaseScope.maybeOf(context) ?? FirebaseTelemetryService.instance;

    return ValueListenableBuilder<bool>(
      valueListenable: firebaseService.adEnabledListenable,
      builder: (context, adEnabled, child) {
        final effectiveEnabled = widget.enabled && adEnabled;
        return CommonInterstitialAd(
          slot: widget.slot,
          enabled: effectiveEnabled,
          adService: widget.adService,
          child: PopScope<Object?>(
            canPop: !effectiveEnabled,
            onPopInvokedWithResult: _handlePopInvoked,
            child: child!,
          ),
        );
      },
      child: widget.child,
    );
  }
}
