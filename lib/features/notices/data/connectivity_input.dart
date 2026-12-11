import 'package:connectivity_plus/connectivity_plus.dart';

/// Connectivity as an *input* to the local mock simulation.
///
/// This only reflects whether the device reports any network transport. It is
/// not proof of internet reachability and never contacts an external host.
abstract interface class ConnectivityInput {
  Future<bool> isOffline();
}

/// Offline only when the platform reports no transports at all.
bool isOfflineTransports(List<ConnectivityResult> results) =>
    results.every((result) => result == ConnectivityResult.none);

/// Reads the device transport state via connectivity_plus.
class PlatformConnectivityInput implements ConnectivityInput {
  PlatformConnectivityInput({
    Future<List<ConnectivityResult>> Function()? check,
  }) : _check = check ?? Connectivity().checkConnectivity;

  final Future<List<ConnectivityResult>> Function() _check;

  @override
  Future<bool> isOffline() async {
    try {
      return isOfflineTransports(await _check());
    } on Object {
      // Unknown transport state must not block the local mock.
      return false;
    }
  }
}

/// Deterministic connectivity input for tests and demos.
class FixedConnectivityInput implements ConnectivityInput {
  FixedConnectivityInput({this.offline = false});

  bool offline;

  @override
  Future<bool> isOffline() async => offline;
}
