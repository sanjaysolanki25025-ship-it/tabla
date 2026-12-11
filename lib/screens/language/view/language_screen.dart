import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../../common/constants/app_ad_ids.dart';
import '../../../common/constants/app_colors.dart';
import '../../../common/widgets/common_interstitial_ad.dart';
import '../../../core/routes/app_routes.dart';
import '../../../data/helpers/firebase_helper.dart';
import '../bloc/language_bloc.dart';
import '../widget/language_content.dart';

class LanguageScreen extends StatefulWidget {
  const LanguageScreen({super.key});

  static Future<bool?> open(
    BuildContext context, {
    bool isFromSettings = false,
  }) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      return router.pushNamed<bool>(
        AppRoutes.languageName,
        extra: isFromSettings,
      );
    }
    return Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => BlocProvider<LanguageBloc>(
          create: (_) =>
              LanguageBloc(isFromSettings: isFromSettings)
                ..add(LoadLanguageEvent()),
          child: const LanguageScreen(),
        ),
      ),
    );
  }

  @override
  State<LanguageScreen> createState() => _LanguageScreenState();
}

class _LanguageScreenState extends State<LanguageScreen> {
  bool _isNavigating = false;

  @override
  Widget build(BuildContext context) {
    final isFromSettings = context.select(
      (LanguageBloc bloc) => bloc.state.isFromSettings,
    );
    final firebaseService = TablaFirebaseScope.of(context);

    return ListenableBuilder(
      listenable: Listenable.merge([
        firebaseService.adEnabledListenable,
        firebaseService.onboardingAdEnabledListenable,
      ]),
      builder: (context, child) {
        final showOnboardingInterstitial =
            !isFromSettings &&
            firebaseService.isAdEnabled &&
            firebaseService.isOnboardingAdEnabled;
        return CommonInterstitialAd(
          slot: InterstitialAdSlot.languageComplete,
          enabled: showOnboardingInterstitial,
          child: BlocListener<LanguageBloc, LanguageState>(
            listenWhen: (previous, current) =>
                previous.status != current.status,
            listener: (context, state) {
              if (_isNavigating || state.status != LanguageStatus.saved) return;
              _isNavigating = true;
              if (state.isFromSettings) {
                Navigator.of(context).pop(true);
              } else if (!firebaseService.isAdEnabled ||
                  !firebaseService.isOnboardingAdEnabled) {
                context.go(AppRoutes.home);
              } else {
                unawaited(
                  CommonInterstitialAd.showAndProceed(
                    context,
                    slot: InterstitialAdSlot.languageComplete,
                    waitTimeout: const Duration(milliseconds: 3000),
                    onProceed: () => context.go(AppRoutes.home),
                  ),
                );
              }
            },
            child: child!,
          ),
        );
      },
      child: CommonBackPressInterstitial(
        enabled: isFromSettings,
        popResult: false,
        onBeforePop: () {
          context.read<LanguageBloc>().add(CancelLanguageSelectionEvent());
        },
        onDidPop: (_) {
          context.read<LanguageBloc>().add(CancelLanguageSelectionEvent());
        },
        child: const Scaffold(
          backgroundColor: AppColors.primaryBackground,
          body: LanguageContent(),
        ),
      ),
    );
  }
}
