import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../common/constants/app_ad_ids.dart';
import '../../data/helpers/ad_helper.dart';
import '../../data/helpers/firebase_helper.dart';

class CommonRewardedAd extends StatefulWidget {
  const CommonRewardedAd({
    super.key,
    required this.slot,
    required this.child,
    this.enabled = true,
    this.adService,
  });

  final RewardedAdSlot slot;
  final Widget child;
  final bool enabled;
  final TablaAdService? adService;

  static Future<RewardedAdOutcome> showAndProceed(
    BuildContext context, {
    required RewardedAdSlot slot,
    required VoidCallback onRewardOrUnavailable,
    VoidCallback? onDismissedWithoutReward,
    Duration waitTimeout = const Duration(milliseconds: 3500),
    TablaAdService? adService,
  }) async {
    final firebaseService =
        TablaFirebaseScope.maybeOf(context) ?? FirebaseTelemetryService.instance;
    if (!firebaseService.isAdEnabled) {
      if (context.mounted) {
        onRewardOrUnavailable();
      }
      return RewardedAdOutcome.unavailable;
    }

    final service = adService ?? TablaAdScope.of(context);
    final outcome = await service.showRewardedIfReady(
      slot,
      waitTimeout: waitTimeout,
    );
    if (!context.mounted) return outcome;
    if (outcome == RewardedAdOutcome.dismissedWithoutReward) {
      onDismissedWithoutReward?.call();
    } else {
      onRewardOrUnavailable();
    }
    return outcome;
  }

  @override
  State<CommonRewardedAd> createState() => _CommonRewardedAdState();
}

class _CommonRewardedAdState extends State<CommonRewardedAd> {
  TablaAdService? _service;
  TablaFirebaseService? _firebaseService;
  ValueListenable<bool>? _adEnabledListenable;
  RewardedAdSlot? _preloadedSlot;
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
  void didUpdateWidget(covariant CommonRewardedAd oldWidget) {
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
      final current = nextService.watchRewardedSlot(widget.slot).value;
      // Only preload when idle (or stale) so we never generate duplicate or
      // wasteful retry requests when the user opens LessonsScreen.
      if (current.status == RewardedAdLoadStatus.idle ||
          (current.status == RewardedAdLoadStatus.loaded && !current.isFresh)) {
        unawaited(nextService.preloadRewarded(widget.slot));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}
