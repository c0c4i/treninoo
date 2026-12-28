import 'package:flutter/material.dart';
import 'package:treninoo/view/style/theme.dart';
import 'package:treninoo/view/style/app_colors.dart';
import 'package:timelines_plus/timelines_plus.dart';
import 'package:treninoo/model/Stop.dart';
import 'package:treninoo/view/components/train_status/train_status_stop_row.dart';

class TrainStatusStopList extends StatefulWidget {
  const TrainStatusStopList({
    Key? key,
    this.stops,
    this.currentStop,
    required this.delay,
    this.isDeparted = false,
    this.bottomPadding = 0,
  }) : super(key: key);

  final List<Stop>? stops;
  final String? currentStop;
  final int delay;
  final bool isDeparted;

  /// Room to scroll the last stop above something floating over the list.
  final double bottomPadding;

  @override
  State<TrainStatusStopList> createState() => _TrainStatusStopListState();
}

class _TrainStatusStopListState extends State<TrainStatusStopList> {
  @override
  Widget build(BuildContext context) {
    return Timeline.tileBuilder(
      padding: EdgeInsets.only(bottom: widget.bottomPadding),
      theme: TimelineThemeData(
        nodePosition: 0,
        nodeItemOverlap: true,
        connectorTheme: ConnectorThemeData(
          thickness: 14,
        ),
      ),
      builder: TimelineTileBuilder.connected(
        indicatorBuilder: (context, index) {
          bool confirmed = widget.stops![index].isAtLeastArrived;
          return DotIndicator(
            size: 14,
            color: confirmed ? Colors.white : context.colors.stopPending,
            border: Border.all(
              color: confirmed ? kPrimaryColor : context.colors.track,
              width: 2.5,
            ),
          );
        },
        connectorBuilder: (context, index, connectorType) {
          Color color = context.colors.track;

          if (index > widget.stops!.length - 1) {
            return SolidLineConnector(color: context.colors.track);
          }

          bool confirmed = widget.stops![index + 1].isAtLeastArrived;
          if (confirmed) color = kPrimaryColor;

          return SolidLineConnector(
            color: color,
          );
        },
        contentsBuilder: (context, index) {
          return TrainStatusStopRow(
            stop: widget.stops![index],
            current:
                widget.stops![index].station.stationName == widget.currentStop,
            delay: widget.delay,
            // predicted: context.watch<PredictedArrivalCubit>().state,
            predicted: true,
            isDeparted: widget.isDeparted,
          );
        },
        itemCount: widget.stops!.length,
      ),
    );
  }
}
