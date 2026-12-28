import 'package:flutter/material.dart';
import 'package:treninoo/view/style/app_colors.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:treninoo/model/SavedTrain.dart';
import 'package:treninoo/model/StationTrain.dart';
import 'package:treninoo/view/components/canceled_overlay.dart';
import 'package:treninoo/view/components/rail_chip.dart';
import 'package:treninoo/view/components/solutions/delay_chip.dart';
import 'package:treninoo/view/components/solutions/not_departed_chip.dart';
import 'package:treninoo/view/style/colors/warning.dart';
import 'package:treninoo/view/style/theme.dart';
import 'package:treninoo/view/style/typography.dart';

import '../../bloc/exist/exist.dart';

class StationTrainCard extends StatelessWidget {
  final StationTrain stationTrain;
  final bool isDeparture;

  const StationTrainCard({
    Key? key,
    required this.stationTrain,
    required this.isDeparture,
  }) : super(key: key);

  String semanticsLabel(context) {
    String label = stationTrain.category! + " " + stationTrain.trainCode;
    if (stationTrain.isSuppressed) return label + " è stato soppresso.";

    label += isDeparture ? " in partenza" : " in arrivo";
    label += " alle " + stationTrain.time!.format(context);
    label += isDeparture ? " in direzione " : " da ";
    label += stationTrain.name!;
    label += haveDelay
        ? " con ritardo di " + stationTrain.delay.toString() + " minuti"
        : " in orario";

    if (haveRail) {
      label += " al binario ";
      label += (stationTrain.actualRail == null ? "provvisorio" : "");
      label +=
          (stationTrain.actualRail ?? stationTrain.plannedRail ?? "") + ".";
    } else {
      label += ", senza binario assegnato.";
    }

    return label;
  }

  get haveDelay => stationTrain.delay != 0 && stationTrain.delay != null;

  get haveRail =>
      stationTrain.actualRail != null || stationTrain.plannedRail != null;

  String get title => stationTrain.category! + " " + stationTrain.trainCode;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticsLabel(context),
      excludeSemantics: true,
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(kRadius),
        ),
        clipBehavior: Clip.hardEdge,
        child: CustomPaint(
          painter: stationTrain.isSuppressed
              ? CanceledOverlayPainter(
                  isDarkMode: AppTheme.isDarkMode(context),
                )
              : null,
          child: OutlinedButton(
            onPressed: () {
              context.read<ExistBloc>().add(
                    ExistRequest(
                      savedTrain: SavedTrain.fromStationTrain(stationTrain),
                    ),
                  );
            },
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Text(
                            title,
                            style: Typo.subheaderHeavy.copyWith(
                              color: context.colors.brandText,
                            ),
                          ),
                          if (!stationTrain.hasDelay)
                            NotDepartedChip()
                          else if (stationTrain.delay != null)
                            DelayChip(
                              delay: stationTrain.delay!,
                              isCancelled: stationTrain.isSuppressed,
                            ),
                        ],
                      ),
                    ),
                    if (stationTrain.warning != null) ...[
                      Icon(
                        Icons.warning_amber_rounded,
                        color: Warning.normal,
                      ),
                      SizedBox(width: kPadding / 2),
                    ],
                    Text(
                      stationTrain.time!.format(context),
                      style: Typo.subheaderHeavy.copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: kPadding),
                Row(
                  children: [
                    Expanded(
                      child: TextWithIcon(
                        icon: isDeparture
                            ? Icons.sports_score
                            : Icons.location_on_outlined,
                        label: stationTrain.name,
                      ),
                    ),
                    RailChip(
                      rail: stationTrain.actualRail ?? stationTrain.plannedRail,
                      confirmed: stationTrain.actualRail != null,
                    ),
                  ],
                ),
              ],
            ),
            style: OutlinedButton.styleFrom(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(kRadius),
              ),
              padding: EdgeInsets.all(kPadding),
            ),
          ),
        ),
      ),
    );
  }
}

class TextWithIcon extends StatelessWidget {
  const TextWithIcon({
    Key? key,
    required this.icon,
    required this.label,
  }) : super(key: key);

  final IconData icon;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          icon,
          color: Theme.of(context).colorScheme.onSurface,
        ),
        SizedBox(width: 8),
        Expanded(
          child: Text(
            label!,
            style: Typo.subheaderHeavy.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}
