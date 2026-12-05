import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../domain/models/device.dart';
import '../../domain/models/reading.dart';
import '../../domain/models/tank.dart';
import '../../domain/models/tank_history.dart';
import '../../domain/models/tank_level.dart';
import 'api_exception.dart';

const _timeout = Duration(seconds: 4);

class ApiClient {
  /// [baseUrl] is asked again for every request, so a server changed in the
  /// settings applies from the next request on - no new client, and no new
  /// stores holding on to the old one. The app passes SettingsStore's address;
  /// tests pass a constant.
  ApiClient({http.Client? httpClient, required this._baseUrl})
    : _http = httpClient ?? http.Client();

  final http.Client _http;
  final String Function() _baseUrl;

  /// The server requests go to right now.
  String get baseUrl => _baseUrl();

  /// Whether [candidateBaseUrl] answers like a blue-node backend, before the
  /// settings switch to it. Completes normally when it does; throws
  /// [ApiException] when it cannot be reached or answers something else.
  ///
  /// GET /tanks rather than a dedicated health route: it is cheap, it exists
  /// on every backend version, and it proves the address is the API and not
  /// just some web server.
  Future<void> checkServer(String candidateBaseUrl) async {
    const path = '/tanks';
    final (_, body) = await _request('GET', path, base: candidateBaseUrl);
    _parse('GET', path, () => body as List);
  }

  // Tanks

  Future<List<Tank>> listTanks() =>
      _fetch('GET', '/tanks', (body) => _list(body, Tank.fromJson));

  Future<Tank> getTank(int id) =>
      _fetch('GET', '/tanks/$id', (body) => Tank.fromJson(_map(body)));

  Future<Tank> createTank(Tank tank) => _fetch(
    'POST',
    '/tanks',
    body: tank.toJson(),
    (body) => Tank.fromJson(_map(body)),
  );

  Future<Tank> updateTank(int id, Tank tank) => _fetch(
    'PATCH',
    '/tanks/$id',
    body: tank.toJson(),
    (body) => Tank.fromJson(_map(body)),
  );

  Future<void> deleteTank(int id) => _send('DELETE', '/tanks/$id');

  Future<TankLevel> tankLevel(int id) => _fetch(
    'GET',
    '/tanks/$id/level',
    (body) => TankLevel.fromJson(_map(body)),
  );

  /// The tank's history over [from] to [to], summarised for a chart.
  ///
  /// Sent in UTC: the backend refuses times without a zone, and a "Z" needs
  /// no escaping in a query string, unlike "+01:00".
  Future<TankHistory> tankHistory(
    int id, {
    required DateTime from,
    required DateTime to,
  }) => _fetch(
    'GET',
    '/tanks/$id/history',
    query: {
      'from': from.toUtc().toIso8601String(),
      'to': to.toUtc().toIso8601String(),
    },
    (body) => TankHistory.fromJson(_map(body)),
  );

  // Devices

  Future<List<Device>> listDevices() =>
      _fetch('GET', '/devices', (body) => _list(body, Device.fromJson));

  /// Register a node by the MAC read from it over BLE (onboarding).
  ///
  /// Idempotent per MAC: a node registered before comes back as it was.
  Future<DeviceRegistration> registerDevice(String macAddress) async {
    const path = '/devices';
    final (status, body) = await _request(
      'POST',
      path,
      body: {'mac_address': macAddress},
    );
    return _parse(
      'POST',
      path,
      () => DeviceRegistration.fromJson(_map(body), created: status == 201),
    );
  }

  Future<Device> getDevice(int id) =>
      _fetch('GET', '/devices/$id', (body) => Device.fromJson(_map(body)));

  Future<Device> updateDevice(int id, DeviceUpdate update) => _fetch(
    'PATCH',
    '/devices/$id',
    body: update.toJson(),
    (body) => Device.fromJson(_map(body)),
  );

  /// Remove a device; 204. The node is told through the broker and resets
  /// itself, the tank keeps its history.
  Future<void> deleteDevice(int id) => _send('DELETE', '/devices/$id');

  Future<Reading> deviceLatest(int id) => _fetch(
    'GET',
    '/devices/$id/latest',
    (body) => Reading.fromJson(_map(body)),
  );

  void close() => _http.close();

  /// Perform one request and turn its body into a model with [parse].
  Future<T> _fetch<T>(
    String method,
    String path,
    T Function(Object? body) parse, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
  }) async {
    final decoded = await _send(method, path, body: body, query: query);
    return _parse(method, path, () => parse(decoded));
  }

  /// Run [parse], turning a body the models cannot read into ApiException.
  ///
  /// fromJson trusts the shape it is given (`json['id'] as int`), so a field
  /// that is missing or of the wrong type surfaces as a TypeError. Catching an
  /// Error is unusual, but here it is the boundary to data from outside: past
  /// it, callers handle one exception type and the screens show a message
  /// instead of an empty list.
  T _parse<T>(String method, String path, T Function() parse) {
    try {
      return parse();
    } on TypeError catch (e) {
      debugPrint('$method $path: unexpected body: $e');
      throw ApiException.badResponse(detail: '$e');
    } on FormatException catch (e) {
      // DateTime.parse on a timestamp that is not one.
      debugPrint('$method $path: unexpected body: $e');
      throw ApiException.badResponse(detail: '$e');
    }
  }

  static Map<String, dynamic> _map(Object? body) =>
      body as Map<String, dynamic>;

  static List<T> _list<T>(
    Object? body,
    T Function(Map<String, dynamic> json) fromJson,
  ) => (body as List).map((json) => fromJson(_map(json))).toList();

  /// Perform one request and decode its body.
  ///
  /// Returns null for responses that legitimately have no body (204).
  Future<Object?> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
  }) async => (await _request(method, path, body: body, query: query)).$2;

  /// Like [_send], for the callers that also need the success status code.
  /// [base] overrides the configured server, for [checkServer]. [query] is
  /// encoded here, so its values may hold any character.
  Future<(int, Object?)> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
    String? base,
  }) async {
    // Read once: the address must not change between the request and the
    // error that names it.
    final baseUrl = base ?? this.baseUrl;
    var uri = Uri.parse('$baseUrl$path');
    if (query != null) uri = uri.replace(queryParameters: query);
    final request = http.Request(method, uri);
    if (body != null) {
      request.headers['content-type'] = 'application/json';
      request.body = jsonEncode(body);
    }

    final http.Response response;
    try {
      // The body is read under the same timeout as the headers: a server
      // that answers and then stalls must not hang the screen either.
      response = await _http
          .send(request)
          .then(http.Response.fromStream)
          .timeout(_timeout);
    } catch (e) {
      // The raw SocketException is several lines of errno and port numbers,
      // so it goes to the log, not on screen.
      debugPrint('$method $path failed: $e');
      throw ApiException.unreachable(baseUrl, detail: '$e');
    }

    if (response.statusCode >= 400) {
      final detail = _errorDetail(response);
      debugPrint('$method $path: HTTP ${response.statusCode}: $detail');
      throw ApiException.status(response.statusCode, detail: detail);
    }

    // DELETE answers 204 with an empty body, and jsonDecode('') throws.
    if (response.statusCode == 204 || response.body.isEmpty) {
      return (response.statusCode, null);
    }
    try {
      return (response.statusCode, jsonDecode(response.body));
    } on FormatException catch (e) {
      debugPrint('$method $path: body is not JSON: $e');
      throw ApiException.badResponse(detail: '$e');
    }
  }

  /// The server's own explanation of an error, for the log.
  ///
  /// `detail` is a plain string for the errors the backend raises itself (404,
  /// 409) but a list of objects for Pydantic's 422s; both are flattened to
  /// one line here.
  String? _errorDetail(http.Response response) {
    try {
      final detail = (jsonDecode(response.body) as Map)['detail'];

      if (detail is String) return detail;

      if (detail is List) {
        return detail
            .map((e) {
              final field = (e['loc'] as List?)?.last;
              final message = e['msg'];
              return field == null ? '$message' : '$field: $message';
            })
            .join('; ');
      }
    } catch (_) {
      // Not JSON, or not shaped the way we expect - nothing to add.
    }
    return null;
  }
}
