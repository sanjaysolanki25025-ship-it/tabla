import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import '../model/tabla_instrument.dart';

class TablaPlayfieldLayout {
  TablaPlayfieldLayout(Size size)
    : size = size,
      padCornerSize = size.width * 0.12,
      centerPadWidth = (size.width * 0.12) * 2.0,
      centerPadHeight = (size.width * 0.12) * 0.625,
      drumSize = math.min(size.width / 2.0, size.height) {
    final drumTop = (size.height - drumSize) / 2.0;
    leftDrumRect = Rect.fromLTWH(
      (size.width / 2.0) - drumSize,
      drumTop,
      drumSize,
      drumSize,
    );
    rightDrumRect = Rect.fromLTWH(
      size.width / 2.0,
      drumTop,
      drumSize,
      drumSize,
    );

    padRects = {
      TablaPadSlot.topLeft: Rect.fromLTWH(0, 0, padCornerSize, padCornerSize),
      TablaPadSlot.topCenter: Rect.fromLTWH(
        (size.width / 2.0) - padCornerSize,
        0,
        centerPadWidth,
        centerPadHeight,
      ),
      TablaPadSlot.topRight: Rect.fromLTWH(
        size.width - padCornerSize,
        0,
        padCornerSize,
        padCornerSize,
      ),
      TablaPadSlot.bottomLeft: Rect.fromLTWH(
        0,
        size.height - padCornerSize,
        padCornerSize,
        padCornerSize,
      ),
      TablaPadSlot.bottomCenter: Rect.fromLTWH(
        (size.width / 2.0) - padCornerSize,
        size.height - centerPadHeight,
        centerPadWidth,
        centerPadHeight,
      ),
      TablaPadSlot.bottomRight: Rect.fromLTWH(
        size.width - padCornerSize,
        size.height - padCornerSize,
        padCornerSize,
        padCornerSize,
      ),
    };
  }

  final Size size;
  final double padCornerSize;
  final double centerPadWidth;
  final double centerPadHeight;
  final double drumSize;

  late final Rect leftDrumRect;
  late final Rect rightDrumRect;
  late final Map<TablaPadSlot, Rect> padRects;

  Rect rectForZone(TablaSoundZone zone) {
    if (zone.drumSide == TablaDrumSide.left) return leftDrumRect;
    if (zone.drumSide == TablaDrumSide.right) return rightDrumRect;
    return padRects[zone.padSlot] ?? Rect.zero;
  }
}

class _AlphaMask {
  const _AlphaMask({
    required this.width,
    required this.height,
    required this.alphaBytes,
  });

  final int width;
  final int height;
  final Uint8List alphaBytes;

  bool isOpaqueAtNormalized(double u, double v, {int threshold = 16}) {
    if (u < 0 || u >= 1 || v < 0 || v >= 1) return false;
    final x = (u * width).floor().clamp(0, width - 1);
    final y = (v * height).floor().clamp(0, height - 1);
    return alphaBytes[y * width + x] > threshold;
  }
}

class AssetAlphaHitTester {
  final Map<String, _AlphaMask> _masks = {};
  Future<void>? _loadFuture;
  bool _disposed = false;

  Future<void> preload() {
    return _loadFuture ??= _preloadInternal();
  }

  Future<void> _preloadInternal() async {
    await Future.wait(
      TablaSoundZone.values.map((zone) => _loadMask(zone.imageAsset)),
    );
  }

  Future<void> _loadMask(String assetPath) async {
    if (_disposed || _masks.containsKey(assetPath)) return;
    try {
      final data = await rootBundle.load(assetPath);
      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      final frame = await codec.getNextFrame();
      final image = frame.image;
      final byteData = await image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      );
      final width = image.width;
      final height = image.height;
      image.dispose();
      codec.dispose();

      if (_disposed || byteData == null) return;

      final rgba = byteData.buffer.asUint8List();
      final pixelCount = width * height;
      final alphaBytes = Uint8List(pixelCount);
      for (int i = 0; i < pixelCount; i++) {
        alphaBytes[i] = rgba[i * 4 + 3];
      }

      _masks[assetPath] = _AlphaMask(
        width: width,
        height: height,
        alphaBytes: alphaBytes,
      );
    } catch (_) {
      // Fall back to geometric bounds if decoding fails (e.g. headless test env).
    }
  }

  TablaSoundZone? hitTest(Offset position, TablaPlayfieldLayout layout) {
    final leftHit = hitTestDrum(
      position,
      layout.leftDrumRect,
      TablaDrumSide.left,
    );
    if (leftHit != null) return leftHit;

    final rightHit = hitTestDrum(
      position,
      layout.rightDrumRect,
      TablaDrumSide.right,
    );
    if (rightHit != null) return rightHit;

    for (final zone in TablaSoundZone.pads) {
      final rect = layout.padRects[zone.padSlot];
      if (rect != null && _hitsZone(zone, position, rect)) {
        return zone;
      }
    }

    return null;
  }

  TablaSoundZone? hitTestDrum(
    Offset position,
    Rect drumRect,
    TablaDrumSide side,
  ) {
    final layers = side == TablaDrumSide.left
        ? TablaSoundZone.leftDrumLayersTopToBottom
        : TablaSoundZone.rightDrumLayersTopToBottom;
    for (final zone in layers) {
      if (_hitsZone(zone, position, drumRect)) {
        return zone;
      }
    }
    return null;
  }

  bool _hitsZone(TablaSoundZone zone, Offset position, Rect rect) {
    if (!rect.contains(position) || rect.width <= 0 || rect.height <= 0) {
      return false;
    }

    final u = (position.dx - rect.left) / rect.width;
    final v = (position.dy - rect.top) / rect.height;

    final mask = _masks[zone.imageAsset];
    if (mask != null) {
      return mask.isOpaqueAtNormalized(u, v);
    }

    return _geometricFallback(zone, u, v);
  }

  bool _geometricFallback(TablaSoundZone zone, double u, double v) {
    switch (zone) {
      case TablaSoundZone.leftCenter:
        return _inEllipse(u, v, cx: 0.539, cy: 0.457, rx: 0.129, ry: 0.129);
      case TablaSoundZone.leftSkin:
        return _inEllipse(u, v, cx: 0.510, cy: 0.494, rx: 0.287, ry: 0.287);
      case TablaSoundZone.leftOuter:
        return _inEllipse(u, v, cx: 0.499, cy: 0.502, rx: 0.495, ry: 0.496);
      case TablaSoundZone.rightCenter:
        return _inEllipse(u, v, cx: 0.495, cy: 0.492, rx: 0.171, ry: 0.170);
      case TablaSoundZone.rightSkin:
        return _inEllipse(u, v, cx: 0.491, cy: 0.497, rx: 0.308, ry: 0.308);
      case TablaSoundZone.rightOuter:
        return _inEllipse(u, v, cx: 0.491, cy: 0.500, rx: 0.474, ry: 0.498);
      case TablaSoundZone.gong:
        return _inEllipse(u, v, cx: 0.0, cy: 0.0, rx: 0.98, ry: 0.98);
      case TablaSoundZone.fill:
        return _inEllipse(u, v, cx: 1.0, cy: 0.0, rx: 0.98, ry: 0.98);
      case TablaSoundZone.chimes:
        return _inEllipse(u, v, cx: 0.0, cy: 1.0, rx: 0.98, ry: 0.98);
      case TablaSoundZone.gungru:
        return _inEllipse(u, v, cx: 1.0, cy: 1.0, rx: 0.98, ry: 0.98);
      case TablaSoundZone.crash:
        return _inEllipse(u, v, cx: 0.5, cy: 0.0, rx: 0.48, ry: 0.98);
      case TablaSoundZone.bell:
        return _inEllipse(u, v, cx: 0.5, cy: 1.0, rx: 0.48, ry: 0.98);
    }
  }

  bool _inEllipse(
    double u,
    double v, {
    required double cx,
    required double cy,
    required double rx,
    required double ry,
  }) {
    final dx = (u - cx) / rx;
    final dy = (v - cy) / ry;
    return (dx * dx) + (dy * dy) <= 1.0;
  }

  void dispose() {
    _disposed = true;
    _masks.clear();
  }
}
