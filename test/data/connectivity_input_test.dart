import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notice_101/features/notices/data/connectivity_input.dart';

void main() {
  group('isOfflineTransports (no reachability probing)', () {
    test('offline when the platform reports no transports', () {
      expect(isOfflineTransports(const []), isTrue);
      expect(isOfflineTransports(const [ConnectivityResult.none]), isTrue);
    });

    test('online when any transport is available', () {
      expect(isOfflineTransports(const [ConnectivityResult.wifi]), isFalse);
      expect(isOfflineTransports(const [ConnectivityResult.mobile]), isFalse);
      expect(
        isOfflineTransports(const [
          ConnectivityResult.none,
          ConnectivityResult.vpn,
        ]),
        isFalse,
      );
    });
  });

  test('PlatformConnectivityInput maps injected checker results', () async {
    var results = const [ConnectivityResult.wifi];
    final input = PlatformConnectivityInput(check: () async => results);

    expect(await input.isOffline(), isFalse);
    results = const [ConnectivityResult.none];
    expect(await input.isOffline(), isTrue);
  });

  test(
    'a checker error is treated as online so the mock is not blocked',
    () async {
      final input = PlatformConnectivityInput(
        check: () async => throw StateError('plugin missing'),
      );
      expect(await input.isOffline(), isFalse);
    },
  );

  test('FixedConnectivityInput is a controllable simulation input', () async {
    final input = FixedConnectivityInput(offline: true);
    expect(await input.isOffline(), isTrue);
    input.offline = false;
    expect(await input.isOffline(), isFalse);
  });
}
