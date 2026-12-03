import '../../data/services/api_exception.dart';
import '../../l10n/app_localizations.dart';

/// What a failed request means, in the user's language.
///
/// Never the server's own `detail`: that is English, worded for developers,
/// and goes to the log.
extension ApiErrorText on AppLocalizations {
  String apiError(ApiException error) => switch (error.kind) {
    ApiErrorKind.unreachable => apiErrorUnreachable(error.baseUrl ?? ''),
    ApiErrorKind.badResponse => apiErrorBadResponse,
    ApiErrorKind.notFound => apiErrorNotFound,
    ApiErrorKind.conflict => apiErrorConflict,
    ApiErrorKind.invalidValue => apiErrorInvalidValue,
    ApiErrorKind.server => apiErrorServer(error.statusCode ?? 0),
    ApiErrorKind.rejected => apiErrorRejected(error.statusCode ?? 0),
  };
}
