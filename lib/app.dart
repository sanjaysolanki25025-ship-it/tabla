import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'common/constants/app_colors.dart';
import 'common/constants/app_strings.dart';
import 'common/localization/app_language.dart';
import 'common/localization/app_localization.dart';
import 'core/routes/app_router.dart';
import 'data/helpers/ad_helper.dart';
import 'data/helpers/firebase_helper.dart';

class TablaApp extends StatelessWidget {
  TablaApp({
    super.key,
    GoRouter? router,
    TablaAdService? adService,
    TablaFirebaseService? firebaseService,
  }) : _router = router ?? AppRouter.router,
       _adService = adService ?? GoogleMobileAdsService.instance,
       _firebaseService = firebaseService ?? FirebaseTelemetryService.instance;

  final GoRouter _router;
  final TablaAdService _adService;
  final TablaFirebaseService _firebaseService;

  @override
  Widget build(BuildContext context) {
    final localization = AppLocalization.instance;

    return TablaFirebaseScope(
      firebaseService: _firebaseService,
      child: TablaAdScope(
        adService: _adService,
        child: AppLocalizationProvider(
          localization: localization,
          child: ListenableBuilder(
            listenable: localization,
            builder: (context, _) {
              return ScreenUtilInit(
                designSize: const Size(812, 375),
                minTextAdapt: true,
                splitScreenMode: true,
                builder: (context, child) {
                  return MaterialApp.router(
                    title: AppStrings.appName,
                    debugShowCheckedModeBanner: false,
                    locale: localization.locale,
                    supportedLocales: AppLanguage.supportedLocales,
                    localizationsDelegates:
                        GlobalMaterialLocalizations.delegates,
                    theme: ThemeData(
                      useMaterial3: true,
                      brightness: Brightness.dark,
                      scaffoldBackgroundColor: AppColors.primaryBackground,
                      colorScheme: ColorScheme.fromSeed(
                        seedColor: AppColors.accentGold,
                        brightness: Brightness.dark,
                        surface: AppColors.primaryBackground,
                      ),
                    ),
                    routerConfig: _router,
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}
