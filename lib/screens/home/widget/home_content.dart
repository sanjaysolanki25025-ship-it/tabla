import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import '../../../common/constants/app_strings.dart';
import '../../../common/localization/app_localization.dart';
import '../../../common/widgets/common_image.dart';
import '../bloc/home_bloc.dart';
import '../model/tabla_instrument.dart';
import 'asset_alpha_hit_tester.dart';
import 'effect_pad_widget.dart';
import 'home_top_bar.dart';
import 'tabla_drum_widget.dart';

class HomeContent extends StatefulWidget {
  const HomeContent({super.key});

  @override
  State<HomeContent> createState() => _HomeContentState();
}

class _HomeContentState extends State<HomeContent> {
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
    context.read<HomeBloc>().add(TriggerSoundZoneEvent(zone));
  }

  @override
  Widget build(BuildContext context) {
    AppLocalization.watch(context);

    return Column(
      children: [
        const HomeTopBar(),
        Expanded(
          child: Directionality(
            textDirection: TextDirection.ltr,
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

                      return Listener(
                        key: const Key('tabla_playfield_listener'),
                        behavior: HitTestBehavior.opaque,
                        onPointerDown: (event) =>
                            _handlePointerDown(event, layout),
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            for (final pad in TablaSoundZone.pads)
                              if (layout.padRects[pad.padSlot] case final rect?)
                                Positioned.fromRect(
                                  rect: rect,
                                  child: BlocBuilder<HomeBloc, HomeState>(
                                    buildWhen: (previous, current) =>
                                        previous.padHitCount(pad.padSlot!) !=
                                            current.padHitCount(pad.padSlot!) ||
                                        previous.pressSensitivity !=
                                            current.pressSensitivity,
                                    builder: (context, state) {
                                      return EffectPadWidget(
                                        key: Key('tabla_pad_${pad.name}'),
                                        zone: pad,
                                        width: rect.width,
                                        height: rect.height,
                                        hitCount: state.padHitCount(
                                          pad.padSlot!,
                                        ),
                                        pressSensitivity:
                                            state.pressSensitivity,
                                      );
                                    },
                                  ),
                                ),
                            Positioned.fromRect(
                              rect: layout.leftDrumRect,
                              child: BlocBuilder<HomeBloc, HomeState>(
                                buildWhen: (previous, current) =>
                                    previous.leftDrumHitCount !=
                                        current.leftDrumHitCount ||
                                    previous.pressSensitivity !=
                                        current.pressSensitivity,
                                builder: (context, state) {
                                  return TablaDrumWidget(
                                    key: const Key('tabla_drum_left'),
                                    side: TablaDrumSide.left,
                                    size: layout.drumSize,
                                    hitCount: state.leftDrumHitCount,
                                    pressSensitivity: state.pressSensitivity,
                                  );
                                },
                              ),
                            ),
                            Positioned.fromRect(
                              rect: layout.rightDrumRect,
                              child: BlocBuilder<HomeBloc, HomeState>(
                                buildWhen: (previous, current) =>
                                    previous.rightDrumHitCount !=
                                        current.rightDrumHitCount ||
                                    previous.pressSensitivity !=
                                        current.pressSensitivity,
                                builder: (context, state) {
                                  return TablaDrumWidget(
                                    key: const Key('tabla_drum_right'),
                                    side: TablaDrumSide.right,
                                    size: layout.drumSize,
                                    hitCount: state.rightDrumHitCount,
                                    pressSensitivity: state.pressSensitivity,
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
