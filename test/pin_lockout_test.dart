import 'package:capstone_alalay/features/cashier/domain/pin_lockout.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemoryStore implements LockoutStore {
  final Map<String, int> values = {};

  @override
  int? getInt(String key) => values[key];

  @override
  Future<void> remove(String key) async => values.remove(key);

  @override
  Future<void> setInt(String key, int value) async => values[key] = value;
}

void main() {
  late _MemoryStore store;
  late DateTime now;
  late PinLockout lockout;

  setUp(() {
    store = _MemoryStore();
    now = DateTime(2026, 11, 25, 10, 42);
    lockout = PinLockout(
      store,
      clock: () => now,
      maxAttempts: 5,
      lockDuration: const Duration(seconds: 30),
    );
  });

  test('four wrong tries do not lock', () async {
    for (var i = 0; i < 4; i++) {
      expect(await lockout.recordFailure(), isFalse);
    }
    expect(lockout.isLocked, isFalse);
    expect(lockout.attemptsLeft, 1);
  });

  test('the fifth wrong try locks for 30 seconds', () async {
    for (var i = 0; i < 4; i++) {
      await lockout.recordFailure();
    }
    expect(await lockout.recordFailure(), isTrue);
    expect(lockout.isLocked, isTrue);
    expect(lockout.remaining, const Duration(seconds: 30));

    now = now.add(const Duration(seconds: 29));
    expect(lockout.isLocked, isTrue);

    now = now.add(const Duration(seconds: 2));
    expect(lockout.isLocked, isFalse);
    expect(lockout.attemptsLeft, 5);
  });

  test('tries during a lockout do not extend it', () async {
    for (var i = 0; i < 5; i++) {
      await lockout.recordFailure();
    }
    final until = lockout.lockedUntil;
    now = now.add(const Duration(seconds: 10));
    expect(await lockout.recordFailure(), isTrue);
    expect(lockout.lockedUntil, until);
  });

  test('a correct PIN resets the count', () async {
    await lockout.recordFailure();
    await lockout.recordFailure();
    await lockout.recordSuccess();
    expect(lockout.failedAttempts, 0);
    expect(lockout.isLocked, isFalse);
  });

  test('state survives a new instance (app restart)', () async {
    for (var i = 0; i < 5; i++) {
      await lockout.recordFailure();
    }
    final restarted = PinLockout(store, clock: () => now);
    expect(restarted.isLocked, isTrue);
  });

  test('a lockout reported by the server is applied as given', () async {
    await lockout.recordFailure();
    await lockout.lockFor(const Duration(seconds: 12));
    expect(lockout.isLocked, isTrue);
    expect(lockout.failedAttempts, 0);
    now = now.add(const Duration(seconds: 12));
    expect(lockout.isLocked, isFalse);
  });
}
