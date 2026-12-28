import 'package:flutter/material.dart';
import 'package:treninoo/view/style/app_colors.dart';
import 'package:treninoo/model/TrainInfo.dart';
import 'package:treninoo/utils/core.dart';
import 'package:treninoo/view/components/solutions/delay_chip.dart';
import 'package:treninoo/view/style/typography.dart';

class SolutionSectionHeader extends StatelessWidget {
  final String? trainType;
  final String? trainCode;
  final DateTime? departureTime;
  final DateTime? arrivalTime;
  final TrainInfo? trainInfo;

  const SolutionSectionHeader({
    Key? key,
    this.trainType,
    this.trainCode,
    this.departureTime,
    this.arrivalTime,
    this.trainInfo,
  }) : super(key: key);

  get title {
    if (trainType == "UB") return "Bus";
    return "$trainType" + (trainCode != null ? " $trainCode" : "");
  }

  bool get showDelay {
    if (trainInfo == null) return false;
    if (trainInfo!.isSuppressed) return true;
    return trainInfo!.isDeparted && trainInfo!.delay != null;
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Row(
            children: [
              _SolutionHeaderTitle(
                title: title,
                trainType: trainType,
              ),
              if (showDelay)
                DelayChip(
                  delay: trainInfo!.delay!,
                  isCancelled: trainInfo!.isSuppressed,
                ),
            ],
          ),
        ),
        Semantics(
          label:
              ", durata viaggio ${travelTimeSemantics(departureTime!, arrivalTime!)}.",
          excludeSemantics: true,
          child: Text(
            travelTime(departureTime!, arrivalTime!),
            style: Typo.subheaderHeavy.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}

class _SolutionHeaderTitle extends StatefulWidget {
  const _SolutionHeaderTitle({
    required this.title,
    this.trainType,
  });

  final dynamic title;
  final String? trainType;

  @override
  State<_SolutionHeaderTitle> createState() => _SolutionHeaderTitleState();
}

class _SolutionHeaderTitleState extends State<_SolutionHeaderTitle> {
  Color get trainTypeColor {
    switch (widget.trainType) {
      case 'RE':
      case 'RV':
        return context.colors.trainGreen;
      case 'EC':
      case 'IC':
        return context.colors.trainBlue;
      case 'FR':
        return context.colors.brandText;
      default:
        return Theme.of(context).colorScheme.onSurface;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Text(
      widget.title,
      style: Typo.subheaderHeavy.copyWith(
        color: trainTypeColor,
      ),
    );
  }
}
