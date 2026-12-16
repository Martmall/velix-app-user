import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

enum VelixButtonKind { filled, outlined, quiet }

/// The Velix buttons (DESIGN.md "Buttons"): 52px, 12px radius, full width by default.
///
/// - filled: bright orange with a navy label and navy brand dot on light screens. One per screen: the next step.
/// - outlined: secondary actions.
/// - quiet: a text action in copper ("See all", "Resend code").
///
/// Labels shrink rather than overflow, so long translations and large text sizes still fit.
class VelixButton extends StatelessWidget {
  const VelixButton(
    this.label, {
    super.key,
    required this.onPressed,
    this.kind = VelixButtonKind.filled,
    this.icon,
    this.busy = false,
    this.expand = true,
    this.destructive = false,
  });

  const VelixButton.outlined(
    this.label, {
    super.key,
    required this.onPressed,
    this.icon,
    this.busy = false,
    this.expand = true,
    this.destructive = false,
  }) : kind = VelixButtonKind.outlined;

  const VelixButton.quiet(
    this.label, {
    super.key,
    required this.onPressed,
    this.icon,
    this.busy = false,
    this.expand = false,
    this.destructive = false,
  }) : kind = VelixButtonKind.quiet;

  final String label;
  final VoidCallback? onPressed;
  final VelixButtonKind kind;
  final IconData? icon;
  final bool busy;
  final bool expand;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final light = Theme.of(context).brightness == Brightness.light;
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(VelixRadius.control));
    final action = busy ? null : onPressed;

    Widget content(Color color) {
      if (busy) {
        return SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: color));
      }
      final showDot = kind == VelixButtonKind.filled && light && icon == null && !destructive && onPressed != null;
      return FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showDot) ...[
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 10),
            ],
            if (icon != null) ...[Icon(icon, size: 20, color: color), const SizedBox(width: 8)],
            Text(label, maxLines: 1),
          ],
        ),
      );
    }

    final Widget button;
    switch (kind) {
      case VelixButtonKind.filled:
        final bg = destructive ? scheme.error : VelixColors.of(context).action;
        final fg = destructive ? scheme.onError : VelixColors.of(context).onAction;
        button = FilledButton(
          onPressed: action,
          style: FilledButton.styleFrom(
            backgroundColor: bg,
            foregroundColor: fg,
            disabledBackgroundColor: scheme.surfaceContainerHigh,
            disabledForegroundColor: scheme.onSurfaceVariant,
            minimumSize: const Size(64, 52),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            textStyle: text.titleMedium,
            shape: shape,
          ),
          child: content(fg),
        );
      case VelixButtonKind.outlined:
        final fg = destructive ? scheme.error : scheme.onSurface;
        button = OutlinedButton(
          onPressed: action,
          style: OutlinedButton.styleFrom(
            foregroundColor: fg,
            side: BorderSide(color: destructive ? scheme.error : scheme.outline),
            minimumSize: const Size(64, 52),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            textStyle: text.titleMedium,
            shape: shape,
          ),
          child: content(fg),
        );
      case VelixButtonKind.quiet:
        final fg = destructive ? scheme.error : scheme.secondary;
        button = TextButton(
          onPressed: action,
          style: TextButton.styleFrom(
            foregroundColor: fg,
            minimumSize: const Size(48, 48),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            textStyle: text.labelLarge,
          ),
          child: content(fg),
        );
    }
    return expand && kind != VelixButtonKind.quiet ? SizedBox(width: double.infinity, child: button) : button;
  }
}

/// The bottom dock (DESIGN.md "Layout"): holds the screen's one next step above the gesture
/// bar, fading from the page ground. Put it in `Scaffold.bottomNavigationBar`.
class VelixDock extends StatelessWidget {
  const VelixDock({super.key, required this.child, this.above});

  /// Usually a filled [VelixButton].
  final Widget child;

  /// Optional line above the button (a total, a note).
  final Widget? above;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + MediaQuery.paddingOf(context).bottom),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [if (above != null) ...[above!, const SizedBox(height: 10)], child],
      ),
    );
  }
}

/// A 48px round icon button; on photos it gets the 92% paper disc (DESIGN.md "icon-button-on-photo").
class VelixIconButton extends StatelessWidget {
  const VelixIconButton(this.icon, {super.key, required this.onPressed, required this.tooltip, this.onPhoto = false, this.color});

  final IconData icon;
  final VoidCallback? onPressed;
  final String tooltip;
  final bool onPhoto;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      icon: Icon(icon, size: 22, color: color ?? (onPhoto ? VelixPalette.ink : scheme.onSurface)),
      style: IconButton.styleFrom(
        fixedSize: const Size(48, 48),
        backgroundColor: onPhoto ? VelixPalette.paper.withValues(alpha: 0.92) : null,
      ),
    );
  }
}
