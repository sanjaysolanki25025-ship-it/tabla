import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../../common/constants/app_colors.dart';
import '../../../common/widgets/common_interstitial_ad.dart';
import '../../../core/routes/app_routes.dart';
import '../../lessons/model/lesson_model.dart';
import '../widget/practice_content.dart';

class LessonPracticeScreen extends StatelessWidget {
  const LessonPracticeScreen({super.key});

  static Future<T?> open<T>(BuildContext context, LessonItem lesson) {
    return context.push<T>(AppRoutes.lessonPractice, extra: lesson);
  }

  @override
  Widget build(BuildContext context) {
    return const CommonBackPressInterstitial(
      child: Scaffold(
        backgroundColor: AppColors.primaryBackground,
        body: LessonPracticeContent(),
      ),
    );
  }
}
