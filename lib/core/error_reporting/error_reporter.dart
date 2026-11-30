/// The app's single seam for reporting errors.
///
/// Every error the app wants to report goes through here, so switching the
/// backing service (e.g. to Sentry) touches only the implementations. Each
/// flavor's entry point picks one: `prod` reports to Crashlytics, `dev` logs
/// to the console.
abstract interface class ErrorReporter {
  /// Reports [error] with its [stackTrace]. Pass [fatal] when the error
  /// wasn't handled and may have left the app in a broken state.
  Future<void> recordError(
    Object error,
    StackTrace? stackTrace, {
    bool fatal = false,
  });
}
