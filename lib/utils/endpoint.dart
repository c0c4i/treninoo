// Production unless overridden at build time:
//   test API:      flutter run --dart-define=API_PREFIX=/test
//   local backend: flutter run --dart-define=API_URL=http://localhost:3333 --dart-define=API_PREFIX=
const String BASE_URL =
    String.fromEnvironment('API_URL', defaultValue: 'https://api.treninoo.it');
const String prefix = String.fromEnvironment('API_PREFIX', defaultValue: '/v1');

class Endpoint {
  static const String AUTOCOMPLETE_VIAGGIOTRENO = '$prefix/autocomplete/';
  static const String AUTOCOMPLETE_LEFRECCE = '$prefix/lefrecce/autocomplete/';
  static const String FOLLOWTRAIN_STATIONS = '$prefix/followtrain';
  static const String FEEDBACK = '$prefix/feedback';
  static const String DEPARTURE_STATION = '$prefix/departurestation';
  static const String SOLUTIONS_LEFRECCE = '$prefix/lefrecce/solutions';
  static const String STATION_DETAILS_VIAGGIOTRENO = '$prefix/stations';
  static const String STATION_DETAILS_LEFRECCE = '$prefix/lefrecce/stations';
  static const String TRAIN_INFO_VIAGGIOTRENO = '$prefix/details';
  static const String TRAIN_STATUS_ITALO = '$prefix/italo';
  static const String NEWS = '$prefix/news';
}
