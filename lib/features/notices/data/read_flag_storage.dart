import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Single preference key holding every read flag as one JSON map.
const readFlagsPreferenceKey = 'notice101.read_flags.v1';

/// Durable store of notice read flags, written as one atomic map.
abstract interface class ReadFlagStorage {
  /// Returns the last successfully persisted flags (id -> isRead).
  Map<String, bool> read();

  /// Persists the complete map in one write. Returns false on failure.
  Future<bool> write(Map<String, bool> flags);

  /// Removes all persisted flags. Returns false on failure.
  Future<bool> clear();
}

class SharedPreferencesReadFlagStorage implements ReadFlagStorage {
  SharedPreferencesReadFlagStorage(this._preferences);

  final SharedPreferences _preferences;

  @override
  Map<String, bool> read() {
    final raw = _preferences.getString(readFlagsPreferenceKey);
    if (raw == null) return const {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, Object?>) return const {};
      return {
        for (final entry in decoded.entries)
          if (entry.value case final bool isRead) entry.key: isRead,
      };
    } on FormatException {
      return const {};
    }
  }

  @override
  Future<bool> write(Map<String, bool> flags) => _guard(
    () => _preferences.setString(readFlagsPreferenceKey, jsonEncode(flags)),
  );

  @override
  Future<bool> clear() =>
      _guard(() => _preferences.remove(readFlagsPreferenceKey));

  /// The legacy SharedPreferences API updates its in-memory cache before the
  /// platform write completes; on failure re-sync the cache from the platform
  /// so [read] never reports unsaved flags.
  Future<bool> _guard(Future<bool> Function() action) async {
    bool ok;
    try {
      ok = await action();
    } on Object {
      ok = false;
    }
    if (!ok) {
      try {
        await _preferences.reload();
      } on Object {
        // Keep reporting the original failure.
      }
    }
    return ok;
  }
}
