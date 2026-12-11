import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import '../../../common/constants/app_colors.dart';
import '../../../common/constants/app_strings.dart';
import '../../../common/constants/app_text_styles.dart';
import '../../../common/widgets/common_sized_box.dart';
import '../../../common/widgets/common_text.dart';
import '../bloc/home_bloc.dart';
import '../model/tabla_instrument.dart';

class BackgroundSoundSheet extends StatelessWidget {
  const BackgroundSoundSheet({super.key});

  static Future<void> show(BuildContext context) {
    final bloc = context.read<HomeBloc>();
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.secondaryBackground,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18.r)),
        side: const BorderSide(color: AppColors.borderSubtle),
      ),
      builder: (_) => BlocProvider.value(
        value: bloc,
        child: const BackgroundSoundSheet(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.82,
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 14.h),
          child: BlocBuilder<HomeBloc, HomeState>(
            builder: (context, state) {
              return SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.spatial_audio_off_rounded,
                          color: AppColors.accentGold,
                          size: 20.h,
                        ),
                        const SBW10(),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              CommonText(
                                AppStrings.backgroundSoundTitle,
                                style: AppTextStyles.dialogHeading,
                              ),
                              CommonText(
                                AppStrings.backgroundSoundSubtitle,
                                style: AppTextStyles.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(
                            Icons.close_rounded,
                            color: AppColors.textSecondary,
                          ),
                          tooltip: AppStrings.closeLabel,
                        ),
                      ],
                    ),
                    const SBH10(),
                    Row(
                      children: [
                        CommonText(
                          AppStrings.backgroundVolumeLabel,
                          style: AppTextStyles.bodyMedium,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                        const SBW10(),
                        Expanded(
                          child: SliderTheme(
                            data: SliderThemeData(
                              activeTrackColor: AppColors.accentGold,
                              inactiveTrackColor: AppColors.surfaceElevated,
                              thumbColor: AppColors.accentAmber,
                              overlayColor: AppColors.overlayScrim,
                              trackHeight: 3.h,
                            ),
                            child: Slider(
                              value: state.backgroundVolume,
                              min: 0.1,
                              max: 1.0,
                              onChanged: (value) {
                                context.read<HomeBloc>().add(
                                  UpdateBackgroundVolumeEvent(value),
                                );
                              },
                            ),
                          ),
                        ),
                        CommonText(
                          '${(state.backgroundVolume * 100).round()}%',
                          style: AppTextStyles.bodyMedium,
                          fontWeight: FontWeight.w600,
                        ),
                      ],
                    ),
                    const SBH10(),
                    Wrap(
                      spacing: 8.w,
                      runSpacing: 8.h,
                      children: [
                        _BackgroundTrackChip(
                          key: const Key('bg_track_off'),
                          label: AppStrings.backgroundOffLabel,
                          isSelected: state.activeBackground == null,
                          onTap: () {
                            context.read<HomeBloc>().add(
                              SelectBackgroundSoundEvent(null),
                            );
                          },
                        ),
                        for (final track in BackgroundSoundTrack.values)
                          _BackgroundTrackChip(
                            key: Key('bg_track_${track.name}'),
                            label: track.label,
                            isSelected: state.activeBackground == track,
                            onTap: () {
                              context.read<HomeBloc>().add(
                                SelectBackgroundSoundEvent(track),
                              );
                            },
                          ),
                      ],
                    ),
                    const SBH10(),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _BackgroundTrackChip extends StatelessWidget {
  const _BackgroundTrackChip({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10.r),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 7.h),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.accentGold : AppColors.surfaceDark,
          borderRadius: BorderRadius.circular(10.r),
          border: Border.all(
            color: isSelected ? AppColors.accentAmber : AppColors.borderSubtle,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isSelected ? Icons.volume_up_rounded : Icons.music_note_rounded,
              size: 14.h,
              color: isSelected
                  ? AppColors.primaryBackground
                  : AppColors.textSecondary,
            ),
            const SBW5(),
            CommonText(
              label,
              style: AppTextStyles.bodyMedium,
              color: isSelected
                  ? AppColors.primaryBackground
                  : AppColors.textPrimary,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            ),
          ],
        ),
      ),
    );
  }
}
