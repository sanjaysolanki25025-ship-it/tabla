import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../../common/constants/app_colors.dart';
import '../../../common/widgets/common_interstitial_ad.dart';
import '../../../common/widgets/common_snackbar.dart';
import '../../../core/routes/app_routes.dart';
import '../bloc/recording_bloc.dart';
import '../widgets/recording_content.dart';

class RecordingScreen extends StatelessWidget {
  const RecordingScreen({super.key});

  static Future<void> open(BuildContext context) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      return router.pushNamed(AppRoutes.recordingName);
    }
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider<RecordingBloc>(
          create: (_) => RecordingBloc()..add(LoadRecordingsEvent()),
          child: const RecordingScreen(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CommonBackPressInterstitial(
      child: BlocListener<RecordingBloc, RecordingState>(
        listenWhen: (previous, current) =>
            previous.feedbackSequence != current.feedbackSequence &&
            current.feedbackMessage != null,
        listener: (context, state) {
          final message = state.feedbackMessage;
          if (message == null) return;
          CommonSnackBar.show(
            context,
            message: message,
            type: state.feedbackType,
          );
        },
        child: const Scaffold(
          backgroundColor: AppColors.primaryBackground,
          body: RecordingContent(),
        ),
      ),
    );
  }
}
