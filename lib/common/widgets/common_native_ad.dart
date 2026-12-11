import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';

import '../../common/constants/app_ad_ids.dart';
import '../../data/helpers/ad_helper.dart';
import '../../data/helpers/firebase_helper.dart';
import 'common_sized_box.dart';

typedef NativeAdWidgetBuilder = Widget Function(BuildContext context, NativeAd ad);

class CommonNativeAd extends StatefulWidget {
  const CommonNativeAd({
    super.key,
    required this.slot,
    this.height,
    this.reloadOnDispose = false,
    this.adService,
    this.adWidgetBuilder,
  });

  final NativeAdSlot slot;
  final double? height;
  final bool reloadOnDispose;
  final TablaAdService? adService;
  final NativeAdWidgetBuilder? adWidgetBuilder;

  @override
  State<CommonNativeAd> createState() => _CommonNativeAdState();
}

class _CommonNativeAdState extends State<CommonNativeAd> {
  TablaAdService? _service;
  TablaFirebaseService? _firebaseService;
  ValueListenable<bool>? _adEnabledListenable;
  ValueListenable<NativeAdSlotState>? _slotListenable;
  NativeAd? _mountedAd;
  NativeAdSlot? _mountedSlot;

  bool get _isAdEnabled => _adEnabledListenable?.value ?? true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextService = widget.adService ?? TablaAdScope.of(context);
    final nextFirebase =
        TablaFirebaseScope.maybeOf(context) ?? FirebaseTelemetryService.instance;
    final serviceChanged = !identical(nextService, _service);
    final firebaseChanged = !identical(nextFirebase, _firebaseService);

    if (serviceChanged || firebaseChanged) {
      _detachListener();
      _detachFirebaseListener();
      _releaseMountedAd(reload: widget.reloadOnDispose && nextFirebase.isAdEnabled);
      _service = nextService;
      _firebaseService = nextFirebase;
      _attachFirebaseListener();
      _attachAndSync();
    }
  }

  @override
  void didUpdateWidget(covariant CommonNativeAd oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextService = widget.adService ?? TablaAdScope.of(context);
    if (oldWidget.slot != widget.slot || !identical(nextService, _service)) {
      _detachListener();
      _releaseMountedAd(reload: widget.reloadOnDispose && _isAdEnabled);
      _service = nextService;
      _attachAndSync();
    }
  }

  void _attachFirebaseListener() {
    final listenable = _firebaseService?.adEnabledListenable;
    _adEnabledListenable = listenable;
    listenable?.addListener(_onAdEnabledChanged);
  }

  void _detachFirebaseListener() {
    _adEnabledListenable?.removeListener(_onAdEnabledChanged);
    _adEnabledListenable = null;
  }

  void _onAdEnabledChanged() {
    if (!mounted) return;
    if (!_isAdEnabled) {
      _detachListener();
      _releaseMountedAd(reload: false);
    } else {
      _detachListener();
      _attachAndSync();
    }
    setState(() {});
  }

  void _attachAndSync() {
    if (!_isAdEnabled) return;
    final service = _service;
    if (service == null) return;
    final listenable = service.watchSlot(widget.slot);
    _slotListenable = listenable;
    listenable.addListener(_onSlotChanged);
    _syncAdMount();
    if (listenable.value.status == NativeAdLoadStatus.idle) {
      unawaited(service.preloadSlot(widget.slot));
    }
  }

  void _detachListener() {
    _slotListenable?.removeListener(_onSlotChanged);
    _slotListenable = null;
  }

  void _onSlotChanged() {
    if (!mounted) return;
    _syncAdMount();
    setState(() {});
  }

  void _syncAdMount() {
    if (!_isAdEnabled) return;
    final service = _service;
    if (service == null) return;
    final state = _slotListenable?.value;
    if (state == null) return;

    if (state.status == NativeAdLoadStatus.loaded && _mountedAd == null) {
      final ad = service.acquireAdForMount(widget.slot);
      if (ad != null) {
        _mountedAd = ad;
        _mountedSlot = widget.slot;
      }
    }
  }

  void _releaseMountedAd({required bool reload}) {
    final mountedSlot = _mountedSlot;
    if (_mountedAd != null && mountedSlot != null) {
      _service?.releaseMountedAd(
        mountedSlot,
        reload: reload && _isAdEnabled,
      );
    }
    _mountedAd = null;
    _mountedSlot = null;
  }

  @override
  void dispose() {
    _detachListener();
    _detachFirebaseListener();
    _releaseMountedAd(reload: widget.reloadOnDispose && _isAdEnabled);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isAdEnabled) {
      return const SBShrink();
    }

    final state = _slotListenable?.value ?? const NativeAdSlotState.idle();
    final ad = _mountedAd;

    if (state.status != NativeAdLoadStatus.loaded || ad == null) {
      // Leave pure empty space (no placeholder container box) when ad is not ready.
      return const SBShrink();
    }

    final adHeight = widget.height ?? 64.h;

    return SBBox(
      key: Key('native_ad_container_${widget.slot.name}'),
      width: double.infinity,
      height: adHeight,
      child: widget.adWidgetBuilder?.call(context, ad) ?? AdWidget(ad: ad),
    );
  }
}
