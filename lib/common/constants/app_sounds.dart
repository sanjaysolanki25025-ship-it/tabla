abstract final class AppSounds {
  static const String _sfxBasePath = 'sfx';

  // Left Tabla (Bayan) 3 layers: Outer Rim, Skin, Inner Syahi
  static const String tablaLeftOuter = '$_sfxBasePath/tablal1.mp3';
  static const String tablaLeftSkin = '$_sfxBasePath/tablal2.mp3';
  static const String tablaLeftCenter = '$_sfxBasePath/tablal3.mp3';

  // Right Tabla (Dayan) 3 layers: Outer Rim, Skin, Inner Syahi
  static const String tablaRightOuter = '$_sfxBasePath/tablar1.mp3';
  static const String tablaRightSkin = '$_sfxBasePath/tablar2.mp3';
  static const String tablaRightCenter = '$_sfxBasePath/tablar3.mp3';

  // Corner & Edge Effect Pads
  static const String gong = '$_sfxBasePath/gong.mp3';
  static const String crash = '$_sfxBasePath/crash.mp3';
  static const String fill = '$_sfxBasePath/fill.mp3';
  static const String chimes = '$_sfxBasePath/chimes.mp3';
  static const String bell = '$_sfxBasePath/bell.mp3';
  static const String gungru = '$_sfxBasePath/gungru.mp3';

  // Background Ambient & Drone Sounds
  static const String tanpura = '$_sfxBasePath/tanpura.mp3';
  static const String waves = '$_sfxBasePath/waves.mp3';
  static const String wind = '$_sfxBasePath/wind.mp3';
  static const String river = '$_sfxBasePath/river.mp3';
  static const String fire = '$_sfxBasePath/fire.mp3';
  static const String forest = '$_sfxBasePath/forest.mp3';
  static const String night = '$_sfxBasePath/night.mp3';
  static const String space = '$_sfxBasePath/space.mp3';
  static const String rain = '$_sfxBasePath/rain.mp3';

  static const List<String> homeAll = [
    tablaLeftOuter,
    tablaLeftSkin,
    tablaLeftCenter,
    tablaRightOuter,
    tablaRightSkin,
    tablaRightCenter,
    gong,
    crash,
    fill,
    chimes,
    bell,
    gungru,
  ];

  static const List<String> backgroundAll = [
    tanpura,
    waves,
    wind,
    river,
    fire,
    forest,
    night,
    space,
    rain,
  ];
}
