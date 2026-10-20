import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mo7spa/features/vault/platform/vault_guard.dart';

void main() {
  late int locks;

  Future<void> pump(
    WidgetTester t, {
    Duration idle = const Duration(seconds: 60),
  }) {
    locks = 0;
    return t.pumpWidget(
      Directionality(
        textDirection: TextDirection.rtl,
        child: VaultGuard(
          onLock: () => locks++,
          idleTimeout: idle,
          child: const SizedBox(),
        ),
      ),
    );
  }

  testWidgets('locks when the app goes to background', (t) async {
    await pump(t);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    expect(locks, 1);
  });

  testWidgets('external() suppresses lifecycle locking', (t) async {
    await pump(t);
    final done = Completer<int>();
    final f = VaultGuard.external(() => done.future);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(locks, 0);
    done.complete(7);
    expect(await f, 7);
    expect(locks, 0);
    // Normal locking is back afterwards.
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    expect(locks, 1);
  });

  testWidgets('external() locks on return after maxAway', (t) async {
    await pump(t);
    await t.runAsync(
      () => VaultGuard.external(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
        maxAway: const Duration(milliseconds: 5),
      ),
    );
    expect(locks, 1);
  });

  testWidgets('external() rethrows and still re-enables locking', (t) async {
    await pump(t);
    await expectLater(
      VaultGuard.external<void>(() async => throw StateError('x')),
      throwsStateError,
    );
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    expect(locks, 1);
  });

  testWidgets('idle timer is held during external() and restarts after', (
    t,
  ) async {
    await pump(t, idle: const Duration(seconds: 10));
    final done = Completer<void>();
    final f = VaultGuard.external(() => done.future);
    await t.pump(const Duration(seconds: 25));
    expect(locks, 0);
    done.complete();
    await f;
    await t.pump(const Duration(seconds: 9));
    expect(locks, 0);
    await t.pump(const Duration(seconds: 2));
    expect(locks, 1);
  });
}
