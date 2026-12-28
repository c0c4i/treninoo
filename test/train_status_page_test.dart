import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:treninoo/bloc/favourite/favourite_bloc.dart';
import 'package:treninoo/bloc/favourites/favourites.dart';
import 'package:treninoo/bloc/train_status/trainstatus.dart';
import 'package:treninoo/exceptions/no_station.dart';
import 'package:treninoo/model/SavedTrain.dart';
import 'package:treninoo/model/Station.dart';
import 'package:treninoo/model/Stop.dart';
import 'package:treninoo/model/TrainInfo.dart';
import 'package:treninoo/repository/saved_train.dart';
import 'package:treninoo/repository/train.dart';
import 'package:treninoo/view/components/train_status/train_status_stale_bar.dart';
import 'package:treninoo/view/pages/train_status_page.dart';
import 'package:treninoo/view/style/theme.dart';

final _options = RequestOptions();
final _offline = DioException(requestOptions: _options);
// No message, so the bloc doesn't report it to Crashlytics.
final _server = DioException(
  requestOptions: _options,
  type: DioExceptionType.badResponse,
  response: Response(requestOptions: _options, statusCode: 502),
);

final _train = TrainInfo(
  trainType: 'REG',
  trainCode: '1',
  isDeparted: false,
  delay: 0,
  departureStation: Station(stationName: 'S0', stationCode: '0'),
  arrivalStationName: 'S19',
  departureTime: '10:00',
  stops: [
    for (var i = 0; i < 20; i++)
      Stop(station: Station(stationName: 'S$i', stationCode: '$i')),
  ],
);

class _Trains implements TrainRepository {
  Object? error;

  @override
  Future<TrainInfo> getTrainStatus(SavedTrain savedTrain) async {
    await Future.delayed(const Duration(milliseconds: 100));
    if (error != null) throw error!;
    return _train;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Saved implements SavedTrainRepository {
  @override
  bool isFavourite(SavedTrain savedTrain) => false;
  @override
  List<SavedTrain> getFavourites() => [];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  final bar = find.byType(TrainStatusStaleBar);
  const poll = Duration(seconds: 10);
  const answer = Duration(milliseconds: 200);

  Future<_Trains> open(WidgetTester tester, {Object? error}) async {
    final trains = _Trains()..error = error;
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => TrainStatusBloc(trains)),
          BlocProvider(create: (_) => FavouriteBloc(_Saved())),
          BlocProvider(create: (_) => FavouritesBloc(_Saved())),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: TrainStatusPage(savedTrain: SavedTrain(trainCode: '1')),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    return trains;
  }

  Future<void> refresh(WidgetTester tester) async {
    await tester.pump(poll);
    await tester.pump(answer);
    await tester.pump();
  }

  testWidgets('keeps the last status, bar after two failures', (tester) async {
    final trains = await open(tester);
    expect(find.text('S0'), findsOneWidget);

    trains.error = _offline;
    await refresh(tester);
    expect(find.text('S0'), findsOneWidget);
    expect(bar, findsNothing);

    await refresh(tester);
    expect(find.text('S0'), findsOneWidget);
    expect(find.text('Connessione assente'), findsOneWidget);

    // The last stop scrolls fully above the bar.
    await tester.drag(find.text('S3'), const Offset(0, -5000));
    await tester.pump(const Duration(seconds: 1));
    expect(
      tester.getRect(find.text('S19')).bottom,
      lessThan(tester.getRect(bar).top),
    );

    trains.error = null;
    await refresh(tester);
    expect(bar, findsNothing);
  });

  testWidgets('Riprova spins, then the bar goes away', (tester) async {
    final trains = await open(tester);
    trains.error = _server;
    await refresh(tester);
    await refresh(tester);
    expect(find.text('Aggiornamento non riuscito'), findsOneWidget);

    trains.error = null;
    await tester.tap(find.text('Riprova'));
    await tester.pump();
    expect(find.text('Riprova'), findsNothing);
    expect(bar, findsOneWidget);
    await tester.pump(answer);
    await tester.pump();
    expect(bar, findsNothing);
  });

  testWidgets('pull to refresh shows the bar at the first failure',
      (tester) async {
    final trains = await open(tester);
    trains.error = _offline;
    await tester.fling(find.text('S2'), const Offset(0, 400), 1000);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.text('S0'), findsOneWidget);
    expect(bar, findsOneWidget);
  });

  testWidgets('without a status the page says why', (tester) async {
    final trains = await open(tester, error: _offline);
    expect(find.text('Connessione assente'), findsOneWidget);
    trains.error = NoStationsException();
    await refresh(tester);
    expect(find.text('Treno non trovato'), findsOneWidget);
    trains.error = null;
    await refresh(tester);
    expect(find.text('S0'), findsOneWidget);
  });
}
