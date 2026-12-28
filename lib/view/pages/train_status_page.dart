import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:treninoo/bloc/train_status/trainstatus.dart';
import 'package:treninoo/model/SavedTrain.dart';

import 'package:treninoo/model/TrainInfo.dart';
import 'package:treninoo/utils/accessibility/changes_announcer.dart';
import 'package:treninoo/view/components/train_status/train_orientation_card.dart';
import 'package:treninoo/view/components/train_status/train_status_appbar.dart';
import 'package:treninoo/view/components/train_status/train_status_details.dart';
import 'package:treninoo/view/components/train_status/train_status_info_alert.dart';
import 'package:treninoo/view/components/train_status/train_status_not_found.dart';
import 'package:treninoo/view/components/train_status/train_status_stale_bar.dart';
import 'package:treninoo/view/components/train_status/train_status_stop_list.dart';
import 'package:treninoo/view/components/train_status/train_status_stops_header.dart';
import 'package:treninoo/view/components/train_status/train_status_suppressed.dart';
import 'package:treninoo/view/components/train_status/train_status_warning.dart';
import 'package:treninoo/view/style/theme.dart';

class TrainStatusPage extends StatefulWidget {
  final SavedTrain savedTrain;

  TrainStatusPage({Key? key, required this.savedTrain}) : super(key: key);

  @override
  _TrainStatusPageState createState() => _TrainStatusPageState();
}

class _TrainStatusPageState extends State<TrainStatusPage> {
  _TrainStatusPageState() : super();

  TrainInfo? trainInfo;

  Timer? timer;

  /// When [trainInfo] arrived.
  TimeOfDay? _updatedAt;

  // Failures since the last good answer, and the latest reason.
  int _failures = 0;
  TrainStatusFailure? _failure;

  /// The user asked for this refresh: a failure is shown right away.
  bool _manual = false;

  /// A single automatic refresh can fail without a word, the next one is 10
  /// seconds away.
  bool _stale = false;

  @override
  void initState() {
    timer = Timer.periodic(Duration(seconds: 10), (_) => _request());
    super.initState();
  }

  void _request() => context
      .read<TrainStatusBloc>()
      .add(TrainStatusRequest(savedTrain: widget.savedTrain));

  void _retry() {
    setState(() => _manual = true);
    _request();
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: BlocListener<TrainStatusBloc, TrainStatusState>(
          listener: (context, state) {
            if (state is TrainStatusSuccess) {
              setState(() {
                _updatedAt = TimeOfDay.now();
                _failures = 0;
                _failure = null;
                _manual = false;
                _stale = false;

                if (trainInfo == null) {
                  trainInfo = state.trainInfo;
                  return;
                }

                AccessibilityChangesAnnouncer.announceChanges(
                  context,
                  trainInfo!,
                  state.trainInfo,
                );

                trainInfo = state.trainInfo;
              });
            }
            if (state is TrainStatusFailed) {
              setState(() {
                _failures++;
                _failure = state.failure;
                _stale = _stale || _manual || _failures >= 2;
                _manual = false;
              });
            }
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: kPadding),
            child: Column(
              children: <Widget>[
                TrainAppBar(savedTrain: widget.savedTrain),
                SizedBox(height: 8),
                Expanded(
                  child: BlocBuilder<TrainStatusBloc, TrainStatusState>(
                    builder: (context, state) {
                      if (state is TrainStatusInitial) {
                        _request();
                      }
                      if (trainInfo != null)
                        return Column(
                          children: [
                            TrainInfoDetails(
                              trainInfo: trainInfo!,
                            ),
                            SizedBox(height: kPadding),
                            if (trainInfo!.isCached)
                              TrainStatusInfoAlert(
                                text:
                                    "Questo treno non ha ancora informazioni in tempo reale",
                              ),
                            if (trainInfo!.haveWarning)
                              TrainStatusWarning(warning: trainInfo!.warning!),
                            if (trainInfo!.isSuppressed)
                              TrainStatusSuppressed(),
                            if (trainInfo!.orientation != null)
                              TrainOrientationCard(
                                orientation: trainInfo!.orientation!,
                              ),
                            Semantics(
                              excludeSemantics: true,
                              child: TrainInfoStopsHeader(),
                            ),
                            SizedBox(height: 8),
                            Expanded(
                              child: Stack(
                                children: [
                                  RefreshIndicator(
                                    onRefresh: () async {
                                      _retry();

                                      await context
                                          .read<TrainStatusBloc>()
                                          .stream
                                          .firstWhere(
                                            (e) => e is! TrainStatusLoading,
                                            orElse: () => TrainStatusInitial(),
                                          );
                                    },
                                    child: TrainStatusStopList(
                                      stops: trainInfo?.stops,
                                      currentStop:
                                          trainInfo?.lastPositionRegister,
                                      delay: trainInfo!.delay!,
                                      isDeparted: trainInfo!.isDeparted,
                                      bottomPadding: _stale
                                          ? TrainStatusStaleBar.spaceOf(context)
                                          : 0,
                                    ),
                                  ),
                                  if (_stale)
                                    Positioned(
                                      left: 0,
                                      right: 0,
                                      bottom: 8,
                                      child: TrainStatusStaleBar(
                                        offline: _failure ==
                                            TrainStatusFailure.offline,
                                        updatedAt: _updatedAt!,
                                        retrying: _manual,
                                        onRetry: _retry,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            // PredictedArrivalAlert(
                            //   onActivate: () {
                            //     context
                            //         .read<PredictedArrivalCubit>()
                            //         .setValue(true);
                            //     setState(
                            //       () {},
                            //     );
                            //   },
                            // ),
                          ],
                        );

                      // Automatic refreshes keep the error page as it is.
                      if (_failure == null || _manual)
                        return Container(
                          height: MediaQuery.of(context).size.height * 0.7,
                          child: Center(
                            child: CircularProgressIndicator(),
                          ),
                        );

                      return TrainStatusNotFound(
                        failure: _failure!,
                        onRetry: _retry,
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
