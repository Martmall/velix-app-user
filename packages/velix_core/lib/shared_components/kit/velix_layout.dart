import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/app_theme.dart';

/// The theme for anything drawn on a navy plate (top bar, header band): white type, muted
/// light grey for secondary text, orange for quiet actions and the tab indicator.
ThemeData velixPlateTheme(BuildContext context) {
  final theme = Theme.of(context);
  final v = VelixColors.of(context);
  return theme.copyWith(
    colorScheme: theme.colorScheme.copyWith(
      onSurface: v.onVault,
      onSurfaceVariant: v.onVaultMuted,
      secondary: v.action,
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: v.action, textStyle: theme.textTheme.labelLarge),
    ),
    iconButtonTheme: IconButtonThemeData(style: IconButton.styleFrom(foregroundColor: v.onVault)),
    tabBarTheme: theme.tabBarTheme.copyWith(
      labelColor: v.onVault,
      unselectedLabelColor: v.onVaultMuted,
      indicatorColor: v.action,
      dividerColor: Colors.transparent,
    ),
  );
}

/// The top app bar (DESIGN.md "Navigation"): 64px, title-large, a back button when there is
/// somewhere to go back to, trailing actions. A navy plate with white type (16 Dec 2026).
class VelixTopBar extends StatelessWidget implements PreferredSizeWidget {
  const VelixTopBar({super.key, this.title, this.actions = const [], this.onBack, this.showBack, this.bottom});

  final String? title;
  final List<Widget> actions;
  final VoidCallback? onBack;

  /// Defaults to "if the navigator can pop".
  final bool? showBack;
  final PreferredSizeWidget? bottom;

  @override
  Size get preferredSize => Size.fromHeight(64 + (bottom?.preferredSize.height ?? 0));

  @override
  Widget build(BuildContext context) {
    final canBack = showBack ?? (onBack != null || Navigator.of(context).canPop());
    final v = VelixColors.of(context);
    return Theme(
      data: velixPlateTheme(context),
      child: AppBar(
        backgroundColor: v.vault,
        foregroundColor: v.onVault,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        titleTextStyle: Theme.of(context).textTheme.titleLarge!.copyWith(color: v.onVault),
        automaticallyImplyLeading: false,
        leading: canBack
            ? IconButton(
                tooltip: 'Back',
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: onBack ?? () => Navigator.of(context).maybePop(),
              )
            : null,
        title: title == null ? null : Text(title!),
        actions: [...actions, const SizedBox(width: 4)],
        bottom: bottom,
      ),
    );
  }
}

/// The navy header plate of a hub screen (Bookings, Account, Earnings…): runs up under the
/// status bar, with a large white title, an optional trailing action and an optional strip
/// underneath (tabs, a balance). Put it above the scrolling content, not inside it, and use
/// `SafeArea(top: false)` around the screen so the plate reaches the top edge.
class VelixHeaderBand extends StatelessWidget {
  const VelixHeaderBand(this.title, {super.key, this.subtitle, this.trailing, this.bottom});

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final v = VelixColors.of(context);
    final text = Theme.of(context).textTheme;
    final top = MediaQuery.viewPaddingOf(context).top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Theme(
        data: velixPlateTheme(context),
        child: Material(
          color: v.vault,
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, top + 16, 12, bottom == null ? 20 : 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(title, style: text.headlineMedium!.copyWith(color: v.onVault)),
                    ),
                    if (trailing != null) trailing!,
                  ],
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 6),
                  Text(subtitle!, style: text.bodyMedium!.copyWith(color: v.onVaultMuted)),
                ],
                if (bottom != null) ...[const SizedBox(height: 12), bottom!],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A large page heading for hub screens (Explore, Bookings, Account) and first-run screens.
class VelixPageTitle extends StatelessWidget {
  const VelixPageTitle(this.title, {super.key, this.subtitle, this.padding = const EdgeInsets.fromLTRB(16, 8, 16, 16)});

  final String title;
  final String? subtitle;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: text.headlineMedium),
          if (subtitle != null) ...[
            const SizedBox(height: 6),
            Text(subtitle!, style: text.bodyMedium!.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
          ],
        ],
      ),
    );
  }
}

/// A section with a heading and an optional copper action on the right ("See all").
class VelixSection extends StatelessWidget {
  const VelixSection(
      {super.key, required this.title, required this.child, this.action, this.onAction, this.padChild = true});

  final String title;
  final Widget child;
  final String? action;
  final VoidCallback? onAction;

  /// Pads the child to the 16px gutter; turn off for edge-to-edge carousels.
  final bool padChild;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 4, 8),
          child: Row(
            children: [
              Expanded(child: Text(title, style: text.titleMedium!.copyWith(fontWeight: FontWeight.w800))),
              if (action != null)
                TextButton(
                  onPressed: onAction,
                  style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.secondary),
                  child: Text(action!),
                ),
            ],
          ),
        ),
        if (padChild) Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: child) else child,
      ],
    );
  }
}

/// Rows on one paper card with hairlines between them (settings, menus, facts).
class VelixGroup extends StatelessWidget {
  const VelixGroup({super.key, required this.children, this.margin = const EdgeInsets.symmetric(horizontal: 16)});

  final List<Widget> children;
  final EdgeInsets margin;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // A Material (not a decorated box) so rows' tap ripples show on the paper.
    return Padding(
      padding: margin,
      child: Material(
        color: scheme.surfaceContainerLowest,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(VelixRadius.card),
          side: BorderSide(color: scheme.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) Divider(height: 1, indent: 16, endIndent: 16, color: scheme.outlineVariant),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}

/// One row: icon, title, optional detail line, and a trailing value or chevron. 56px minimum.
class VelixRow extends StatelessWidget {
  const VelixRow({
    super.key,
    required this.title,
    this.icon,
    this.subtitle,
    this.value,
    this.trailing,
    this.onTap,
    this.destructive = false,
    this.chevron,
  });

  final String title;
  final IconData? icon;
  final String? subtitle;

  /// A short value on the right (in mono if it's a number you pass through [VelixNum]).
  final String? value;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool destructive;

  /// Defaults to showing a chevron when the row is tappable.
  final bool? chevron;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final fg = destructive ? scheme.error : scheme.onSurface;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              if (icon != null) ...[
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: destructive ? scheme.errorContainer : scheme.surfaceContainer,
                    borderRadius: BorderRadius.circular(VelixRadius.strip),
                  ),
                  child: Icon(icon, size: 20, color: destructive ? scheme.error : scheme.onSurface),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: text.titleSmall!.copyWith(fontSize: 15, color: fg)),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(subtitle!, style: text.bodySmall!.copyWith(color: scheme.onSurfaceVariant)),
                    ],
                  ],
                ),
              ),
              if (value != null) ...[
                const SizedBox(width: 8),
                Text(value!, style: text.bodyMedium!.copyWith(color: scheme.onSurfaceVariant)),
              ],
              if (trailing != null) ...[const SizedBox(width: 8), trailing!],
              if (chevron ?? (onTap != null && trailing == null)) ...[
                const SizedBox(width: 4),
                Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Counted things (money, times, codes) in Red Hat Mono at the surrounding size
/// (DESIGN.md "The Counted, Not Typed Rule").
class VelixNum extends StatelessWidget {
  const VelixNum(this.value, {super.key, this.style, this.weight = FontWeight.w600, this.color});

  final String value;
  final TextStyle? style;
  final FontWeight weight;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final base = style ?? DefaultTextStyle.of(context).style;
    return Text(
      value,
      maxLines: 1,
      softWrap: false,
      style: base.copyWith(
        fontFamily: VelixTypography.data,
        fontFamilyFallback: VelixTypography.fallback,
        fontWeight: weight,
        fontFeatures: const [FontFeature.tabularFigures()],
        color: color,
      ),
    );
  }
}

/// A small status pill: success, warning, alert, neutral, or brand (copper: current/selected).
enum VelixTagTone { success, warning, alert, neutral, brand, proof }

class VelixTag extends StatelessWidget {
  const VelixTag(this.label, {super.key, this.tone = VelixTagTone.neutral, this.icon});

  final String label;
  final VelixTagTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final v = VelixColors.of(context);
    final (bg, fg) = switch (tone) {
      VelixTagTone.success => (v.successContainer, v.onSuccessContainer),
      VelixTagTone.warning => (v.warningContainer, v.onWarningContainer),
      VelixTagTone.alert => (scheme.errorContainer, scheme.onErrorContainer),
      VelixTagTone.neutral => (scheme.surfaceContainer, scheme.onSurfaceVariant),
      VelixTagTone.brand => (scheme.secondaryContainer, scheme.onSecondaryContainer),
      VelixTagTone.proof => (scheme.tertiaryContainer, scheme.onTertiaryContainer),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(VelixRadius.tag)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 14, color: fg), const SizedBox(width: 4)],
          Text(label, style: Theme.of(context).textTheme.labelMedium!.copyWith(color: fg)),
        ],
      ),
    );
  }
}

/// Initials (or a photo) in a circle.
class VelixAvatar extends StatelessWidget {
  const VelixAvatar({super.key, required this.name, this.imageUrl, this.size = 48});

  final String name;
  final String? imageUrl;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final initials =
        name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).take(2).map((p) => p[0].toUpperCase()).join();
    final url = imageUrl;
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: scheme.secondaryContainer, shape: BoxShape.circle),
      alignment: Alignment.center,
      child: url != null && url.startsWith('http')
          ? Image.network(url,
              width: size, height: size, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _initials(context, initials))
          : _initials(context, initials),
    );
  }

  Widget _initials(BuildContext context, String initials) => Text(
        initials.isEmpty ? '?' : initials,
        style: Theme.of(context).textTheme.titleMedium!.copyWith(
              fontSize: size * 0.36,
              color: Theme.of(context).colorScheme.onSecondaryContainer,
              fontWeight: FontWeight.w800,
            ),
      );
}
