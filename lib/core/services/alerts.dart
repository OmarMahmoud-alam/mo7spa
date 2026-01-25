import 'package:flutter/material.dart';
import 'package:mo7spa/core/Router/navigation_helper.dart';
import 'package:mo7spa/core/style/app_theme.dart';

enum SnackState { success, failed }

class Alerts {
  static void floatingSnackbar(String message) {
    ScaffoldMessenger.of(NavigationService.context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating, // Makes it float
        margin: const EdgeInsets.all(16), // Distance from screen edges
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12), // Rounded corners
        ),
        backgroundColor: Colors.black87,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  static Future dialog(
    BuildContext context, {
    required Widget child,
    RouteSettings? routeSettings,
    EdgeInsets? insetPadding,
    AlignmentGeometry? alignment,
    Color? backgroundColor,
  }) {
    return showDialog(
      context: context,
      routeSettings: routeSettings,
      builder: (context) => Dialog(
        clipBehavior: Clip.hardEdge,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: backgroundColor,
        insetPadding: insetPadding ?? const EdgeInsets.all(50),
        alignment: alignment,
        child: child,
      ),
    );
  }

  static Future infoDialog(
    BuildContext context, {
    required Widget child,
    RouteSettings? routeSettings,
    EdgeInsets? insetPadding,
    AlignmentGeometry? alignment,
    Color? backgroundColor,
    Widget? footer,
    String? info,
  }) {
    return showDialog(
      context: context,
      routeSettings: routeSettings,
      builder: (context) => Dialog(
        clipBehavior: Clip.hardEdge,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: backgroundColor,
        insetPadding: insetPadding ?? const EdgeInsets.all(50),
        alignment: alignment,
        child: child,
      ),
    );
  }

  static Future bottomSheet(
    BuildContext context, {
    required Widget child,
    RouteSettings? routeSettings,
    EdgeInsets? insetPadding,
    double? height,
    AlignmentGeometry? alignment,
    Color? backgroundColor,
  }) {
    return showModalBottomSheet(
      useRootNavigator: true,
      enableDrag: true,
      isScrollControlled: true,
      clipBehavior: Clip.hardEdge,
      elevation: 0,
      backgroundColor: appColors.screenBasicsBG,
      context: context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 5,
            width: 50,
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child,
        ],
      ),
    );
  }

  static Future<bool> confirmDialog(
    BuildContext context, {
    required String text,
  }) async {
    return await showDialog(
      barrierDismissible: false,
      context: context,
      builder: ((context) => AlertDialog(
        actionsAlignment: MainAxisAlignment.center,
        title: Text(text),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context, false);
            },
            child: const Text("لا"),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context, true);
            },
            child: const Text("نعم"),
          ),
        ],
      )),
    );
  }

  static snack({required String text, required SnackState state}) {
    final overlay = NavigationService.navigatorKey.currentState!.overlay!;

    late OverlayEntry overlayEntry;
    overlayEntry = OverlayEntry(
      builder: (context) => SnackWidget(
        text: text,
        state: state,
        duration: const Duration(seconds: 3),
        onDismiss: () => overlayEntry.remove(),
      ),
    );

    overlay.insert(overlayEntry);
  }
}

class SnackWidget extends StatefulWidget {
  final String text;
  final SnackState state;
  final Duration duration;
  final VoidCallback onDismiss;

  const SnackWidget({
    super.key,
    required this.text,
    required this.state,
    required this.duration,
    required this.onDismiss,
  });

  @override
  State<SnackWidget> createState() => SnackWidgetState();
}

class SnackWidgetState extends State<SnackWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _offsetAnimation;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _offsetAnimation = Tween<Offset>(
      begin: const Offset(0, -1),
      end: const Offset(0, 0),
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

    _controller.forward();

    Future.delayed(widget.duration, () {
      _controller.reverse().then((value) => widget.onDismiss());
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.state == SnackState.success
        ? Colors.green
        : Colors.red;
    final icon = widget.state == SnackState.success
        ? Icons.check_circle
        : Icons.error;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: SlideTransition(
          position: _offsetAnimation,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minWidth: double.infinity,
              ), // limit width
              child: Material(
                color: Colors.transparent,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, color: Colors.white, size: 24),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          widget.text,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
