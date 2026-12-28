import 'package:treninoo/model/TrainInfo.dart';
import 'package:equatable/equatable.dart';

abstract class TrainStatusState extends Equatable {
  @override
  List<Object> get props => [];
}

class TrainStatusInitial extends TrainStatusState {}

class TrainStatusLoading extends TrainStatusState {}

class TrainStatusSuccess extends TrainStatusState {
  final TrainInfo trainInfo;

  TrainStatusSuccess({required this.trainInfo});

  @override
  List<Object> get props => [trainInfo];
}

enum TrainStatusFailure {
  notFound,

  /// The request never got an answer: usually no connection.
  offline,

  /// The server answered with an error, or with something unreadable.
  server,
}

class TrainStatusFailed extends TrainStatusState {
  final TrainStatusFailure failure;

  TrainStatusFailed(this.failure);

  @override
  List<Object> get props => [failure];
}
