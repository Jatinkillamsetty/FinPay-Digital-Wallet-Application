import 'package:flutter/material.dart';
import '../../core/theme/finpay_colors.dart';

/// Pulsing real-time WebSocket connectivity badge with reduced-motion support.
class LiveStatusPill extends StatefulWidget {
  const LiveStatusPill({
    super.key,
    required this.isLive,
    this.reducedMotion = false,
    this.isDemo = false,
  });

  final bool isLive;
  final bool reducedMotion;
  final bool isDemo;

  @override
  State<LiveStatusPill> createState() => _LiveStatusPillState();
}

class _LiveStatusPillState extends State<LiveStatusPill>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void initState() {
    super.initState();
    if (!widget.reducedMotion) _controller.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(LiveStatusPill oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reducedMotion) {
      _controller.stop();
      _controller.value = 1;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.isDemo
        ? 'Demo Live'
        : widget.isLive
            ? 'Live Sync'
            : 'Offline';
    final dotColor = widget.isLive || widget.isDemo
        ? FinPayColors.emeraldBright
        : FinPayColors.warningDark;

    return Semantics(
      liveRegion: true,
      container: true,
      excludeSemantics: true,
      label: 'Wallet connection status: $label',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.white.withAlpha(22),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: Colors.white.withAlpha(40)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            AnimatedBuilder(
              animation: _controller,
              builder: (_, __) => Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: dotColor.withAlpha(
                    widget.reducedMotion ? 255 : (140 + (115 * _controller.value)).round(),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
