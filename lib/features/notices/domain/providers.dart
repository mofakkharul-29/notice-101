import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'notices_repository.dart';

/// Injection boundary for the notices data source.
///
/// Overridden at app start with the repository from `createNoticesRepository`
/// (lib/bootstrap.dart) and in tests with fakes.
final noticesRepositoryProvider = Provider<NoticesRepository>(
  (ref) => throw UnimplementedError('Override in bootstrap'),
);
