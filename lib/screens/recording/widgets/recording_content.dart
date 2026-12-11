import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import '../../../common/constants/app_ad_ids.dart';
import '../../../common/constants/app_colors.dart';
import '../../../common/constants/app_strings.dart';
import '../../../common/constants/app_text_styles.dart';
import '../../../common/localization/app_localization.dart';
import '../../../common/widgets/common_image.dart';
import '../../../common/widgets/common_native_ad.dart';
import '../../../common/widgets/common_sized_box.dart';
import '../../../common/widgets/common_text.dart';
import '../../home/model/tabla_recording.dart';
import '../bloc/recording_bloc.dart';

class RecordingContent extends StatelessWidget {
  const RecordingContent({super.key});

  @override
  Widget build(BuildContext context) {
    AppLocalization.watch(context);

    return Stack(
      fit: StackFit.expand,
      children: [
        const Opacity(
          opacity: 0.25,
          child: CommonImage(
            imagePath: AppStrings.backgroundImageAsset,
            fit: BoxFit.cover,
          ),
        ),
        const ColoredBox(color: AppColors.overlayScrim),
        Column(
          children: [
            const _RecordingHeaderBar(),
            Expanded(
              child: SafeArea(
                top: false,
                child: BlocBuilder<RecordingBloc, RecordingState>(
                  builder: (context, state) {
                    if (state.status == RecordingStatus.loading) {
                      return const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.accentGold,
                        ),
                      );
                    }

                    if (state.recordings.isEmpty) {
                      return const _EmptyRecordingView();
                    }

                    return ListView.separated(
                      padding: EdgeInsets.symmetric(
                        horizontal: 18.w,
                        vertical: 14.h,
                      ),
                      itemCount: state.recordings.length,
                      separatorBuilder: (_, _) => const SBH10(),
                      itemBuilder: (context, index) {
                        final item = state.recordings[index];
                        final isPlaying = state.playingRecordingId == item.id;
                        return _RecordingListTile(
                          item: item,
                          isPlaying: isPlaying,
                          onTogglePlay: () {
                            context.read<RecordingBloc>().add(
                              TogglePlayRecordingEvent(item),
                            );
                          },
                          onDelete: () {
                            context.read<RecordingBloc>().add(
                              DeleteRecordingEvent(item.id),
                            );
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _RecordingHeaderBar extends StatelessWidget {
  const _RecordingHeaderBar();

  @override
  Widget build(BuildContext context) {
    AppLocalization.watch(context);

    return Container(
      width: double.infinity,
      height: 44.h,
      decoration: const BoxDecoration(
        color: AppColors.topBarBackdrop,
        border: Border(
          bottom: BorderSide(color: AppColors.borderSubtle, width: 1),
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          const Opacity(
            opacity: 0.45,
            child: CommonImage(
              imagePath: AppStrings.headerBackgroundImageAsset,
              fit: BoxFit.fill,
            ),
          ),
          SafeArea(
            top: false,
            bottom: false,
            child: BlocBuilder<RecordingBloc, RecordingState>(
              buildWhen: (previous, current) =>
                  previous.recordings.length != current.recordings.length,
              builder: (context, state) {
                return Row(
                  children: [
                    Padding(
                      padding: EdgeInsets.only(left: 12.w),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Tooltip(
                            message: AppStrings.backLabel,
                            child: InkWell(
                              key: const Key('recordings_back_button'),
                              onTap: () => Navigator.of(context).maybePop(),
                              borderRadius: BorderRadius.circular(16.r),
                              child: Container(
                                width: 30.h,
                                height: 30.h,
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceDark,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.borderSubtle,
                                  ),
                                ),
                                child: Icon(
                                  Icons.arrow_back_rounded,
                                  color: AppColors.textPrimary,
                                  size: 16.h,
                                ),
                              ),
                            ),
                          ),
                          const SBW10(),
                          Icon(
                            Icons.folder_rounded,
                            color: AppColors.accentGold,
                            size: 18.h,
                          ),
                          const SBW10(),
                          ConstrainedBox(
                            constraints: BoxConstraints(maxWidth: 210.w),
                            child: CommonText(
                              '${AppStrings.recordingsLabel} (${state.recordings.length})',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.screenHeader,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: CommonNativeAd(
                        key: const ValueKey(NativeAdSlot.recordingTop),
                        slot: NativeAdSlot.recordingTop,
                        height: 44.h,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyRecordingView extends StatelessWidget {
  const _EmptyRecordingView();

  @override
  Widget build(BuildContext context) {
    AppLocalization.watch(context);

    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 24.w),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 20.h),
          decoration: BoxDecoration(
            color: AppColors.secondaryBackground,
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48.h,
                height: 48.h,
                decoration: BoxDecoration(
                  color: AppColors.surfaceDark,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: Icon(
                  Icons.folder_open_rounded,
                  color: AppColors.accentGold,
                  size: 24.h,
                ),
              ),
              const SBH10(),
              CommonText(
                AppStrings.noRecordingsTitle,
                style: AppTextStyles.screenHeader,
                fontWeight: FontWeight.w600,
              ),
              const SBH5(),
              CommonText(
                AppStrings.noRecordingsSubtitle,
                textAlign: TextAlign.center,
                style: AppTextStyles.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecordingListTile extends StatelessWidget {
  const _RecordingListTile({
    required this.item,
    required this.isPlaying,
    required this.onTogglePlay,
    required this.onDelete,
  });

  final TablaRecordingItem item;
  final bool isPlaying;
  final VoidCallback onTogglePlay;
  final VoidCallback onDelete;

  String _formatDateTime(DateTime dt) {
    final day = dt.day.toString().padLeft(2, '0');
    final month = dt.month.toString().padLeft(2, '0');
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$day/$month $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final subtitleParts = <String>[
      item.formattedDuration,
      '${item.hitCount} ${AppStrings.hitsSuffix}',
      if (item.backgroundTrackLabel != null &&
          item.backgroundTrackLabel!.isNotEmpty)
        '${AppStrings.withBgLabel} ${item.backgroundTrackLabel}',
      item.formattedSize,
      _formatDateTime(item.createdAt),
    ];

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: AppColors.secondaryBackground,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(
          color: isPlaying ? AppColors.accentGold : AppColors.borderSubtle,
        ),
      ),
      child: Row(
        children: [
          InkWell(
            key: Key('recording_play_${item.id}'),
            onTap: onTogglePlay,
            borderRadius: BorderRadius.circular(20.r),
            child: Container(
              width: 34.h,
              height: 34.h,
              decoration: BoxDecoration(
                color: AppColors.surfaceDark,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isPlaying
                      ? AppColors.accentGold
                      : AppColors.borderSubtle,
                ),
              ),
              child: Center(
                child: CommonImage(
                  imagePath: isPlaying
                      ? AppStrings.pauseIconAsset
                      : AppStrings.playIconAsset,
                  width: 20.h,
                  height: 20.h,
                ),
              ),
            ),
          ),
          const SBW15(),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CommonText(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.cardTitle,
                  color: isPlaying
                      ? AppColors.accentAmber
                      : AppColors.textPrimary,
                ),
                const SBH2(),
                CommonText(
                  subtitleParts.join(' • '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.cardSubtitle,
                ),
              ],
            ),
          ),
          const SBW10(),
          Tooltip(
            message: AppStrings.deleteLabel,
            child: InkWell(
              key: Key('recording_delete_${item.id}'),
              onTap: onDelete,
              borderRadius: BorderRadius.circular(18.r),
              child: Container(
                width: 32.h,
                height: 32.h,
                decoration: BoxDecoration(
                  color: AppColors.recordRedGlow,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: Center(
                  child: CommonImage(
                    imagePath: AppStrings.trashIconAsset,
                    width: 18.h,
                    height: 18.h,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
