import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';

import '../../domain/models/tank.dart';
import '../../domain/models/tank_history.dart';
import '../../domain/models/tank_level.dart';
import '../services/api_client.dart';
import '../services/api_exception.dart';
import 'list_store.dart';

/// The tanks, and the newest level of each.
///
/// The levels live here rather than in the list screen so that every screen
/// sees the same numbers: the detail screen's polling updates the entry the
/// list shows when the user comes back.
class TankStore extends ListStore<Tank> {
  TankStore(this._api);

  final ApiClient _api;

  List<Tank> get tanks => items;

  Map<int, TankLevel> _levels = const {};

  /// Bumped by every [loadLevels]; an older round that finishes late is
  /// dropped instead of overwriting a newer one.
  int _levelsRun = 0;

  /// Newest level per tank id. A tank is absent when it has none - no sensor,
  /// nothing measured yet - or when fetching it failed.
  UnmodifiableMapView<int, TankLevel> get levels =>
      UnmodifiableMapView(_levels);

  @override
  @protected
  Future<List<Tank>> fetchAll() => _api.listTanks();

  @override
  @protected
  int idOf(Tank item) => item.id;

  /// Reload the tanks, then their levels - one round of level requests per
  /// refresh, all in parallel.
  @override
  Future<void> refresh() async {
    await super.refresh();
    await loadLevels();
  }

  @override
  @protected
  void clear() {
    super.clear();
    _levels = const {};
    // A round of levels still in flight belongs to the old list.
    _levelsRun++;
  }

  /// Fetch the level of every tank, in parallel.
  ///
  /// One tank's level failing does not take the others down: its entry is
  /// simply missing, and the row shows no level.
  Future<void> loadLevels() async {
    final run = ++_levelsRun;
    final ids = [for (final tank in items) tank.id];
    final fetched = await Future.wait(ids.map(_levelOrNull));
    if (run != _levelsRun) return;

    // A tank without a level is left out rather than stored as null.
    _levels = {for (var i = 0; i < ids.length; i++) ids[i]: ?fetched[i]};
    notifyListeners();
  }

  /// One tank's newest level, for the detail screen's polling; also updates
  /// [levels]. Null when the tank has none (the API answers 404 for both "no
  /// sensor" and "nothing measured yet"). Throws [ApiException] otherwise.
  Future<TankLevel?> fetchLevel(int tankId) async {
    try {
      final level = await _api.tankLevel(tankId);
      _levels = {..._levels, tankId: level};
      notifyListeners();
      return level;
    } on ApiException catch (e) {
      if (!e.isNotFound) rethrow;
      _forgetLevel(tankId);
      return null;
    }
  }

  /// The tank's history over [from] to [to], for the history screen. Throws
  /// [ApiException].
  ///
  /// Handed through, not kept: unlike the levels, a history belongs to the
  /// one screen that asked for it and the period it shows.
  Future<TankHistory> fetchHistory(
    int tankId, {
    required DateTime from,
    required DateTime to,
  }) => _api.tankHistory(tankId, from: from, to: to);

  /// Create a tank and return it. Throws ApiException, which the form shows.
  Future<Tank> create(Tank tank) async {
    final created = await _api.createTank(tank);
    upsert(created);
    return created;
  }

  /// Update a tank. Its level is fetched again: new dimensions change the
  /// percentage even though nothing new was measured.
  Future<Tank> update(int id, Tank tank) async {
    final updated = await _api.updateTank(id, tank);
    upsert(updated);
    unawaited(_refreshLevel(id));
    return updated;
  }

  Future<void> delete(int id) async {
    await _api.deleteTank(id);
    removeById(id);
    _forgetLevel(id);
  }

  /// Fetch one level again after a change, quietly: a failure here leaves the
  /// old value, and the next refresh or poll corrects it.
  Future<void> _refreshLevel(int tankId) async {
    try {
      await fetchLevel(tankId);
    } on ApiException catch (e) {
      debugPrint('level for tank $tankId: $e');
    }
  }

  Future<TankLevel?> _levelOrNull(int tankId) async {
    try {
      return await _api.tankLevel(tankId);
    } on ApiException catch (e) {
      // 404 is normal: no sensor assigned, or nothing measured yet.
      if (!e.isNotFound) debugPrint('level for tank $tankId: $e');
      return null;
    }
  }

  void _forgetLevel(int tankId) {
    if (!_levels.containsKey(tankId)) return;
    _levels = Map.of(_levels)..remove(tankId);
    notifyListeners();
  }
}
