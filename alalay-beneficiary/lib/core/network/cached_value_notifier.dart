import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/data/auth_repository.dart';
import 'api_exception.dart';
import 'cached.dart';

/// Shows the cached value at once (if any) and refreshes from the server in
/// the background. A failed refresh keeps the cached value and marks it
/// stale. Empty while signed out.
abstract class CachedValueNotifier<T> extends AsyncNotifier<Cached<T>?> {
  Cached<T>? readCache();
  Future<Cached<T>> fetch();

  @override
  Future<Cached<T>?> build() async {
    if (ref.watch(authSessionProvider) == null) return null;
    final cached = readCache();
    if (cached != null) {
      unawaited(refresh());
      return cached;
    }
    return fetch();
  }

  Future<void> refresh() async {
    try {
      final fresh = await fetch();
      if (ref.mounted) state = AsyncData(fresh);
    } on ApiException catch (e) {
      if (!ref.mounted) return;
      final current = state.value ?? readCache();
      state = current != null
          ? AsyncData(current.withError(e))
          : AsyncError(e, StackTrace.current);
    }
  }
}
