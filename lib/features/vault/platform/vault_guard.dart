import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:mo7spa/features/vault/platform/secure_screen.dart';

/// Wraps a vault screen: turns on screen protection while mounted and calls
/// [onLock] when the app leaves the foreground or the user is idle.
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
    this.idleTimeout = const Duration(seconds: 60),
  });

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

  @override
  State<VaultGuard> createState() => _VaultGuardState();
}

class _VaultGuardState extends State<VaultGuard> with WidgetsBindingObserver {
  Timer? _idleTimer;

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
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      _lock();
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
