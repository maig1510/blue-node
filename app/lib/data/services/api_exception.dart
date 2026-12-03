/// What went wrong with a request, in terms the app can act on and explain.
///
/// The UI turns it into text (`ui/core/api_error_text.dart`), in the user's
/// language; this layer only says which case it is.
enum ApiErrorKind {
  /// The request never reached the server: no WiFi, wrong address, backend
  /// down.
  unreachable,

  /// The server answered, but not in the shape the app expects: invalid
  /// JSON, a missing or mistyped field. Usually an app and a backend out of
  /// step.
  badResponse,

  /// 404.
  notFound,

  /// 409: a uniqueness rule said no.
  conflict,

  /// 422: validation refused one of the values.
  invalidValue,

  /// 5xx.
  server,

  /// Any other error status.
  rejected,
}

/// A request the API refused, could not be made at all, or answered with
/// something the app cannot read.
///
/// Carries no text meant for a person: the server explains itself in English
/// and in its own terms ("tank 1 already has a sensor"), and that goes to
/// [detail], for the log. What the user sees is the app's own wording for
/// [kind].
class ApiException implements Exception {
  const ApiException(this.kind, {this.statusCode, this.baseUrl, this.detail});

  /// The server answered with an error status.
  factory ApiException.status(int statusCode, {String? detail}) => ApiException(
    _kindFor(statusCode),
    statusCode: statusCode,
    detail: detail,
  );

  /// The request never reached [baseUrl]. The address is kept because it is
  /// worth showing - a wrong address is the usual cause.
  const ApiException.unreachable(String this.baseUrl, {this.detail})
    : kind = ApiErrorKind.unreachable,
      statusCode = null;

  /// The server answered, but the app cannot read the answer.
  const ApiException.badResponse({this.detail})
    : kind = ApiErrorKind.badResponse,
      statusCode = null,
      baseUrl = null;

  final ApiErrorKind kind;

  /// Null when there was no HTTP status to speak of (unreachable, unreadable).
  final int? statusCode;

  /// The server that could not be reached; set for [ApiErrorKind.unreachable].
  final String? baseUrl;

  /// The server's or the platform's own explanation; for the log only.
  final String? detail;

  /// True when the server says the thing is simply not there. Callers use this
  /// to tell an empty state apart from a failure - most importantly on
  /// /tanks/{id}/level, where 404 means "no sensor yet", not "something broke".
  bool get isNotFound => kind == ApiErrorKind.notFound;

  /// A uniqueness rule said no - in practice, a tank that already has a
  /// sensor. Callers that know the context say it better themselves.
  bool get isConflict => kind == ApiErrorKind.conflict;

  static ApiErrorKind _kindFor(int statusCode) => switch (statusCode) {
    404 => ApiErrorKind.notFound,
    409 => ApiErrorKind.conflict,
    422 => ApiErrorKind.invalidValue,
    >= 500 => ApiErrorKind.server,
    _ => ApiErrorKind.rejected,
  };

  @override
  String toString() => [
    'ApiException(${kind.name}',
    if (statusCode != null) ', HTTP $statusCode',
    if (baseUrl != null) ', $baseUrl',
    ')',
    if (detail != null) ': $detail',
  ].join();
}
