import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:mo7spa/features/vault/platform/secure_screen.dart';

/// Wraps a vault screen: turns on screen protection while mounted and calls
/// [onLock] after [idleTimeout] without a touch, or when the app comes back
/// from the background after being away that long. A short trip to another
/// app keeps the vault open.
///
/// The guard only signals — [onLock] is where the screen wipes keys and
/// plaintext and pops itself.
class VaultGuard extends StatefulWidget {
  final Widget child;
  final VoidCallback onLock;
  final Duration idleTimeout;

  const VaultGuard({
    super.key,
    required this.child,
    required this.onLock,
    this.idleTimeout = defaultTimeout,
  });

  static const defaultTimeout = Duration(minutes: 5);

  /// Time source for the away check; tests move it forward.
  @visibleForTesting
  static DateTime Function() clock = DateTime.now;

  // Mounted guards, newest last. Only the top one runs the idle timer: the
  // screens under it get no touches while it is on top.
  static final List<_VaultGuardState> _stack = [];

  /// True while any [VaultGuard] is mounted (used to scrub Sentry data).
  static bool get isActive => _stack.isNotEmpty;

  /// Counts as activity for the top guard. Text fields call this on every
  /// change: the soft keyboard sends no pointer events to the screen.
  static void touch() {
    if (_stack.isNotEmpty) _stack.last._resetIdle();
  }

  static int _external = 0;

  /// Runs [action] (camera, gallery, ...) that takes the app out of the
  /// foreground without locking the vault: lifecycle changes and the idle
  /// timer are ignored while it runs. Screen protection stays on. If it
  /// took longer than [maxAway] the vault locks on return; otherwise the
  /// idle timer restarts.
  static Future<T> external<T>(
    Future<T> Function() action, {
    Duration maxAway = defaultTimeout,
  }) async {
    final started = DateTime.now();
    _external++;
    try {
      return await action();
    } finally {
      _external--;
      if (_external == 0 && _stack.isNotEmpty) {
        if (DateTime.now().difference(started) > maxAway) {
          _stack.last._lock();
        } else {
          touch();
        }
      }
    }
  }

  @override
  State<VaultGuard> createState() => _VaultGuardState();
}

class _VaultGuardState extends State<VaultGuard> with WidgetsBindingObserver {
  Timer? _idleTimer;
  DateTime? _awaySince;

  @override
  void initState() {
    super.initState();
    VaultGuard._stack.add(this);
    WidgetsBinding.instance.addObserver(this);
    SecureScreen.enable();
    _resetIdle();
  }

  @override
  void dispose() {
    _idleTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    VaultGuard._stack.remove(this);
    SecureScreen.disable();
    super.dispose();
  }

  void _resetIdle() {
    _idleTimer?.cancel();
    _idleTimer = Timer(widget.idleTimeout, _onIdle);
  }

  void _onIdle() {
    if (VaultGuard._external > 0) {
      _resetIdle();
      return;
    }
    if (VaultGuard._stack.isNotEmpty && VaultGuard._stack.last != this) {
      _resetIdle();
      return;
    }
    _lock();
  }

  void _lock() {
    if (!mounted) return;
    _idleTimer?.cancel();
    widget.onLock();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (VaultGuard._external > 0) return;
    switch (state) {
      case AppLifecycleState.hidden || AppLifecycleState.paused:
        _awaySince ??= VaultGuard.clock();
      case AppLifecycleState.resumed:
        final since = _awaySince;
        _awaySince = null;
        if (since != null &&
            VaultGuard.clock().difference(since) >= widget.idleTimeout) {
          _lock();
        } else {
          _resetIdle();
        }
      // "inactive" is a notification shade or a system sheet: not leaving.
      case AppLifecycleState.inactive || AppLifecycleState.detached:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _resetIdle(),
      onPointerMove: (_) => _resetIdle(),
      onPointerSignal: (_) => _resetIdle(),
      child: widget.child,
    );
  }
}
