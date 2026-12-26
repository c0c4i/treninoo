import 'package:firebase_analytics/firebase_analytics.dart';

/// Logs a product event to Firebase Analytics. Event names and simple flags
/// only: never URLs, usernames, passwords or anything the user typed.
void logEvent(String name, [Map<String, Object>? parameters]) {
  // A failed log must never turn into a crash report.
  FirebaseAnalytics.instance
      .logEvent(name: name, parameters: parameters)
      .catchError((Object _) {});
}
