import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import '../../../common/constants/app_ad_ids.dart';
import '../../../common/constants/app_colors.dart';
import '../../../common/constants/app_strings.dart';
import '../../../common/localization/app_localization.dart';
import '../../../common/widgets/common_image.dart';
import '../../../common/widgets/common_native_ad.dart';
import '../../../common/widgets/common_sized_box.dart';
import '../../lessons/view/lesson_list_screen.dart';
import '../../recording/view/recording_screen.dart';
import '../../setting/view/setting_screen.dart';
import '../bloc/home_bloc.dart';

class HomeTopBar extends StatefulWidget {
  const HomeTopBar({super.key});

  @override
  State<HomeTopBar> createState() => _HomeTopBarState();
}

class _HomeTopBarState extends State<HomeTopBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _pulseAnimation = Tween<double>(begin: 0.35, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  void _syncPulse(bool isRecording) {
    if (isRecording && !_pulseController.isAnimating) {
      _pulseController.repeat(reverse: true);
    } else if (!isRecording && _pulseController.isAnimating) {
      _pulseController.stop();
      _pulseController.value = 1.0;
    }
  }

  @override
  Widget build(BuildContext context) {
    AppLocalization.watch(context);

    return Container(
      width: double.infinity,
      height: 36.h,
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
            child: BlocBuilder<HomeBloc, HomeState>(
              buildWhen: (previous, current) =>
                  previous.isRecording != current.isRecording ||
                  previous.isSavingRecording != current.isSavingRecording ||
                  previous.activeBackground != current.activeBackground ||
                  previous.hasRecordings != current.hasRecordings,
              builder: (context, state) {
                _syncPulse(state.isRecording);
                final activeBg = state.activeBackground;

                return Row(
                  children: [
                    Padding(
                      padding: EdgeInsets.only(left: 10.w),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _RecordIconButton(
                            key: const Key('home_record_button'),
                            isRecording: state.isRecording,
                            isSaving: state.isSavingRecording,
                            pulseAnimation: _pulseAnimation,
                            onTap: () {
                              context.read<HomeBloc>().add(
                                ToggleRecordingEvent(),
                              );
                            },
                          ),
                          const SBW10(),
                          _TopBarIconButton(
                            key: const Key('home_lessons_button'),
                            tooltip: AppStrings.lessonsTooltip,
                            onTap: () {
                              final homeBloc = context.read<HomeBloc>();
                              if (homeBloc.state.activeBackground != null) {
                                homeBloc.add(SelectBackgroundSoundEvent(null));
                              }
                              LessonsScreen.open(context);
                            },
                            child: CommonImage(
                              imagePath: AppStrings.playIconAsset,
                              width: 15.h,
                              height: 15.h,
                            ),
                          ),
                          const SBW10(),
                          _TopBarIconButton(
                            key: const Key('home_background_button'),
                            tooltip: activeBg != null
                                ? '${activeBg.label} • ${AppStrings.nextBackgroundTooltip}'
                                : AppStrings.nextBackgroundTooltip,
                            isHighlighted: activeBg != null,
                            onTap: () {
                              context.read<HomeBloc>().add(
                                CycleNextBackgroundSoundEvent(),
                              );
                            },
                            onLongPress: activeBg != null
                                ? () {
                                    context.read<HomeBloc>().add(
                                      SelectBackgroundSoundEvent(null),
                                    );
                                  }
                                : null,
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 180),
                              child: Icon(
                                activeBg?.icon ?? Icons.music_off_rounded,
                                key: ValueKey(activeBg?.name ?? 'bg_off'),
                                size: 16.h,
                                color: activeBg != null
                                    ? AppColors.accentAmber
                                    : AppColors.textMuted,
                              ),
                            ),
                          ),
                          const SBW10(),
                          _TopBarIconButton(
                            key: const Key('home_recordings_button'),
                            tooltip: AppStrings.recordingsFolderTooltip,
                            hasIndicatorDot: state.hasRecordings,
                            onTap: () async {
                              final homeBloc = context.read<HomeBloc>();
                              await RecordingScreen.open(context);
                              if (!homeBloc.isClosed) {
                                homeBloc.add(RefreshRecordingsIndicatorEvent());
                              }
                            },
                            child: Icon(
                              Icons.folder_rounded,
                              size: 16.h,
                              color: AppColors.accentGold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: CommonNativeAd(
                        key: const ValueKey(NativeAdSlot.homeTop),
                        slot: NativeAdSlot.homeTop,
                        height: 36.h,
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.only(right: 10.w),
                      child: _TopBarIconButton(
                        key: const Key('home_settings_button'),
                        tooltip: AppStrings.settingsTooltip,
                        onTap: () async {
                          final homeBloc = context.read<HomeBloc>();
                          await SettingScreen.open(context);
                          if (!homeBloc.isClosed) {
                            homeBloc.add(RefreshSettingsEvent());
                          }
                        },
                        child: Icon(
                          Icons.settings_rounded,
                          size: 16.h,
                          color: AppColors.textPrimary,
                        ),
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

class _RecordIconButton extends StatelessWidget {
  const _RecordIconButton({
    super.key,
    required this.isRecording,
    required this.isSaving,
    required this.pulseAnimation,
    required this.onTap,
  });

  final bool isRecording;
  final bool isSaving;
  final Animation<double> pulseAnimation;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: isRecording ? AppStrings.stopLabel : AppStrings.recordLabel,
      child: InkWell(
        onTap: isSaving ? null : onTap,
        borderRadius: BorderRadius.circular(14.r),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 28.h,
          height: 28.h,
          decoration: BoxDecoration(
            color: isRecording
                ? AppColors.recordRedGlow
                : AppColors.surfaceDark,
            shape: BoxShape.circle,
            border: Border.all(
              color: isRecording ? AppColors.recordRed : AppColors.borderSubtle,
            ),
          ),
          child: Center(
            child: isSaving
                ? SBBox(
                    width: 14.h,
                    height: 14.h,
                    child: const CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.accentGold,
                    ),
                  )
                : isRecording
                ? FadeTransition(
                    opacity: pulseAnimation,
                    child: CommonImage(
                      imagePath: AppStrings.stopIconAsset,
                      width: 16.h,
                      height: 16.h,
                    ),
                  )
                : CommonImage(
                    imagePath: AppStrings.recordIconAsset,
                    width: 16.h,
                    height: 16.h,
                  ),
          ),
        ),
      ),
    );
  }
}

class _TopBarIconButton extends StatelessWidget {
  const _TopBarIconButton({
    super.key,
    required this.tooltip,
    required this.child,
    required this.onTap,
    this.onLongPress,
    this.isHighlighted = false,
    this.hasIndicatorDot = false,
  });

  final String tooltip;
  final Widget child;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final bool isHighlighted;
  final bool hasIndicatorDot;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(14.r),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 28.h,
              height: 28.h,
              decoration: BoxDecoration(
                color: AppColors.surfaceDark,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isHighlighted
                      ? AppColors.accentGold
                      : AppColors.borderSubtle,
                ),
              ),
              child: Center(child: child),
            ),
            if (hasIndicatorDot)
              Positioned(
                top: -1.h,
                right: -1.h,
                child: Container(
                  width: 7.h,
                  height: 7.h,
                  decoration: const BoxDecoration(
                    color: AppColors.accentGold,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
