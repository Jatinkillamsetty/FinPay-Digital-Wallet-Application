import 'package:flutter/material.dart';

/// Accessible card container respecting Light, Dark, and WCAG AAA border rules.
class FinPaySurface extends StatelessWidget {
  const FinPaySurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.radius = 22,
    this.color,
    this.borderColor,
    this.onTap,
    this.semanticLabel,
    this.selected = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? color;
  final Color? borderColor;
  final VoidCallback? onTap;
  final String? semanticLabel;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final content = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? scheme.surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: borderColor ?? scheme.outline,
          width: scheme.outline == Colors.white ? 2 : 1,
        ),
      ),
      child: child,
    );

    if (onTap == null) {
      return semanticLabel != null
          ? Semantics(
              label: semanticLabel,
              container: true,
              excludeSemantics: true,
              child: content,
            )
          : content;
    }

    return Semantics(
      label: semanticLabel,
      button: true,
      selected: selected,
      excludeSemantics: semanticLabel != null,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(radius),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(radius),
          child: content,
        ),
      ),
    );
  }
}

/// Accessible quick action pill/circle button with >=48dp touch target.
class FinPayQuickAction extends StatelessWidget {
  const FinPayQuickAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.accentColor,
    this.large = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final Color? accentColor;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = accentColor ?? scheme.primary;
    final size = large ? 60.0 : 52.0;

    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  color: color.withAlpha(28),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: color.withAlpha(110)),
                ),
                child: Icon(icon, color: color, size: large ? 26 : 22),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: scheme.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
