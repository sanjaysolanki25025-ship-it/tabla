import 'package:material_ui/material_ui.dart';
import '../../../common/constants/app_strings.dart';

enum TablaDrumSide {
  left,
  right,
}

enum TablaPadSlot {
  topLeft,
  topCenter,
  topRight,
  bottomLeft,
  bottomCenter,
  bottomRight,
}

enum BackgroundSoundTrack {
  tanpura(
    soundAsset: AppStrings.tanpuraSoundAsset,
    icon: Icons.spa_rounded,
  ),
  waves(
    soundAsset: AppStrings.wavesSoundAsset,
    icon: Icons.waves_rounded,
  ),
  wind(
    soundAsset: AppStrings.windSoundAsset,
    icon: Icons.air_rounded,
  ),
  river(
    soundAsset: AppStrings.riverSoundAsset,
    icon: Icons.water_rounded,
  ),
  fire(
    soundAsset: AppStrings.fireSoundAsset,
    icon: Icons.local_fire_department_rounded,
  ),
  forest(
    soundAsset: AppStrings.forestSoundAsset,
    icon: Icons.forest_rounded,
  ),
  night(
    soundAsset: AppStrings.nightSoundAsset,
    icon: Icons.nightlight_round,
  ),
  space(
    soundAsset: AppStrings.spaceSoundAsset,
    icon: Icons.auto_awesome_rounded,
  ),
  rain(
    soundAsset: AppStrings.rainSoundAsset,
    icon: Icons.grain_rounded,
  );

  const BackgroundSoundTrack({
    required this.soundAsset,
    required this.icon,
  });

  final String soundAsset;
  final IconData icon;

  String get label => switch (this) {
    tanpura => AppStrings.bgTanpura,
    waves => AppStrings.bgWaves,
    wind => AppStrings.bgWind,
    river => AppStrings.bgRiver,
    fire => AppStrings.bgFire,
    forest => AppStrings.bgForest,
    night => AppStrings.bgNight,
    space => AppStrings.bgSpace,
    rain => AppStrings.bgRain,
  };
}

enum TablaSoundZone {
  leftOuter(
    soundAsset: AppStrings.tablaLeftOuterSoundAsset,
    imageAsset: AppStrings.tablaLeftOuterImageAsset,
    drumSide: TablaDrumSide.left,
  ),
  leftSkin(
    soundAsset: AppStrings.tablaLeftSkinSoundAsset,
    imageAsset: AppStrings.tablaLeftSkinImageAsset,
    drumSide: TablaDrumSide.left,
  ),
  leftCenter(
    soundAsset: AppStrings.tablaLeftCenterSoundAsset,
    imageAsset: AppStrings.tablaLeftCenterImageAsset,
    drumSide: TablaDrumSide.left,
  ),
  rightOuter(
    soundAsset: AppStrings.tablaRightOuterSoundAsset,
    imageAsset: AppStrings.tablaRightOuterImageAsset,
    drumSide: TablaDrumSide.right,
  ),
  rightSkin(
    soundAsset: AppStrings.tablaRightSkinSoundAsset,
    imageAsset: AppStrings.tablaRightSkinImageAsset,
    drumSide: TablaDrumSide.right,
  ),
  rightCenter(
    soundAsset: AppStrings.tablaRightCenterSoundAsset,
    imageAsset: AppStrings.tablaRightCenterImageAsset,
    drumSide: TablaDrumSide.right,
  ),
  gong(
    soundAsset: AppStrings.gongSoundAsset,
    imageAsset: AppStrings.padTopLeftImageAsset,
    brightImageAsset: AppStrings.padTopLeftBrightImageAsset,
    padSlot: TablaPadSlot.topLeft,
  ),
  crash(
    soundAsset: AppStrings.crashSoundAsset,
    imageAsset: AppStrings.padTopCenterImageAsset,
    brightImageAsset: AppStrings.padTopCenterBrightImageAsset,
    padSlot: TablaPadSlot.topCenter,
  ),
  fill(
    soundAsset: AppStrings.fillSoundAsset,
    imageAsset: AppStrings.padTopRightImageAsset,
    brightImageAsset: AppStrings.padTopRightBrightImageAsset,
    padSlot: TablaPadSlot.topRight,
  ),
  chimes(
    soundAsset: AppStrings.chimesSoundAsset,
    imageAsset: AppStrings.padBottomLeftImageAsset,
    brightImageAsset: AppStrings.padBottomLeftBrightImageAsset,
    padSlot: TablaPadSlot.bottomLeft,
  ),
  bell(
    soundAsset: AppStrings.bellSoundAsset,
    imageAsset: AppStrings.padBottomCenterImageAsset,
    brightImageAsset: AppStrings.padBottomCenterBrightImageAsset,
    padSlot: TablaPadSlot.bottomCenter,
  ),
  gungru(
    soundAsset: AppStrings.gungruSoundAsset,
    imageAsset: AppStrings.padBottomRightImageAsset,
    brightImageAsset: AppStrings.padBottomRightBrightImageAsset,
    padSlot: TablaPadSlot.bottomRight,
  );

  const TablaSoundZone({
    required this.soundAsset,
    required this.imageAsset,
    this.brightImageAsset,
    this.drumSide,
    this.padSlot,
  });

  final String soundAsset;
  final String imageAsset;
  final String? brightImageAsset;
  final TablaDrumSide? drumSide;
  final TablaPadSlot? padSlot;

  String get semanticLabel => switch (this) {
    leftOuter => AppStrings.leftDrumOuterLabel,
    leftSkin => AppStrings.leftDrumSkinLabel,
    leftCenter => AppStrings.leftDrumCenterLabel,
    rightOuter => AppStrings.rightDrumOuterLabel,
    rightSkin => AppStrings.rightDrumSkinLabel,
    rightCenter => AppStrings.rightDrumCenterLabel,
    gong => AppStrings.gongPadLabel,
    crash => AppStrings.crashPadLabel,
    fill => AppStrings.fillPadLabel,
    chimes => AppStrings.chimesPadLabel,
    bell => AppStrings.bellPadLabel,
    gungru => AppStrings.gungruPadLabel,
  };

  bool get isPad => padSlot != null;
  bool get isDrum => drumSide != null;

  static const List<TablaSoundZone> leftDrumLayersTopToBottom = [
    leftCenter,
    leftSkin,
    leftOuter,
  ];

  static const List<TablaSoundZone> rightDrumLayersTopToBottom = [
    rightCenter,
    rightSkin,
    rightOuter,
  ];

  static const List<TablaSoundZone> pads = [
    gong,
    crash,
    fill,
    chimes,
    bell,
    gungru,
  ];

  static TablaSoundZone? fromLessonNote(int noteId) {
    switch (noteId) {
      case 1:
        return leftOuter;
      case 2:
        return leftSkin;
      case 3:
        return leftCenter;
      case 4:
        return rightOuter;
      case 5:
        return rightSkin;
      case 6:
        return rightCenter;
      case 7:
        return fill;
      case 8:
        return chimes;
      case 9:
        return gong;
      case 10:
        return gungru;
      case 11:
        return crash;
      case 12:
        return bell;
      default:
        return null;
    }
  }
}
