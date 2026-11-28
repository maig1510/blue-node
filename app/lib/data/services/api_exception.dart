/// A request the API refused, could not be made at all, or answered with
/// something the app cannot read.
///
/// [message] is what a person sees, and it is always the app's own text -
/// never the server's. The server explains itself in English and in its own
/// terms ("tank 1 already has a sensor"); that goes to [detail], for the log.
/// All the texts are in this file, so that translating them later is one
/// change.
class ApiException implements Exception {
  ApiException(this.message, {this.statusCode, this.detail});

  /// The server answered with an error status.
  ApiException.status(int statusCode, {String? detail})
    : this(_messageFor(statusCode), statusCode: statusCode, detail: detail);

  /// The request never reached the server: no WiFi, wrong API_BASE, backend
  /// down. The address is worth showing - a wrong API_BASE is the usual cause.
  ApiException.unreachable(String baseUrl, {String? detail})
    : this('Server $baseUrl je nedostupný', detail: detail);

  /// The server answered, but not in the shape the app expects: invalid JSON,
  /// a missing or mistyped field. Usually an app and a backend out of step.
  ApiException.badResponse({String? detail})
    : this('Server poslal neočakávanú odpoveď', detail: detail);

  /// What to show a person.
  final String message;

  /// Null when there was no HTTP status to speak of (unreachable, unreadable).
  final int? statusCode;

  /// The server's or the platform's own explanation; for the log only.
  final String? detail;

  /// True when the server says the thing is simply not there. Callers use this
  /// to tell an empty state apart from a failure - most importantly on
  /// /tanks/{id}/level, where 404 means "no sensor yet", not "something broke".
  bool get isNotFound => statusCode == 404;

  /// A uniqueness rule said no - in practice, a tank that already has a
  /// sensor. Callers that know the context say it better themselves.
  bool get isConflict => statusCode == 409;

  static String _messageFor(int statusCode) => switch (statusCode) {
    404 => 'Nenašlo sa na serveri',
    409 => 'Konflikt s údajmi na serveri',
    422 => 'Server odmietol niektorú hodnotu',
    >= 500 => 'Chyba servera (HTTP $statusCode)',
    _ => 'Server odmietol požiadavku (HTTP $statusCode)',
  };

  @override
  String toString() => detail == null ? message : '$message ($detail)';
}
