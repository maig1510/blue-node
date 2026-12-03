/// Reading a server address the way a person types it.
library;

/// [input] as a base URL the API client can put paths after, or null when it
/// cannot be one.
///
/// Forgiving where it is safe to be: surrounding spaces and a trailing slash
/// are dropped, and a bare `192.168.1.10:8000` gets `http://` - the backend
/// speaks plain HTTP on the LAN. A path is kept (a backend behind a reverse
/// proxy at `/api`), but a query or a fragment is refused: the client appends
/// `/tanks` to the end, which would land inside them.
String? normalizeServerUrl(String input) {
  var text = input.trim();
  if (text.isEmpty) return null;
  if (!text.contains('://')) text = 'http://$text';

  final Uri uri;
  try {
    uri = Uri.parse(text);
  } on FormatException {
    return null;
  }

  if (uri.scheme != 'http' && uri.scheme != 'https') return null;
  if (uri.host.isEmpty || uri.hasQuery || uri.hasFragment) return null;
  if (uri.userInfo.isNotEmpty) return null;

  final path = uri.path.replaceFirst(RegExp(r'/+$'), '');
  return uri.replace(path: path).toString();
}
