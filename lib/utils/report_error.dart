import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

/// Records an error the user only sees as a plain, friendly message, so the
/// technical details still reach Crashlytics instead of the screen.
void reportError(Object error, [StackTrace? stack]) {
  debugPrint('Handled error: $error');
  if (kDebugMode) return;
  try {
    FirebaseCrashlytics.instance.recordError(error, stack, fatal: false);
  } catch (_) {}
}
