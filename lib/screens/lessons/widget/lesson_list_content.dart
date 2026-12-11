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
import '../../../common/widgets/common_interstitial_ad.dart';
import '../../../common/widgets/common_native_ad.dart';
import '../../../common/widgets/common_rewarded_ad.dart';
import '../../../common/widgets/common_sized_box.dart';
import '../../../common/widgets/common_snackbar.dart';
import '../../../common/widgets/common_text.dart';
import '../../../data/helpers/ad_helper.dart';
import '../../../data/helpers/firebase_helper.dart';
import '../../lesson_practice/view/practice_screen.dart';
import '../bloc/lesson_list_bloc.dart';
import '../model/lesson_model.dart';

class LessonsContent extends StatefulWidget {
  const LessonsContent({super.key});

  @override
  State<LessonsContent> createState() => _LessonsContentState();
}

class _LessonsContentState extends State<LessonsContent> {
  final TextEditingController _searchController = TextEditingController();
  int? _pendingRewardLessonId;
  LessonDifficultyFilter? _pendingCategoryFilter;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openPractice(BuildContext context, LessonItem lesson) async {
    final bloc = context.read<LessonsBloc>();
    bloc.add(ClearReadyLessonEvent());
    await LessonPracticeScreen.open(context, lesson);
    if (context.mounted && TablaFirebaseScope.of(context).isAdEnabled) {
      unawaited(
        TablaAdScope.of(context).preloadInterstitial(
          InterstitialAdSlot.backPress,
        ),
      );
    }
    if (!bloc.isClosed) {
      bloc.add(RefreshLessonsProgressEvent());
    }
  }

  Future<void> _handleLessonTap(BuildContext context, LessonItem lesson) async {
    final bloc = context.read<LessonsBloc>();
    if (_pendingRewardLessonId != null || bloc.state.isDownloading) {
      return;
    }

    setState(() {
      _pendingRewardLessonId = lesson.id;
    });

    try {
      await CommonRewardedAd.showAndProceed(
        context,
        slot: RewardedAdSlot.lessonUnlock,
        waitTimeout: const Duration(milliseconds: 3500),
        onRewardOrUnavailable: () {
          if (!bloc.isClosed) {
            bloc.add(StartDownloadLessonEvent(lesson));
          }
        },
        onDismissedWithoutReward: () {
          CommonSnackBar.show(
            context,
            message: AppStrings.rewardedLessonIncompleteMsg,
            type: CommonSnackBarType.info,
          );
        },
      );
    } finally {
      if (mounted) {
        setState(() {
          _pendingRewardLessonId = null;
        });
      }
    }
  }

  Future<void> _handleCategoryTap(
    BuildContext context,
    LessonDifficultyFilter filter,
  ) async {
    final bloc = context.read<LessonsBloc>();
    if (_pendingCategoryFilter != null ||
        _pendingRewardLessonId != null ||
        bloc.state.isDownloading) {
      return;
    }

    setState(() {
      _pendingCategoryFilter = filter;
    });

    try {
      await CommonInterstitialAd.showAndProceed(
        context,
        slot: InterstitialAdSlot.lessonCategory,
        waitTimeout: const Duration(milliseconds: 3000),
        onProceed: () {
          if (!bloc.isClosed) {
            bloc.add(SelectLessonFilterEvent(filter));
          }
        },
      );
    } finally {
      if (mounted) {
        setState(() {
          _pendingCategoryFilter = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    AppLocalization.watch(context);

    return BlocListener<LessonsBloc, LessonsState>(
      listenWhen: (prev, curr) =>
          curr.readyLesson != null &&
          prev.readyLessonSequence != curr.readyLessonSequence,
      listener: (context, state) {
        final lesson = state.readyLesson;
        if (lesson != null) {
          _openPractice(context, lesson);
        }
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          const Opacity(
            opacity: 0.22,
            child: CommonImage(
              imagePath: AppStrings.backgroundImageAsset,
              fit: BoxFit.cover,
            ),
          ),
          Column(
            children: [
              const _LessonsTopBar(),
              Expanded(
                child: BlocBuilder<LessonsBloc, LessonsState>(
                  builder: (context, state) {
                    if (state.status == LessonsStatus.loading) {
                      return const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.accentGold,
                        ),
                      );
                    }

                    final filtered = state.filteredLessons;

                    return Column(
                      children: [
                        _DifficultyFilterBar(
                          selectedFilter: state.selectedFilter,
                          pendingFilter: _pendingCategoryFilter,
                          isSearchOpen: state.isSearchOpen,
                          searchController: _searchController,
                          onSelectFilter: (filter) =>
                              _handleCategoryTap(context, filter),
                          onToggleSearch: () {
                            if (state.isSearchOpen) {
                              _searchController.clear();
                            }
                            context.read<LessonsBloc>().add(
                              ToggleLessonSearchEvent(),
                            );
                          },
                          onSearchChanged: (query) {
                            context.read<LessonsBloc>().add(
                              UpdateLessonSearchQueryEvent(query),
                            );
                          },
                        ),
                        Expanded(
                          child: SafeArea(
                            top: false,
                            bottom: false,
                            child: filtered.isEmpty
                                ? const _EmptyLessonsState()
                                : ListView.separated(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 16.w,
                                      vertical: 8.h,
                                    ),
                                    itemCount: filtered.length,
                                    separatorBuilder: (_, _) => const SBH5(),
                                    itemBuilder: (context, index) {
                                      final lesson = filtered[index];
                                      final progress = state.progressFor(
                                        lesson.id,
                                      );
                                      return _LessonListTile(
                                        key: Key('lesson_item_${lesson.id}'),
                                        lesson: lesson,
                                        progress: progress,
                                        isUnlocking:
                                            _pendingRewardLessonId == lesson.id,
                                        onTap: () => _handleLessonTap(
                                          context,
                                          lesson,
                                        ),
                                      );
                                    },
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
          BlocBuilder<LessonsBloc, LessonsState>(
            buildWhen: (prev, curr) =>
                prev.downloadingLesson != curr.downloadingLesson ||
                prev.downloadProgress != curr.downloadProgress,
            builder: (context, state) {
              final lesson = state.downloadingLesson;
              if (lesson == null) return const SBShrink();
              return _DownloadLessonOverlay(
                lesson: lesson,
                progress: state.downloadProgress,
                percent: state.downloadPercent,
                onCancel: () {
                  context.read<LessonsBloc>().add(CancelDownloadLessonEvent());
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

class _LessonsTopBar extends StatelessWidget {
  const _LessonsTopBar();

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
                          key: const Key('lessons_back_button'),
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
                        Icons.school_rounded,
                        color: AppColors.accentGold,
                        size: 18.h,
                      ),
                      const SBW10(),
                      ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: 210.w),
                        child: CommonText(
                          AppStrings.lessonsTitle,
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
                    key: const ValueKey(NativeAdSlot.lessonsTop),
                    slot: NativeAdSlot.lessonsTop,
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

class _DifficultyFilterBar extends StatelessWidget {
  const _DifficultyFilterBar({
    required this.selectedFilter,
    required this.pendingFilter,
    required this.isSearchOpen,
    required this.searchController,
    required this.onSelectFilter,
    required this.onToggleSearch,
    required this.onSearchChanged,
  });

  final LessonDifficultyFilter selectedFilter;
  final LessonDifficultyFilter? pendingFilter;
  final bool isSearchOpen;
  final TextEditingController searchController;
  final ValueChanged<LessonDifficultyFilter> onSelectFilter;
  final VoidCallback onToggleSearch;
  final ValueChanged<String> onSearchChanged;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      bottom: false,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 6.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final filter in LessonDifficultyFilter.values) ...[
                    _FilterChipPill(
                      key: Key('lesson_filter_${filter.name}'),
                      label: filter.label,
                      isSelected: selectedFilter == filter,
                      isLoading: pendingFilter == filter,
                      onTap: () => onSelectFilter(filter),
                    ),
                    const SBW10(),
                  ],
                  _FilterChipPill(
                    key: const Key('lessons_find_button'),
                    label: AppStrings.lessonFindLabel,
                    icon: Icons.search_rounded,
                    isSelected: isSearchOpen,
                    onTap: onToggleSearch,
                  ),
                ],
              ),
            ),
            if (isSearchOpen) ...[
              const SBH5(),
              Container(
                height: 32.h,
                padding: EdgeInsets.symmetric(horizontal: 12.w),
                decoration: BoxDecoration(
                  color: AppColors.secondaryBackground,
                  borderRadius: BorderRadius.circular(14.r),
                  border: Border.all(color: AppColors.accentGold),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.search_rounded,
                      size: 16.h,
                      color: AppColors.accentGold,
                    ),
                    const SBW10(),
                    Expanded(
                      child: CommonTextField(
                        key: const Key('lessons_search_field'),
                        controller: searchController,
                        onChanged: onSearchChanged,
                        hintText: AppStrings.lessonSearchHint,
                      ),
                    ),
                    InkWell(
                      onTap: onToggleSearch,
                      borderRadius: BorderRadius.circular(12.r),
                      child: Icon(
                        Icons.close_rounded,
                        size: 16.h,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FilterChipPill extends StatelessWidget {
  const _FilterChipPill({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.icon,
    this.isLoading = false,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final IconData? icon;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16.r),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 5.h),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.surfaceElevated
              : AppColors.secondaryBackground,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: isSelected ? AppColors.accentGold : AppColors.borderSubtle,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isLoading) ...[
              SBBox(
                width: 12.h,
                height: 12.h,
                child: const CircularProgressIndicator(
                  strokeWidth: 1.8,
                  color: AppColors.accentAmber,
                ),
              ),
              const SBW5(),
            ] else if (icon != null) ...[
              Icon(
                icon,
                size: 14.h,
                color: isSelected
                    ? AppColors.accentAmber
                    : AppColors.textSecondary,
              ),
              const SBW5(),
            ],
            CommonText(
              label,
              style: AppTextStyles.chipLabel,
              color: isSelected
                  ? AppColors.accentAmber
                  : AppColors.textSecondary,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            ),
          ],
        ),
      ),
    );
  }
}

class _LessonListTile extends StatelessWidget {
  const _LessonListTile({
    super.key,
    required this.lesson,
    required this.progress,
    required this.onTap,
    this.isUnlocking = false,
  });

  final LessonItem lesson;
  final LessonProgress progress;
  final VoidCallback onTap;
  final bool isUnlocking;

  Color _barColorForDifficulty(int difficulty) {
    if (difficulty <= 2) return AppColors.difficultyGreen;
    if (difficulty <= 4) return AppColors.difficultyYellow;
    return AppColors.difficultyRed;
  }

  @override
  Widget build(BuildContext context) {
    final activeBarColor = _barColorForDifficulty(lesson.difficulty);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14.r),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: AppColors.secondaryBackground,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(color: AppColors.borderSubtle),
        ),
        child: Row(
          children: [
            _LessonThumbnail(category: lesson.category),
            const SBW15(),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: CommonText(
                          lesson.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.cardTitleBold,
                        ),
                      ),
                      if (progress.stars > 0) ...[
                        const SBW10(),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (int i = 0; i < 5; i++)
                              Icon(
                                i < progress.stars
                                    ? Icons.star_rounded
                                    : Icons.star_border_rounded,
                                size: 12.h,
                                color: i < progress.stars
                                    ? AppColors.accentGold
                                    : AppColors.textMuted,
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                  const SBH5(),
                  Row(
                    children: [
                      for (int i = 0; i < 5; i++) ...[
                        Container(
                          width: 14.w,
                          height: 4.5.h,
                          decoration: BoxDecoration(
                            color: i < lesson.difficulty
                                ? activeBarColor
                                : AppColors.surfaceElevated,
                            borderRadius: BorderRadius.circular(2.r),
                          ),
                        ),
                        const SBW2(),
                      ],
                      const SBW10(),
                      Expanded(
                        child: CommonText(
                          '${lesson.category.label} • ${lesson.bpm} ${AppStrings.lessonBpmLabel} • ${lesson.totalNotes} ${AppStrings.lessonNotesLabel}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.cardSubtitle,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SBW10(),
            Container(
              width: 34.h,
              height: 34.h,
              decoration: BoxDecoration(
                color: AppColors.surfaceDark,
                shape: BoxShape.circle,
                border: Border.all(
                  color: progress.isDownloaded
                      ? AppColors.accentGold
                      : AppColors.borderSubtle,
                ),
              ),
              child: isUnlocking
                  ? Center(
                      child: SBBox(
                        width: 16.h,
                        height: 16.h,
                        child: const CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.accentGold,
                        ),
                      ),
                    )
                  : Icon(
                      progress.isDownloaded
                          ? Icons.play_arrow_rounded
                          : Icons.cloud_download_outlined,
                      size: 18.h,
                      color: progress.isDownloaded
                          ? AppColors.accentAmber
                          : AppColors.textPrimary,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LessonThumbnail extends StatelessWidget {
  const _LessonThumbnail({required this.category});

  final LessonDifficultyFilter category;

  Color get _badgeAccent {
    switch (category) {
      case LessonDifficultyFilter.beginner:
        return AppColors.accentGold;
      case LessonDifficultyFilter.easy:
        return AppColors.difficultyGreen;
      case LessonDifficultyFilter.medium:
        return AppColors.difficultyYellow;
      case LessonDifficultyFilter.hard:
        return AppColors.difficultyRed;
      case LessonDifficultyFilter.all:
        return AppColors.accentGold;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 42.h,
          height: 42.h,
          decoration: BoxDecoration(
            color: AppColors.surfaceDark,
            borderRadius: BorderRadius.circular(10.r),
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10.r),
            child: Stack(
              fit: StackFit.expand,
              children: [
                const Opacity(
                  opacity: 0.45,
                  child: CommonImage(
                    imagePath: AppStrings.tablaRightOuterImageAsset,
                    fit: BoxFit.cover,
                  ),
                ),
                Center(
                  child: Icon(
                    Icons.music_note_rounded,
                    size: 18.h,
                    color: _badgeAccent,
                  ),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          bottom: -2.h,
          right: -2.h,
          child: Container(
            width: 17.h,
            height: 17.h,
            decoration: BoxDecoration(
              color: AppColors.textPrimary,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.primaryBackground, width: 1),
            ),
            child: Icon(
              Icons.school_rounded,
              size: 10.h,
              color: AppColors.primaryBackground,
            ),
          ),
        ),
      ],
    );
  }
}

class _EmptyLessonsState extends StatelessWidget {
  const _EmptyLessonsState();

  @override
  Widget build(BuildContext context) {
    AppLocalization.watch(context);

    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 24.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.search_off_rounded,
              size: 40.h,
              color: AppColors.textMuted,
            ),
            const SBH10(),
            CommonText(
              AppStrings.noLessonsTitle,
              style: AppTextStyles.dialogHeading,
            ),
            const SBH5(),
            CommonText(
              AppStrings.noLessonsSubtitle,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w400,
            ),
          ],
        ),
      ),
    );
  }
}

class _DownloadLessonOverlay extends StatelessWidget {
  const _DownloadLessonOverlay({
    required this.lesson,
    required this.progress,
    required this.percent,
    required this.onCancel,
  });

  final LessonItem lesson;
  final double progress;
  final int percent;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.overlayModalScrim,
      child: Center(
        child: Container(
          key: const Key('lessons_download_dialog'),
          width: 310.w,
          padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 16.h),
          decoration: BoxDecoration(
            color: AppColors.secondaryBackground,
            borderRadius: BorderRadius.circular(18.r),
            border: Border.all(color: AppColors.accentGold, width: 1.5),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    width: 34.h,
                    height: 34.h,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceDark,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.accentGold),
                    ),
                    child: Icon(
                      Icons.cloud_download_rounded,
                      size: 18.h,
                      color: AppColors.accentAmber,
                    ),
                  ),
                  const SBW10(),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CommonText(
                          AppStrings.lessonDownloadingTitle,
                          style: AppTextStyles.cardTitleBold,
                        ),
                        const SBH2(),
                        CommonText(
                          lesson.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.chipLabel,
                          color: AppColors.accentAmber,
                          fontWeight: FontWeight.w600,
                        ),
                      ],
                    ),
                  ),
                  CommonText(
                    '$percent${AppStrings.lessonDownloadPercentSuffix}',
                    style: AppTextStyles.statValue,
                    color: AppColors.accentGold,
                  ),
                ],
              ),
              const SBH10(),
              CommonText(
                AppStrings.lessonDownloadingSubtitle,
                style: AppTextStyles.bodySmall,
              ),
              const SBH10(),
              ClipRRect(
                borderRadius: BorderRadius.circular(6.r),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 7.h,
                  color: AppColors.accentGold,
                  backgroundColor: AppColors.surfaceElevated,
                ),
              ),
              const SBH10(),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  key: const Key('lessons_download_cancel_button'),
                  onPressed: onCancel,
                  child: CommonText(
                    AppStrings.cancelLabel,
                    style: AppTextStyles.buttonLabel,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
