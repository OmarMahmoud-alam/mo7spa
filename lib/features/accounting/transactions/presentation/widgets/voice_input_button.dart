import 'package:flutter/material.dart';
import 'package:mo7spa/core/services/voice_transaction_service.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';

/// An animated microphone button that shows listening state.
///
/// Pulses when actively listening and displays recognized text.
class VoiceInputButton extends StatefulWidget {
  final VoiceInputStatus status;
  final String recognizedText;
  final VoidCallback onTap;

  const VoiceInputButton({
    super.key,
    required this.status,
    required this.recognizedText,
    required this.onTap,
  });

  @override
  State<VoiceInputButton> createState() => _VoiceInputButtonState();
}

class _VoiceInputButtonState extends State<VoiceInputButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void didUpdateWidget(covariant VoiceInputButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.status == VoiceInputStatus.listening) {
      _pulseController.repeat(reverse: true);
    } else {
      _pulseController.stop();
      _pulseController.reset();
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isListening = widget.status == VoiceInputStatus.listening;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: widget.onTap,
          child: AnimatedBuilder(
            animation: _pulseAnimation,
            builder: (context, child) {
              return Transform.scale(
                scale: isListening ? _pulseAnimation.value : 1.0,
                child: child,
              );
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isListening
                    ? const Color(0xFFE53935)
                    : appColors.primary,
                boxShadow: [
                  BoxShadow(
                    color:
                        (isListening
                                ? const Color(0xFFE53935)
                                : appColors.primary)
                            .withOpacity(0.3),
                    blurRadius: isListening ? 20 : 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Icon(
                isListening ? Icons.stop_rounded : Icons.mic_rounded,
                color: Colors.white,
                size: 30,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: Text(
            _getStatusText(),
            key: ValueKey(widget.status),
            style: TextStyles.font12BlackLight.copyWith(
              color: isListening
                  ? const Color(0xFFE53935)
                  : appColors.textSecondary,
            ),
          ),
        ),
        if (widget.recognizedText.isNotEmpty) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: appColors.primary.withOpacity(0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              widget.recognizedText,
              textAlign: TextAlign.center,
              style: TextStyles.font14BlackMedium.copyWith(
                color: appColors.primary,
              ),
            ),
          ),
        ],
      ],
    );
  }

  String _getStatusText() {
    switch (widget.status) {
      case VoiceInputStatus.listening:
        return 'جاري الاستماع...';
      case VoiceInputStatus.error:
        return 'حدث خطأ، حاول مرة أخرى';
      case VoiceInputStatus.done:
        return 'تم التعرف على الكلام';
      case VoiceInputStatus.processing:
        return 'جاري المعالجة...';
      case VoiceInputStatus.idle:
        return 'اضغط للتحدث';
    }
  }
}
