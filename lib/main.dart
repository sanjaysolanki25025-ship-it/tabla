import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'common/localization/app_localization.dart';
import 'data/helpers/ad_helper.dart';
import 'data/helpers/firebase_helper.dart';
import 'data/helpers/preferences_helper.dart';

import 'package:gma_mediation_ironsource/gma_mediation_ironsource.dart';

Future<void> main() async {
  final WidgetsBinding widgetsBinding =
      WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);

  await FirebaseTelemetryService.instance.initialize();
  FirebaseTelemetryService.instance.installGlobalErrorHandlers();

  if (FirebaseTelemetryService.instance.isAdEnabled) {
    unawaited(GoogleMobileAdsService.instance.initialize());
  }

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  await AppPreferences().init();
  await AppLocalization.instance.init();

  // 2. Set IronSource CCPA
  GmaMediationIronsource().setDoNotSell(true);

  runApp(TablaApp());
}
