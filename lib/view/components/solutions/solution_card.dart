import 'package:flutter/material.dart';
import 'package:treninoo/model/Solution.dart';
import 'package:treninoo/model/TrainInfo.dart';
import 'package:treninoo/model/TrainSolution.dart';
import 'package:treninoo/utils/core.dart';
import 'package:treninoo/view/components/solutions/buy_ticket_intro.dart';
import 'package:treninoo/view/components/solutions/solution_section.dart';
import 'package:treninoo/view/pages/buy_ticket_page.dart';
import 'package:treninoo/view/style/colors/grey.dart';
import 'package:treninoo/view/style/colors/success.dart';
import 'package:treninoo/view/style/theme.dart';
import 'package:treninoo/view/style/typography.dart';

class SolutionCard extends StatelessWidget {
  final Solution solution;
  final Map<TrainSolution, TrainInfo> trainInfos;

  /// Shows the "NUOVO" badge next to the price.
  final bool isNew;

  const SolutionCard({
    Key? key,
    required this.solution,
    required this.trainInfos,
    this.isNew = false,
  }) : super(key: key);

  String get totalDuration => durationToString(totalDurationDuration);

  String get totalDurationSemantics =>
      durationToStringSemantics(totalDurationDuration);

  Duration get totalDurationDuration {
    Duration totalDuration = Duration();

    for (TrainSolution train in solution.trains) {
      totalDuration += train.arrivalTime!.difference(train.departureTime!);
    }

    // Add time between trains
    for (int i = 0; i < solution.trains.length - 1; i++) {
      totalDuration += solution.trains[i + 1].departureTime!.difference(
        solution.trains[i].arrivalTime!,
      );
    }

    return totalDuration;
  }

  Widget price(BuildContext context) {
    final color = solution.saleable ? Success.dark : Grey.dark;
    final text = Text(
      "da € ${solution.price!.toStringAsFixed(2)}",
      style: Typo.subheaderHeavy.copyWith(color: color),
    );

    if (!solution.saleable || solution.buyUrl == null) {
      return ExcludeSemantics(child: text);
    }

    return Semantics(
      button: true,
      label: "Acquista biglietto da ${solution.price!.toStringAsFixed(2)} euro",
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(kRadius),
        onTap: () => Navigator.push(context, BuyTicketPage.route(solution)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isNew) ...[NewBadge(), SizedBox(width: kPadding / 2)],
            text,
            SizedBox(width: kPadding / 4),
            Icon(Icons.arrow_forward_rounded, size: 18, color: color),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: kPadding / 2, horizontal: 0),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(kRadius),
      ),
      child: OutlinedButton(
        onPressed: null,
        child: Column(
          children: [
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: solution.trains.length,
              itemBuilder: (context, index) {
                return Column(
                  children: [
                    if (index != 0) Divider(thickness: 1, height: 1),
                    SolutionSection(
                      trainSolution: solution.trains[index],
                      position: index,
                      size: solution.trains.length,
                      trainInfo: trainInfos[solution.trains[index]],
                    ),
                  ],
                );
              },
            ),
            Divider(thickness: 1, height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(
                vertical: kPadding,
                horizontal: kPadding,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Semantics(
                    label: "Totale viaggio $totalDurationSemantics.",
                    excludeSemantics: true,
                    child: Row(
                      children: [
                        Icon(
                          Icons.access_time_rounded,
                          size: 18,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                        SizedBox(width: kPadding / 2),
                        Text(
                          totalDuration,
                          style: Typo.subheaderHeavy.copyWith(
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Spacer(),
                  if (solution.price != null) price(context),
                ],
              ),
            ),
          ],
        ),
        style: OutlinedButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(kRadius),
          ),
          padding: EdgeInsets.zero,
        ),
      ),
    );
  }
}
