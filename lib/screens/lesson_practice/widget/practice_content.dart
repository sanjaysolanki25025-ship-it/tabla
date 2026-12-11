import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import '../../../common/constants/app_colors.dart';
import '../../../common/constants/app_strings.dart';
import '../../../common/constants/app_text_styles.dart';
import '../../../common/localization/app_localization.dart';
import '../../../common/widgets/common_image.dart';
import '../../../common/widgets/common_sized_box.dart';
import '../../../common/widgets/common_text.dart';
import '../../home/model/tabla_instrument.dart';
import '../../home/widget/asset_alpha_hit_tester.dart';
import '../../home/widget/effect_pad_widget.dart';
import '../../home/widget/tabla_drum_widget.dart';
import '../bloc/practice_bloc.dart';

class LessonPracticeContent extends StatefulWidget {
  const LessonPracticeContent({super.key});

  @override
  State<LessonPracticeContent> createState() => _LessonPracticeContentState();
}

class _LessonPracticeContentState extends State<LessonPracticeContent> {
  final AssetAlphaHitTester _hitTester = AssetAlphaHitTester();

  @override
  void initState() {
    super.initState();
    _hitTester.preload();
  }

  @override
  void dispose() {
    _hitTester.dispose();
    super.dispose();
  }

  void _handlePointerDown(
    PointerDownEvent event,
    TablaPlayfieldLayout layout,
  ) {
    final zone = _hitTester.hitTest(event.localPosition, layout);
    if (zone == null) return;
    context.read<LessonPracticeBloc>().add(PracticeTapZoneEvent(zone));
  }

  @override
  Widget build(BuildContext context) {
    AppLocalization.watch(context);

    return Column(
      children: [
        const _LessonPracticeTopBar(),
        Expanded(
          child: ClipRect(
            child: Stack(
              fit: StackFit.expand,
              children: [
                const CommonImage(
                  imagePath: AppStrings.backgroundImageAsset,
                  fit: BoxFit.cover,
                ),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final layout = TablaPlayfieldLayout(constraints.biggest);

                    return BlocBuilder<LessonPracticeBloc, LessonPracticeState>(
                      builder: (context, state) {
                        final highlighted = state.highlightedZones;

                        return Stack(
                          fit: StackFit.expand,
                          children: [
                            Directionality(
                              textDirection: TextDirection.ltr,
                              child: Listener(
                                key: const Key('lesson_playfield_listener'),
                                behavior: HitTestBehavior.opaque,
                                onPointerDown: (event) =>
                                    _handlePointerDown(event, layout),
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    for (final pad in TablaSoundZone.pads)
                                      if (layout.padRects[pad.padSlot]
                                          case final rect?)
                                        Positioned.fromRect(
                                          rect: rect,
                                          child: EffectPadWidget(
                                            key: Key('lesson_pad_${pad.name}'),
                                            zone: pad,
                                            width: rect.width,
                                            height: rect.height,
                                            hitCount: state.padHitCount(
                                              pad.padSlot!,
                                            ),
                                            pressSensitivity:
                                                state.pressSensitivity,
                                            isHighlighted: highlighted.contains(
                                              pad,
                                            ),
                                          ),
                                        ),
                                    Positioned.fromRect(
                                      rect: layout.leftDrumRect,
                                      child: TablaDrumWidget(
                                        key: const Key('lesson_drum_left'),
                                        side: TablaDrumSide.left,
                                        size: layout.drumSize,
                                        hitCount: state.leftDrumHitCount,
                                        pressSensitivity: state.pressSensitivity,
                                        highlightedZones: highlighted,
                                      ),
                                    ),
                                    Positioned.fromRect(
                                      rect: layout.rightDrumRect,
                                      child: TablaDrumWidget(
                                        key: const Key('lesson_drum_right'),
                                        side: TablaDrumSide.right,
                                        size: layout.drumSize,
                                        hitCount: state.rightDrumHitCount,
                                        pressSensitivity: state.pressSensitivity,
                                        highlightedZones: highlighted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            if (state.phase == LessonPracticePhase.listenCue)
                              const _ListenCueOverlay(),
                            if (state.phase == LessonPracticePhase.startCue)
                              const _StartCueOverlay(),
                            if (state.phase == LessonPracticePhase.completed)
                              _LessonCompleteOverlay(
                                state: state,
                                onReplay: () {
                                  context.read<LessonPracticeBloc>().add(
                                    RestartLessonPracticeEvent(),
                                  );
                                },
                                onDone: () => Navigator.of(context).pop(),
                              ),
                          ],
                        );
                      },
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _LessonPracticeTopBar extends StatelessWidget {
  const _LessonPracticeTopBar();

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
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 10.w),
              child: BlocBuilder<LessonPracticeBloc, LessonPracticeState>(
                builder: (context, state) {
                  final isListeningPhase =
                      state.phase == LessonPracticePhase.listenCue ||
                      state.phase == LessonPracticePhase.listening;
                  final stepDisplay = isListeningPhase
                      ? '${(state.listenStepIndex + 1).clamp(0, state.totalNotes)}/${state.totalNotes}'
                      : '${state.practiceStepIndex.clamp(0, state.totalNotes)}/${state.totalNotes}';

                  return Row(
                    children: [
                      Tooltip(
                        message: AppStrings.backLabel,
                        child: InkWell(
                          key: const Key('lesson_practice_back_button'),
                          onTap: () => Navigator.of(context).maybePop(),
                          borderRadius: BorderRadius.circular(14.r),
                          child: Container(
                            width: 28.h,
                            height: 28.h,
                            decoration: BoxDecoration(
                              color: AppColors.surfaceDark,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.borderSubtle,
                              ),
                            ),
                            child: Icon(
                              Icons.arrow_back_rounded,
                              size: 16.h,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                      const SBW10(),
                      Expanded(
                        child: Row(
                          children: [
                            Flexible(
                              child: CommonText(
                                state.lesson.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.topBarTitle,
                              ),
                            ),
                            const SBW10(),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 9.w,
                                vertical: 3.h,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceDark,
                                borderRadius: BorderRadius.circular(12.r),
                                border: Border.all(
                                  color: isListeningPhase
                                      ? AppColors.lessonHighlight
                                      : AppColors.accentGold,
                                ),
                              ),
                              child: CommonText(
                                isListeningPhase
                                    ? '${AppStrings.lessonListenLabel} • $stepDisplay'
                                    : '${AppStrings.lessonPracticeLabel} • $stepDisplay',
                                style: AppTextStyles.compactBadgeLabel,
                                color: isListeningPhase
                                    ? AppColors.lessonHighlight
                                    : AppColors.accentAmber,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _TopActionButton(
                        key: const Key('lesson_practice_restart_button'),
                        iconAsset: AppStrings.restartLessonIconAsset,
                        fallbackIcon: Icons.replay_rounded,
                        label: AppStrings.lessonRestartLabel,
                        borderColor: AppColors.accentGold,
                        onTap: () {
                          context.read<LessonPracticeBloc>().add(
                            RestartLessonPracticeEvent(),
                          );
                        },
                      ),
                      if (isListeningPhase) ...[
                        const SBW10(),
                        Tooltip(
                          message: AppStrings.lessonSkipTooltip,
                          child: _TopActionButton(
                            key: const Key('lesson_practice_skip_button'),
                            iconAsset: AppStrings.skipIconAsset,
                            fallbackIcon: Icons.fast_forward_rounded,
                            label: AppStrings.lessonSkipLabel,
                            borderColor: AppColors.lessonHighlight,
                            onTap: () {
                              context.read<LessonPracticeBloc>().add(
                                SkipListenPhaseEvent(),
                              );
                            },
                          ),
                        ),
                      ],
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopActionButton extends StatelessWidget {
  const _TopActionButton({
    super.key,
    required this.iconAsset,
    required this.fallbackIcon,
    required this.label,
    required this.borderColor,
    required this.onTap,
  });

  final String iconAsset;
  final IconData fallbackIcon;
  final String label;
  final Color borderColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14.r),
      child: Container(
        height: 28.h,
        padding: EdgeInsets.symmetric(horizontal: 10.w),
        decoration: BoxDecoration(
          color: AppColors.surfaceDark,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(color: borderColor),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CommonImage(
              imagePath: iconAsset,
              width: 14.h,
              height: 14.h,
            ),
            const SBW5(),
            CommonText(
              label,
              style: AppTextStyles.badgeLabel,
              color: AppColors.textPrimary,
            ),
          ],
        ),
      ),
    );
  }
}

class _ListenCueOverlay extends StatelessWidget {
  const _ListenCueOverlay();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Center(
        child: Container(
          key: const Key('lesson_listen_overlay'),
          padding: EdgeInsets.symmetric(horizontal: 26.w, vertical: 14.h),
          decoration: BoxDecoration(
            color: AppColors.overlayModalScrim,
            borderRadius: BorderRadius.circular(18.r),
            border: Border.all(
              color: AppColors.lessonHighlight,
              width: 1.5,
            ),
            boxShadow: const [
              BoxShadow(
                color: AppColors.lessonHighlightGlow,
                blurRadius: 18,
                spreadRadius: 2,
              ),
            ],
          ),
          child: CommonImage(
            imagePath: AppStrings.listenImageAsset,
            width: 150.w,
            height: 52.h,
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }
}

class _StartCueOverlay extends StatelessWidget {
  const _StartCueOverlay();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Center(
        child: Container(
          key: const Key('lesson_start_overlay'),
          padding: EdgeInsets.symmetric(horizontal: 26.w, vertical: 14.h),
          decoration: BoxDecoration(
            color: AppColors.overlayModalScrim,
            borderRadius: BorderRadius.circular(18.r),
            border: Border.all(
              color: AppColors.accentGold,
              width: 1.5,
            ),
            boxShadow: const [
              BoxShadow(
                color: AppColors.lessonHighlightGlow,
                blurRadius: 18,
                spreadRadius: 2,
              ),
            ],
          ),
          child: CommonImage(
            imagePath: AppStrings.startImageAsset,
            width: 160.w,
            height: 56.h,
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }
}

class _LessonCompleteOverlay extends StatelessWidget {
  const _LessonCompleteOverlay({
    required this.state,
    required this.onReplay,
    required this.onDone,
  });

  final LessonPracticeState state;
  final VoidCallback onReplay;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.overlayModalScrim,
      child: Center(
        child: Container(
          key: const Key('lesson_complete_dialog'),
          width: 340.w,
          constraints: BoxConstraints(maxHeight: 310.h),
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
          decoration: BoxDecoration(
            color: AppColors.secondaryBackground,
            borderRadius: BorderRadius.circular(18.r),
            border: Border.all(color: AppColors.accentGold, width: 1.5),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CommonText(
                  AppStrings.lessonCompleteTitle,
                  style: AppTextStyles.dialogTitle,
                ),
                const SBH2(),
                CommonText(
                  state.lesson.name,
                  style: AppTextStyles.bodySmall,
                  color: AppColors.accentAmber,
                  fontWeight: FontWeight.w600,
                ),
                const SBH5(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (int i = 0; i < 5; i++)
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 3.w),
                        child: Icon(
                          i < state.earnedStars
                              ? Icons.star_rounded
                              : Icons.star_border_rounded,
                          size: 20.h,
                          color: i < state.earnedStars
                              ? AppColors.accentGold
                              : AppColors.textMuted,
                        ),
                      ),
                  ],
                ),
                const SBH5(),
                Row(
                  children: [
                    Expanded(
                      child: _ResultStatCard(
                        label: AppStrings.lessonScoreLabel,
                        value: '${state.score}',
                      ),
                    ),
                    const SBW5(),
                    Expanded(
                      child: _ResultStatCard(
                        label: AppStrings.lessonNotesHitLabel,
                        value: '${state.correctHits}/${state.totalNotes}',
                      ),
                    ),
                    const SBW5(),
                    Expanded(
                      child: _ResultStatCard(
                        label: AppStrings.lessonAccuracyLabel,
                        value: '${state.accuracyPercent}%',
                      ),
                    ),
                  ],
                ),
                const SBH5(),
                Row(
                  children: [
                    Expanded(
                      child: _ResultStatCard(
                        label: AppStrings.lessonBestStreakLabel,
                        value: '${state.bestStreak}',
                      ),
                    ),
                    const SBW5(),
                    Expanded(
                      child: _ResultStatCard(
                        label: AppStrings.lessonErrorsLabel,
                        value: '${state.wrongHits}',
                      ),
                    ),
                  ],
                ),
                const SBH10(),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        key: const Key('lesson_replay_button'),
                        onPressed: onReplay,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.textPrimary,
                          side: const BorderSide(color: AppColors.borderSubtle),
                          minimumSize: Size(0, 32.h),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          padding: EdgeInsets.symmetric(vertical: 6.h),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                        ),
                        icon: Icon(Icons.replay_rounded, size: 15.h),
                        label: CommonText(
                          AppStrings.lessonReplayLabel,
                          style: AppTextStyles.chipLabel,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    const SBW10(),
                    Expanded(
                      child: ElevatedButton.icon(
                        key: const Key('lesson_done_button'),
                        onPressed: onDone,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.accentGold,
                          foregroundColor: AppColors.primaryBackground,
                          minimumSize: Size(0, 32.h),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          padding: EdgeInsets.symmetric(vertical: 6.h),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                        ),
                        icon: CommonImage(
                          imagePath: AppStrings.doneIconAsset,
                          width: 15.h,
                          height: 15.h,
                        ),
                        label: CommonText(
                          AppStrings.closeLabel,
                          style: AppTextStyles.chipLabel,
                          color: AppColors.primaryBackground,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ResultStatCard extends StatelessWidget {
  const _ResultStatCard({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 5.h),
      decoration: BoxDecoration(
        color: AppColors.surfaceDark,
        borderRadius: BorderRadius.circular(10.r),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CommonText(
            value,
            style: AppTextStyles.statValue,
          ),
          const SBH2(),
          CommonText(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.statLabel,
          ),
        ],
      ),
    );
  }
}
