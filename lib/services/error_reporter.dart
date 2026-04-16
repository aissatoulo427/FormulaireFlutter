// ============================================================
//  error_reporter.dart — Reporting d'erreurs via Sentry (Feature 6)
// ============================================================
//
//  Initialisation dans main() :
//    await ErrorReporter.init(
//      dsn: dotenv.env['SENTRY_DSN'] ?? '',
//      appRunner: () async => runApp(const MyApp()),
//    );
//
//  Usage :
//    ErrorReporter.captureException(e, stackTrace);
//    ErrorReporter.captureMessage('sync failed', level: ErrorLevel.warning);
//
//  Si le DSN est vide, Sentry est désactivé et tout va en console.
// ============================================================

import 'package:flutter/foundation.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

/// Niveaux de sévérité indépendants de Sentry
/// (évite d'importer sentry_flutter partout dans l'app).
enum ErrorLevel { debug, info, warning, error, fatal }

class ErrorReporter {
  ErrorReporter._();

  /// Initialise Sentry et lance l'app.
  /// À appeler à la place de runApp() dans main().
  static Future<void> init({
    required String dsn,
    required Future<void> Function() appRunner,
  }) async {
    await SentryFlutter.init(
      (options) {
        options.dsn = dsn;
        options.environment = kReleaseMode ? 'production' : 'development';
        options.tracesSampleRate = kDebugMode ? 1.0 : 0.2;
        options.debug = false;
      },
      appRunner: appRunner,
    );
  }

  /// Capture une exception avec sa stack trace.
  ///
  /// [extras] : infos contextuelles (provider, action, etc.)
  static void captureException(
    Object exception,
    StackTrace? stackTrace, {
    Map<String, dynamic>? extras,
  }) {
    if (kDebugMode) {
      debugPrint('[ErrorReporter] ❌ $exception');
      if (extras != null) debugPrint('  context: $extras');
    }
    Sentry.captureException(
      exception,
      stackTrace: stackTrace,
      withScope: extras != null
          ? (scope) {
              scope.setContexts('details', extras.map(
                (k, v) => MapEntry(k, v?.toString() ?? 'null'),
              ));
            }
          : null,
    );
  }

  /// Capture un message de log avec niveau de sévérité.
  static void captureMessage(
    String message, {
    ErrorLevel level = ErrorLevel.info,
  }) {
    if (kDebugMode) debugPrint('[ErrorReporter] 📢 [$level] $message');
    Sentry.captureMessage(message, level: _toSentry(level));
  }

  static SentryLevel _toSentry(ErrorLevel level) {
    switch (level) {
      case ErrorLevel.debug:   return SentryLevel.debug;
      case ErrorLevel.info:    return SentryLevel.info;
      case ErrorLevel.warning: return SentryLevel.warning;
      case ErrorLevel.error:   return SentryLevel.error;
      case ErrorLevel.fatal:   return SentryLevel.fatal;
    }
  }
}
