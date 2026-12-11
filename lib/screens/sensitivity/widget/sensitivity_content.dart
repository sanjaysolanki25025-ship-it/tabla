import 'dart:math' as math;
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
import '../../home/model/tabla_instrument.dart';
import '../../home/widget/asset_alpha_hit_tester.dart';
import '../../home/widget/tabla_drum_widget.dart';
import '../bloc/sensitivity_bloc.dart';

class SensitivityContent extends StatefulWidget {
  const SensitivityContent({super.key});

  @override
  State<SensitivityContent> createState() => _SensitivityContentState();
}

class _SensitivityContentState extends State<SensitivityContent> {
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

  void _handleTestPointerDown(
    PointerDownEvent event,
    Rect drumRect,
  ) {
    final zone = _hitTester.hitTestDrum(
      event.localPosition,
      drumRect,
      TablaDrumSide.right,
    );
    if (zone == null) return;
    context.read<SensitivityBloc>().add(TestTablaTapEvent(zone));
  }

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
            const _SensitivityHeaderBar(),
            Expanded(
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 16.w,
                    vertical: 12.h,
                  ),
                  child: BlocBuilder<SensitivityBloc, SensitivityState>(
                    builder: (context, state) {
                      if (state.status == SensitivityStatus.loading) {
                        return const Center(
                          child: CircularProgressIndicator(
                            color: AppColors.accentGold,
                          ),
                        );
                      }

                      return Row(
                        children: [
                          Expanded(
                            flex: 11,
                            child: _SensitivityOptionPanel(state: state),
                          ),
                          const SBW15(),
                          Expanded(
                            flex: 9,
                            child: _InstantTestPanel(
                              state: state,
                              onDrumPointerDown: _handleTestPointerDown,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SensitivityHeaderBar extends StatelessWidget {
  const _SensitivityHeaderBar();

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
                          key: const Key('sensitivity_back_button'),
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
                        Icons.touch_app_rounded,
                        color: AppColors.accentGold,
                        size: 18.h,
                      ),
                      const SBW10(),
                      ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: 230.w),
                        child: CommonText(
                          AppStrings.tablaSensitivityTitle,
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
                    key: const ValueKey(NativeAdSlot.sensitivityTop),
                    slot: NativeAdSlot.sensitivityTop,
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

class _SensitivityOptionPanel extends StatelessWidget {
  const _SensitivityOptionPanel({required this.state});

  final SensitivityState state;

  static List<({String label, double value})> get _presets => [
    (label: AppStrings.sensitivitySoft, value: 0.30),
    (label: AppStrings.sensitivityNormal, value: 0.50),
    (label: AppStrings.sensitivityPunchy, value: 0.75),
    (label: AppStrings.sensitivityMax, value: 1.00),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      height: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
      decoration: BoxDecoration(
        color: AppColors.secondaryBackground,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 30.h,
                  height: 30.h,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceDark,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.borderSubtle),
                  ),
                  child: Icon(
                    Icons.tune_rounded,
                    color: AppColors.accentGold,
                    size: 16.h,
                  ),
                ),
                const SBW10(),
                Expanded(
                  child: CommonText(
                    AppStrings.tablaSensitivityTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.cardTitle,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SBW10(),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 4.h,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceDark,
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(color: AppColors.accentGold),
                  ),
                  child: CommonText(
                    '${state.sensitivityPercent}% • ${state.sensitivityLevelLabel}',
                    style: AppTextStyles.badgeLabel,
                  ),
                ),
              ],
            ),
            const SBH7(),
            CommonText(
              AppStrings.tablaSensitivitySubtitle,
              style: AppTextStyles.cardSubtitle,
            ),
            const SBH5(),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: AppColors.accentGold,
                inactiveTrackColor: AppColors.surfaceElevated,
                thumbColor: AppColors.accentAmber,
                overlayColor: AppColors.borderSubtle,
                valueIndicatorColor: AppColors.surfaceDark,
                trackHeight: 5.h,
                overlayShape: RoundSliderOverlayShape(overlayRadius: 14.r),
              ),
              child: Slider(
                key: const Key('sensitivity_slider'),
                value: state.sensitivity,
                min: 0.2,
                max: 1.0,
                divisions: 16,
                onChanged: (value) {
                  context.read<SensitivityBloc>().add(
                    ChangeSensitivityEvent(value),
                  );
                },
              ),
            ),
            const SBH5(),
            Wrap(
              spacing: 8.w,
              runSpacing: 6.h,
              children: [
                for (final preset in _presets)
                  _PresetChip(
                    key: Key(
                      'sensitivity_preset_${(preset.value * 100).round()}',
                    ),
                    label: preset.label,
                    isSelected:
                        (state.sensitivity - preset.value).abs() < 0.03,
                    onTap: () {
                      context.read<SensitivityBloc>().add(
                        ChangeSensitivityEvent(preset.value),
                      );
                    },
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PresetChip extends StatelessWidget {
  const _PresetChip({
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
      borderRadius: BorderRadius.circular(14.r),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.surfaceElevated : AppColors.surfaceDark,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(
            color: isSelected ? AppColors.accentGold : AppColors.borderSubtle,
          ),
        ),
        child: CommonText(
          label,
          style: AppTextStyles.bodySmall,
          color: isSelected ? AppColors.accentAmber : AppColors.textSecondary,
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
    );
  }
}

class _InstantTestPanel extends StatelessWidget {
  const _InstantTestPanel({
    required this.state,
    required this.onDrumPointerDown,
  });

  final SensitivityState state;
  final void Function(PointerDownEvent event, Rect drumRect) onDrumPointerDown;

  @override
  Widget build(BuildContext context) {
    final lastZone = state.lastTestedZone;

    return Container(
      height: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: AppColors.secondaryBackground,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(
                Icons.music_note_rounded,
                color: AppColors.accentGold,
                size: 16.h,
              ),
              const SBW5(),
              Expanded(
                child: CommonText(
                  AppStrings.instantTestTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.cardTitle,
                  fontWeight: FontWeight.w700,
                ),
              ),
              CommonText(
                '${state.sensitivityPercent}%',
                style: AppTextStyles.statValue,
              ),
            ],
          ),
          const SBH5(),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final drumSize = math.min(
                  constraints.maxWidth,
                  constraints.maxHeight,
                );
                final drumRect = Rect.fromCenter(
                  center: Offset(
                    constraints.maxWidth / 2,
                    constraints.maxHeight / 2,
                  ),
                  width: drumSize,
                  height: drumSize,
                );

                return Listener(
                  key: const Key('sensitivity_test_tabla_listener'),
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: (event) =>
                      onDrumPointerDown(event, drumRect),
                  child: Stack(
                    children: [
                      Positioned.fromRect(
                        rect: drumRect,
                        child: TablaDrumWidget(
                          key: const Key('sensitivity_test_tabla_drum'),
                          side: TablaDrumSide.right,
                          size: drumSize,
                          hitCount: state.testHitCount,
                          pressSensitivity: state.sensitivity,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SBH5(),
          CommonText(
            lastZone != null
                ? lastZone.semanticLabel
                : AppStrings.instantTestHint,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.cardSubtitle,
            color: lastZone != null
                ? AppColors.accentAmber
                : AppColors.textSecondary,
            fontWeight: lastZone != null ? FontWeight.w600 : FontWeight.w400,
          ),
        ],
      ),
    );
  }
}
