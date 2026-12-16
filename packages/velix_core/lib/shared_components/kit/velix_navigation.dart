import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// One destination in the app's navigation bar.
class VelixDestination {
  const VelixDestination({required this.label, required this.icon, required this.selectedIcon});

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// The navigation bar (DESIGN.md "Navigation bar"): 80px on deep stone, a 64×32 copper-soft
/// indicator behind the active icon. The app shell owns it; screens never draw their own.
class VelixNavBar extends StatelessWidget {
  const VelixNavBar({super.key, required this.destinations, required this.selectedIndex, required this.onSelected});

  final List<VelixDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return NavigationBar(
      selectedIndex: selectedIndex,
      onDestinationSelected: onSelected,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      destinations: [
        for (final d in destinations)
          NavigationDestination(icon: Icon(d.icon), selectedIcon: Icon(d.selectedIcon), label: d.label),
      ],
    );
  }
}

/// The search sheet (DESIGN.md "Search sheet"): a paper card lifted off the ground, labelled
/// rows separated by hairlines, and the filled action forming its bottom edge.
class VelixSearchSheet extends StatelessWidget {
  const VelixSearchSheet({super.key, required this.rows, required this.actionLabel, required this.onAction});

  final List<VelixSearchRow> rows;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final light = Theme.of(context).brightness == Brightness.light;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(VelixRadius.card),
        boxShadow: light ? VelixShadows.ticketLift : null,
        border: light ? null : Border.all(color: scheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) Divider(height: 1, indent: 48, color: scheme.outlineVariant),
            rows[i],
          ],
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              onPressed: onAction,
              style: FilledButton.styleFrom(
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(VelixRadius.card)),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (light) ...[
                    Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(color: VelixColors.of(context).onAction, shape: BoxShape.circle)),
                    const SizedBox(width: 10),
                  ],
                  Text(actionLabel),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class VelixSearchRow extends StatelessWidget {
  const VelixSearchRow({super.key, required this.icon, required this.label, required this.value, this.onTap, this.placeholder = false});

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;

  /// Shows the value muted, as a prompt rather than a choice already made.
  final bool placeholder;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 60),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              Icon(icon, size: 20, color: scheme.onSurfaceVariant),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(label, style: text.labelMedium!.copyWith(color: scheme.onSurfaceVariant)),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleSmall!.copyWith(fontSize: 15, color: placeholder ? scheme.onSurfaceVariant : scheme.onSurface),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
