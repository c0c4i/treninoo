import 'package:easy_refresh/easy_refresh.dart';
import 'package:treninoo/view/style/app_colors.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:treninoo/model/Solutions.dart';
import 'package:treninoo/model/TrainInfo.dart';
import 'package:treninoo/model/TrainSolution.dart';
import 'package:treninoo/view/components/solutions/solution_card.dart';
import 'package:treninoo/view/style/theme.dart';
import 'package:treninoo/view/style/typography.dart';

class SolutionsList extends StatelessWidget {
  SolutionsList({
    Key? key,
    required this.solutions,
    required this.trainInfos,
    required this.onLoadPreviousSolutions,
    required this.onLoadNextSolutions,
    this.header,
    this.badgeFirstBuyable = false,
  }) : super(key: key);

  /// Shown above the first solution (the buy-ticket banner).
  final Widget? header;

  /// "NUOVO" badge on the first solution that can be bought.
  final bool badgeFirstBuyable;

  final Solutions solutions;
  final Map<TrainSolution, TrainInfo> trainInfos;
  final Future<void> Function() onLoadPreviousSolutions;
  final Future<void> Function() onLoadNextSolutions;

  final EasyRefreshController _refreshController = EasyRefreshController(
    controlFinishLoad: true,
    controlFinishRefresh: true,
  );

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      child: RawScrollbar(
        thumbVisibility: true,
        trackVisibility: true,
        thickness: 4,
        interactive: true,
        thumbColor: context.colors.textMuted,
        radius: Radius.circular(kRadius * 2),
        padding: EdgeInsets.only(right: kPadding / 3),
        child: EasyRefresh(
          controller: _refreshController,
          header: ClassicHeader(
            safeArea: true,
            infiniteOffset: null,
            showMessage: false,
            textBuilder: (context, state, text) {
              return Text(
                "Soluzioni precedenti",
                style: Typo.bodyLight.copyWith(
                  color: state.mode == IndicatorMode.armed
                      ? context.colors.brandText
                      : context.colors.textSubtle,
                ),
              );
            },
            triggerWhenReach: false,
            maxOverOffset: 64,
            triggerOffset: 64,
            hapticFeedback: true,
            spacing: kPadding,
            pullIconBuilder: pullIconBuilder,
          ),
          footer: ClassicFooter(
            safeArea: true,
            infiniteOffset: null,
            showMessage: false,
            textBuilder: (context, state, text) {
              return Text(
                "Soluzioni successive",
                style: Typo.bodyLight.copyWith(
                  color: state.mode == IndicatorMode.armed
                      ? context.colors.brandText
                      : context.colors.textSubtle,
                ),
              );
            },
            triggerWhenReach: false,
            maxOverOffset: 64,
            triggerOffset: 64,
            hapticFeedback: true,
            spacing: kPadding,
            pullIconBuilder: pullIconBuilder,
          ),
          onLoad: () async {
            await onLoadNextSolutions();
            _refreshController.finishLoad();
          },
          onRefresh: () async {
            await onLoadPreviousSolutions();
            _refreshController.finishRefresh();
          },
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: kPadding),
            child: ListView.builder(
              itemCount: solutions.solutions.length + (header != null ? 1 : 0),
              itemBuilder: (context, index) {
                if (header != null) {
                  if (index == 0) return header!;
                  index--;
                }
                final solution = solutions.solutions[index];
                return SolutionCard(
                  solution: solution,
                  trainInfos: trainInfos,
                  isNew: badgeFirstBuyable && index == _firstBuyable,
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  int get _firstBuyable =>
      solutions.solutions.indexWhere((s) => s.saleable && s.buyUrl != null);

  Widget pullIconBuilder(
    BuildContext context,
    IndicatorState state,
    double animation,
  ) {
    if (state.mode == IndicatorMode.drag) {
      return Icon(
        Icons.keyboard_arrow_down_rounded,
        color: context.colors.textSubtle,
      );
    }

    if (state.mode == IndicatorMode.armed) {
      return Icon(
        Icons.keyboard_arrow_up_rounded,
        color: context.colors.brandText,
      );
    }

    if (state.mode == IndicatorMode.processing) {
      return CupertinoActivityIndicator(color: context.colors.textSubtle);
    }

    return Icon(
      Icons.check_rounded,
      color: context.colors.textSubtle,
    );
  }
}
