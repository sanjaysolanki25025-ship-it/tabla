import 'dart:async';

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
import '../../../common/widgets/common_snackbar.dart';
import '../../../common/widgets/common_text.dart';
import '../../../data/helpers/ad_helper.dart';
import '../../../data/helpers/firebase_helper.dart';
import '../../language/view/language_screen.dart';
import '../../sensitivity/view/sensitivity_screen.dart';
import '../bloc/setting_bloc.dart';

class SettingContent extends StatelessWidget {
  const SettingContent({super.key});

  @override
  Widget build(BuildContext context) {
    final currentLanguage = AppLocalization.watch(context);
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
            const _SettingHeaderBar(),
            Expanded(
              child: SafeArea(
                top: false,
                child: BlocBuilder<SettingBloc, SettingState>(
                  builder: (context, state) {
                    if (state.status == SettingStatus.loading) {
                      return const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.accentGold,
                        ),
                      );
                    }

                    return ListView(
                      padding: EdgeInsets.symmetric(
                        horizontal: 18.w,
                        vertical: 10.h,
                      ),
                      children: [
                        _SettingOptionCard(
                          key: const Key('setting_sensitivity_option'),
                          icon: Icons.touch_app_rounded,
                          title: AppStrings.tablaSensitivityTitle,
                          subtitle: AppStrings.tablaSensitivitySubtitle,
                          valueBadge:
                              '${state.sensitivityPercent}% • ${state.sensitivityLevelLabel}',
                          onTap: () async {
                            final settingBloc = context.read<SettingBloc>();
                            await SensitivityScreen.open(context);
                            if (context.mounted &&
                                TablaFirebaseScope.of(context).isAdEnabled) {
                              unawaited(
                                TablaAdScope.of(context).preloadInterstitial(
                                  InterstitialAdSlot.backPress,
                                ),
                              );
                            }
                            if (!settingBloc.isClosed) {
                              settingBloc.add(RefreshSettingEvent());
                            }
                          },
                        ),
                        const SBH7(),
                        _SettingSwitchCard(
                          key: const Key('setting_record_bg_option'),
                          switchKey: const Key('setting_record_bg_switch'),
                          icon: Icons.music_note_rounded,
                          title: AppStrings.recordWithBgTitle,
                          subtitle: state.recordWithBackgroundMusic
                              ? AppStrings.recordWithBgOnSubtitle
                              : AppStrings.recordWithBgOffSubtitle,
                          value: state.recordWithBackgroundMusic,
                          onChanged: (enabled) {
                            context.read<SettingBloc>().add(
                              ToggleRecordWithBackgroundEvent(enabled),
                            );
                          },
                        ),
                        const SBH7(),
                        _SettingVolumeCard(
                          key: const Key('setting_sound_option'),
                          volume: state.masterVolume,
                          volumePercent: state.masterVolumePercent,
                          onChanged: (volume) {
                            context.read<SettingBloc>().add(
                              ChangeMasterVolumeEvent(volume),
                            );
                          },
                        ),
                        const SBH7(),
                        _SettingOptionCard(
                          key: const Key('setting_language_option'),
                          icon: Icons.translate_rounded,
                          title: AppStrings.appLanguageTitle,
                          subtitle: AppStrings.appLanguageSubtitle,
                          valueBadge:
                              '${currentLanguage.nativeName} • ${currentLanguage.badgeCode}',
                          onTap: () async {
                            final settingBloc = context.read<SettingBloc>();
                            final changed = await LanguageScreen.open(
                              context,
                              isFromSettings: true,
                            );
                            if (context.mounted &&
                                TablaFirebaseScope.of(context).isAdEnabled) {
                              unawaited(
                                TablaAdScope.of(context).preloadInterstitial(
                                  InterstitialAdSlot.backPress,
                                ),
                              );
                            }
                            if (changed == true && context.mounted) {
                              CommonSnackBar.show(
                                context,
                                message: AppStrings.languageChangedMsg,
                                type: CommonSnackBarType.success,
                              );
                            }
                            if (!settingBloc.isClosed) {
                              settingBloc.add(RefreshSettingEvent());
                            }
                          },
                        ),
                      ],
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

class _SettingHeaderBar extends StatelessWidget {
  const _SettingHeaderBar();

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
            child: Row(
              children: [
                Padding(
                  padding: EdgeInsets.only(left: 12.w),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Tooltip(
                        message: AppStrings.backLabel,
                        child: InkWell(
                          key: const Key('setting_back_button'),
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
                        Icons.settings_rounded,
                        color: AppColors.accentGold,
                        size: 18.h,
                      ),
                      const SBW10(),
                      ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: 210.w),
                        child: CommonText(
                          AppStrings.settingsTitle,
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
                    key: const ValueKey(NativeAdSlot.settingTop),
                    slot: NativeAdSlot.settingTop,
                    height: 44.h,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingOptionCard extends StatelessWidget {
  const _SettingOptionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.valueBadge,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String valueBadge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14.r),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
        decoration: BoxDecoration(
          color: AppColors.secondaryBackground,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(color: AppColors.borderSubtle),
        ),
        child: Row(
          children: [
            Container(
              width: 32.h,
              height: 32.h,
              decoration: BoxDecoration(
                color: AppColors.surfaceDark,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: Icon(
                icon,
                color: AppColors.accentGold,
                size: 17.h,
              ),
            ),
            const SBW15(),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CommonText(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.cardTitle,
                  ),
                  const SBH2(),
                  CommonText(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.cardSubtitle,
                  ),
                ],
              ),
            ),
            const SBW10(),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
              decoration: BoxDecoration(
                color: AppColors.surfaceDark,
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(color: AppColors.accentGold),
              ),
              child: CommonText(
                valueBadge,
                style: AppTextStyles.badgeLabel,
              ),
            ),
            const SBW10(),
            Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textSecondary,
              size: 20.h,
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingSwitchCard extends StatelessWidget {
  const _SettingSwitchCard({
    super.key,
    required this.switchKey,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final Key switchKey;
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!value),
      borderRadius: BorderRadius.circular(14.r),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: AppColors.secondaryBackground,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(color: AppColors.borderSubtle),
        ),
        child: Row(
          children: [
            Container(
              width: 32.h,
              height: 32.h,
              decoration: BoxDecoration(
                color: AppColors.surfaceDark,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: Icon(
                icon,
                color: value ? AppColors.accentGold : AppColors.textMuted,
                size: 17.h,
              ),
            ),
            const SBW15(),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CommonText(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.cardTitle,
                  ),
                  const SBH2(),
                  CommonText(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.cardSubtitle,
                  ),
                ],
              ),
            ),
            const SBW10(),
            Switch(
              key: switchKey,
              value: value,
              activeThumbColor: AppColors.accentAmber,
              activeTrackColor: AppColors.surfaceElevated,
              inactiveThumbColor: AppColors.textMuted,
              inactiveTrackColor: AppColors.surfaceDark,
              trackOutlineColor: WidgetStateProperty.resolveWith((states) {
                return states.contains(WidgetState.selected)
                    ? AppColors.accentGold
                    : AppColors.borderSubtle;
              }),
              onChanged: onChanged,
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingVolumeCard extends StatelessWidget {
  const _SettingVolumeCard({
    super.key,
    required this.volume,
    required this.volumePercent,
    required this.onChanged,
  });

  final double volume;
  final int volumePercent;
  final ValueChanged<double> onChanged;

  IconData get _volumeIcon {
    if (volume <= 0.01) return Icons.volume_off_rounded;
    if (volume < 0.5) return Icons.volume_down_rounded;
    return Icons.volume_up_rounded;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: AppColors.secondaryBackground,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32.h,
                height: 32.h,
                decoration: BoxDecoration(
                  color: AppColors.surfaceDark,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: Icon(
                  _volumeIcon,
                  color: volume <= 0.01
                      ? AppColors.textMuted
                      : AppColors.accentGold,
                  size: 17.h,
                ),
              ),
              const SBW15(),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CommonText(
                      AppStrings.appSoundTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.cardTitle,
                    ),
                    const SBH2(),
                    CommonText(
                      AppStrings.appSoundSubtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.cardSubtitle,
                    ),
                  ],
                ),
              ),
              const SBW10(),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: AppColors.surfaceDark,
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(
                    color: volume <= 0.01
                        ? AppColors.borderSubtle
                        : AppColors.accentGold,
                  ),
                ),
                child: CommonText(
                  '$volumePercent%',
                  style: AppTextStyles.badgeLabel,
                  color: volume <= 0.01
                      ? AppColors.textMuted
                      : AppColors.accentAmber,
                ),
              ),
            ],
          ),
          const SBH5(),
          Row(
            children: [
              Tooltip(
                message: AppStrings.decreaseVolumeTooltip,
                child: InkWell(
                  key: const Key('setting_sound_decrease'),
                  onTap: volume <= 0.0
                      ? null
                      : () => onChanged((volume - 0.1).clamp(0.0, 1.0)),
                  borderRadius: BorderRadius.circular(14.r),
                  child: Container(
                    width: 26.h,
                    height: 26.h,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceDark,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.borderSubtle),
                    ),
                    child: Icon(
                      Icons.remove_rounded,
                      size: 15.h,
                      color: volume <= 0.0
                          ? AppColors.textMuted
                          : AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
              const SBW5(),
              Expanded(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: AppColors.accentGold,
                    inactiveTrackColor: AppColors.surfaceElevated,
                    thumbColor: AppColors.accentAmber,
                    overlayColor: AppColors.borderSubtle,
                    trackHeight: 5.h,
                    overlayShape: RoundSliderOverlayShape(overlayRadius: 12.r),
                  ),
                  child: Slider(
                    key: const Key('setting_sound_slider'),
                    value: volume,
                    min: 0.0,
                    max: 1.0,
                    divisions: 20,
                    onChanged: onChanged,
                  ),
                ),
              ),
              const SBW5(),
              Tooltip(
                message: AppStrings.increaseVolumeTooltip,
                child: InkWell(
                  key: const Key('setting_sound_increase'),
                  onTap: volume >= 1.0
                      ? null
                      : () => onChanged((volume + 0.1).clamp(0.0, 1.0)),
                  borderRadius: BorderRadius.circular(14.r),
                  child: Container(
                    width: 26.h,
                    height: 26.h,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceDark,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.borderSubtle),
                    ),
                    child: Icon(
                      Icons.add_rounded,
                      size: 15.h,
                      color: volume >= 1.0
                          ? AppColors.textMuted
                          : AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
