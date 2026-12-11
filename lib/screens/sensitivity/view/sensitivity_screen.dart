import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../../common/constants/app_colors.dart';
import '../../../common/widgets/common_interstitial_ad.dart';
import '../../../core/routes/app_routes.dart';
import '../bloc/sensitivity_bloc.dart';
import '../widget/sensitivity_content.dart';

class SensitivityScreen extends StatelessWidget {
  const SensitivityScreen({super.key});

  static Future<void> open(BuildContext context) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      return router.pushNamed(AppRoutes.sensitivityName);
    }
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider<SensitivityBloc>(
          create: (_) => SensitivityBloc()..add(LoadSensitivityEvent()),
          child: const SensitivityScreen(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return const CommonBackPressInterstitial(
      child: Scaffold(
        backgroundColor: AppColors.primaryBackground,
        body: SensitivityContent(),
      ),
    );
  }
}
