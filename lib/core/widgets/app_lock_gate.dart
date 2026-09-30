import 'package:flutter/material.dart';
import 'package:mo7spa/core/services/app_lock_service.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';

/// Covers [child] with a lock screen while the app is locked, and re-locks
/// when the app comes back from the background.
class AppLockGate extends StatefulWidget {
  final AppLockController controller;
  final Widget child;

  const AppLockGate({super.key, required this.controller, required this.child});

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.controller.addListener(_onChange);
    WidgetsBinding.instance.addPostFrameCallback((_) => _promptIfLocked());
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChange);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _onChange() {
    if (!mounted) return;
    setState(() {});
  }

  void _promptIfLocked() {
    final c = widget.controller;
    if (c.locked && !c.authenticating) c.unlock();
  }

  bool _wasPaused = false;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _wasPaused = true;
      widget.controller.onBackgrounded();
    } else if (state == AppLifecycleState.resumed && _wasPaused) {
      // Only a real return from the background — cancelling the system
      // Face ID sheet also resumes the app and must not re-prompt in a loop.
      _wasPaused = false;
      widget.controller.onResumed();
      _promptIfLocked();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (widget.controller.locked)
          Positioned.fill(child: _LockScreen(controller: widget.controller)),
      ],
    );
  }
}

class _LockScreen extends StatelessWidget {
  final AppLockController controller;

  const _LockScreen({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: appColors.scaffoldBackground,
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [appColors.primary, appColors.primaryDark],
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                      ),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: appColors.primary.withOpacity(0.35),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.lock_rounded,
                      color: Colors.white,
                      size: 52,
                    ),
                  ),
                  const SizedBox(height: 28),
                  Text(
                    "التطبيق مقفل",
                    style: TextStyles.font18BlackBold.copyWith(
                      color: appColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "استخدم البصمة أو رمز الجهاز لفتح بياناتك",
                    textAlign: TextAlign.center,
                    style: TextStyles.font14BlackMedium.copyWith(
                      color: appColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [appColors.primary, appColors.primaryDark],
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: ElevatedButton.icon(
                        onPressed: controller.authenticating
                            ? null
                            : controller.unlock,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(
                          Icons.fingerprint_rounded,
                          color: Colors.white,
                        ),
                        label: Text(
                          "فتح",
                          style: TextStyles.font16BlackBold.copyWith(
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
