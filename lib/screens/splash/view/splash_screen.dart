import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../../common/constants/app_ad_ids.dart';
import '../../../common/constants/app_colors.dart';
import '../../../common/widgets/common_interstitial_ad.dart';
import '../../../core/routes/app_routes.dart';
import '../bloc/splash_bloc.dart';
import '../widget/splash_content.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _isNavigating = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      FlutterNativeSplash.remove();
    });
  }

  @override
  Widget build(BuildContext context) {
    final onboardingAdEnabled = context.select(
      (SplashBloc bloc) => bloc.state.onboardingAdEnabled,
    );

    return CommonInterstitialAd(
      slot: InterstitialAdSlot.splash,
      enabled: onboardingAdEnabled,
      child: BlocListener<SplashBloc, SplashState>(
        listenWhen: (previous, current) => previous.status != current.status,
        listener: (context, state) {
          if (_isNavigating) return;
          final String? targetRoute;
          if (state.status == SplashStatus.navigateToOnboarding) {
            targetRoute = AppRoutes.onboarding;
          } else if (state.status == SplashStatus.navigateToLanguage) {
            targetRoute = AppRoutes.language;
          } else if (state.status == SplashStatus.navigateToHome) {
            targetRoute = AppRoutes.home;
          } else {
            targetRoute = null;
          }
          if (targetRoute == null) return;
          _isNavigating = true;
          if (!state.onboardingAdEnabled) {
            context.go(targetRoute);
            return;
          }
          unawaited(
            CommonInterstitialAd.showAndProceed(
              context,
              slot: InterstitialAdSlot.splash,
              waitTimeout: const Duration(milliseconds: 3500),
              onProceed: () => context.go(targetRoute!),
            ),
          );
        },
        child: const Scaffold(
          backgroundColor: AppColors.primaryBackground,
          body: SplashContent(),
        ),
      ),
    );
  }
}
