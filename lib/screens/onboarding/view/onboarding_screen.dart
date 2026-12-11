import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../../common/constants/app_ad_ids.dart';
import '../../../common/constants/app_colors.dart';
import '../../../common/widgets/common_interstitial_ad.dart';
import '../../../core/routes/app_routes.dart';
import '../../../data/helpers/firebase_helper.dart';
import '../bloc/onboarding_bloc.dart';
import '../widget/onboarding_content.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  bool _isNavigating = false;

  @override
  Widget build(BuildContext context) {
    final firebaseService = TablaFirebaseScope.of(context);

    return ListenableBuilder(
      listenable: Listenable.merge([
        firebaseService.adEnabledListenable,
        firebaseService.onboardingAdEnabledListenable,
      ]),
      builder: (context, child) {
        final showOnboardingAds =
            firebaseService.isAdEnabled &&
            firebaseService.isOnboardingAdEnabled;
        return CommonInterstitialAd(
          slot: InterstitialAdSlot.onboardingComplete,
          enabled: showOnboardingAds,
          child: BlocListener<OnboardingBloc, OnboardingState>(
            listenWhen: (previous, current) =>
                previous.status != current.status,
            listener: (context, state) {
              if (_isNavigating) return;
              final String? targetRoute;
              if (state.status == OnboardingStatus.completedToLanguage) {
                targetRoute = AppRoutes.language;
              } else if (state.status == OnboardingStatus.completedToHome) {
                targetRoute = AppRoutes.home;
              } else {
                targetRoute = null;
              }
              if (targetRoute == null) return;
              _isNavigating = true;
              if (!firebaseService.isAdEnabled ||
                  !firebaseService.isOnboardingAdEnabled) {
                context.go(targetRoute);
                return;
              }
              unawaited(
                CommonInterstitialAd.showAndProceed(
                  context,
                  slot: InterstitialAdSlot.onboardingComplete,
                  waitTimeout: const Duration(milliseconds: 3000),
                  onProceed: () => context.go(targetRoute!),
                ),
              );
            },
            child: child!,
          ),
        );
      },
      child: const Scaffold(
        backgroundColor: AppColors.primaryBackground,
        body: OnboardingContent(),
      ),
    );
  }
}
