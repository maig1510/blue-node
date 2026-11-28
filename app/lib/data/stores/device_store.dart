import 'package:flutter/foundation.dart';

import '../../domain/models/device.dart';
import '../../domain/models/reading.dart';
import '../services/api_client.dart';
import '../services/api_exception.dart';
import 'list_store.dart';

/// The nodes. Shared for the same reason as TankStore: the tank form and the
/// device screen both assign devices to tanks, and neither should show a stale
/// assignment afterwards.
class DeviceStore extends ListStore<Device> {
  DeviceStore(this._api);

  final ApiClient _api;

  List<Device> get devices => items;

  @override
  @protected
  Future<List<Device>> fetchAll() => _api.listDevices();

  @override
  @protected
  int idOf(Device item) => item.id;

  /// The devices assigned to one tank: at most one, since the backend keeps
  /// devices.tank_id unique, but a list so callers need no null check.
  List<Device> forTank(int tankId) =>
      items.where((device) => device.tankId == tankId).toList();

  /// Register a node during onboarding and keep the list in step.
  ///
  /// A MAC that was registered before replaces its existing entry instead of
  /// being added twice.
  Future<DeviceRegistration> register(String macAddress) async {
    final registration = await _api.registerDevice(macAddress);
    upsert(registration.device);
    return registration;
  }

  /// Fetch one device and keep the list in step (onboarding polls this until
  /// the node comes online).
  Future<Device> fetch(int id) async {
    final device = await _api.getDevice(id);
    upsert(device);
    return device;
  }

  /// The device's newest raw reading, for the device screen's polling. Null
  /// when it has not measured anything yet (404); throws [ApiException]
  /// otherwise.
  Future<Reading?> fetchLatest(int id) async {
    try {
      return await _api.deviceLatest(id);
    } on ApiException catch (e) {
      if (e.isNotFound) return null;
      rethrow;
    }
  }

  Future<Device> update(int id, DeviceUpdate update) async {
    final updated = await _api.updateDevice(id, update);
    upsert(updated);
    return updated;
  }

  /// Remove a device. The backend tells the node (it goes back to factory
  /// settings) and keeps the tank's history; here it just leaves the list.
  Future<void> delete(int id) async {
    await _api.deleteDevice(id);
    removeById(id);
  }

  /// Point a device at a tank, or at nothing when [tankId] is null.
  Future<Device> assignToTank(int deviceId, int? tankId) {
    return update(deviceId, DeviceUpdate()..setTankId(tankId));
  }

  /// Forget assignments to a tank that no longer exists.
  ///
  /// The backend clears devices.tank_id itself (ON DELETE SET NULL), but it
  /// does so in the database - this keeps the copy in memory honest without a
  /// second round trip.
  void forgetTank(int tankId) {
    updateWhere(
      (device) => device.tankId == tankId,
      (device) => device.copyWith(tankId: () => null),
    );
  }
}
