import 'dart:collection';

import 'package:flutter/foundation.dart';

import '../services/api_exception.dart';

/// A list of things loaded from the API and shared by every screen that shows
/// or changes one - the common half of TankStore and DeviceStore.
///
/// Mutations go through the store rather than straight to the client, so that
/// a tank created on a form shows up in the list behind it without anyone
/// having to remember to refresh.
///
/// The list and the flags are read-only from outside: screens read them and
/// call methods, they never assign.
abstract class ListStore<T> extends ChangeNotifier {
  List<T> _items = const [];
  bool _loading = false;
  bool _loaded = false;
  ApiException? _error;

  /// Bumped by every [refresh]; a response that arrives after a newer refresh
  /// started is dropped instead of overwriting the newer one.
  int _refreshRun = 0;

  UnmodifiableListView<T> get items => UnmodifiableListView(_items);

  /// A load is in flight.
  bool get loading => _loading;

  /// True once a load has finished, so the UI can tell "still starting up"
  /// apart from "loaded, and there really is nothing".
  bool get loaded => _loaded;

  /// Why the last load failed, cleared by the next successful one. The UI
  /// words it (`l10n.apiError`).
  ApiException? get error => _error;

  /// Fetch the whole list from the API.
  @protected
  Future<List<T>> fetchAll();

  /// The API id of [item].
  @protected
  int idOf(T item);

  T? byId(int id) {
    for (final item in _items) {
      if (idOf(item) == id) return item;
    }
    return null;
  }

  Future<void> refresh() async {
    final run = ++_refreshRun;
    _loading = true;
    notifyListeners();

    List<T>? fetched;
    ApiException? error;
    try {
      fetched = await fetchAll();
    } on ApiException catch (e) {
      error = e;
    } finally {
      // Overtaken by a newer refresh: its result is the one to show. In
      // finally, so the spinner also stops when something unexpected throws.
      if (run == _refreshRun) {
        if (fetched != null) _items = fetched;
        _error = error;
        _loading = false;
        _loaded = true;
        notifyListeners();
      }
    }
  }

  /// Start over: forget everything loaded so far, then load again.
  ///
  /// For when what is in memory belongs to another server. A plain [refresh]
  /// would keep the old list on screen while the new one loads, and keep it
  /// for good if the new server cannot be reached. The screens show the
  /// first-load spinner instead; a refresh still in flight from before is
  /// dropped when it lands, like any overtaken one.
  Future<void> reload() {
    clear();
    return refresh();
  }

  /// Drop the items and the load state; [reload] calls this before loading.
  /// Subclasses that keep more per item override it and call super.
  @protected
  @mustCallSuper
  void clear() {
    _items = const [];
    _error = null;
    _loaded = false;
  }

  /// Insert [item], or replace the entry with the same id.
  @protected
  void upsert(T item) {
    final id = idOf(item);
    final known = _items.any((existing) => idOf(existing) == id);
    _items = known
        ? [
            for (final existing in _items)
              if (idOf(existing) == id) item else existing,
          ]
        : [..._items, item];
    notifyListeners();
  }

  @protected
  void removeById(int id) {
    _items = _items.where((item) => idOf(item) != id).toList();
    notifyListeners();
  }

  /// Replace every item [update] changes; notifies only if one did.
  @protected
  void updateWhere(bool Function(T item) test, T Function(T item) update) {
    if (!_items.any(test)) return;
    _items = [for (final item in _items) test(item) ? update(item) : item];
    notifyListeners();
  }
}
