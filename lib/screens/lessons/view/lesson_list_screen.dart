import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../../common/constants/app_ad_ids.dart';
import '../../../common/constants/app_colors.dart';
import '../../../common/widgets/common_interstitial_ad.dart';
import '../../../common/widgets/common_rewarded_ad.dart';
import '../../../core/routes/app_routes.dart';
import '../widget/lesson_list_content.dart';

class LessonsScreen extends StatelessWidget {
  const LessonsScreen({super.key});

  static Future<T?> open<T>(BuildContext context) {
    return context.push<T>(AppRoutes.lessons);
  }

  @override
  Widget build(BuildContext context) {
    return const CommonBackPressInterstitial(
      child: CommonRewardedAd(
        slot: RewardedAdSlot.lessonUnlock,
        child: Scaffold(
          backgroundColor: AppColors.primaryBackground,
          body: LessonsContent(),
        ),
      ),
    );
  }
}
