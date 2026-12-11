import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import '../../../common/constants/app_colors.dart';
import '../../../common/constants/app_strings.dart';
import '../../../common/widgets/common_snackbar.dart';
import '../../recording/view/recording_screen.dart';
import '../bloc/home_bloc.dart';
import '../widget/home_content.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocListener<HomeBloc, HomeState>(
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
          actionLabel: state.feedbackShowRecordingsAction
              ? AppStrings.viewLabel
              : null,
          onAction: state.feedbackShowRecordingsAction
              ? () async {
                  final homeBloc = context.read<HomeBloc>();
                  await RecordingScreen.open(context);
                  if (!homeBloc.isClosed) {
                    homeBloc.add(RefreshRecordingsIndicatorEvent());
                  }
                }
              : null,
        );
      },
      child: const Scaffold(
        backgroundColor: AppColors.primaryBackground,
        body: HomeContent(),
      ),
    );
  }
}
