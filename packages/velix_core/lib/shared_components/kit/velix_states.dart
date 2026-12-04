import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import 'velix_buttons.dart';

/// Empty and error states: an icon, a plain sentence of what's going on, and what to do next.
class VelixStatePanel extends StatelessWidget {
  const VelixStatePanel({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
    this.onAction,
    this.error = false,
  });

  /// For a failed load: says so, with the server's message if there is one, and a retry.
  factory VelixStatePanel.error({Key? key, String? message, required VoidCallback onRetry}) => VelixStatePanel(
        key: key,
        icon: Icons.cloud_off_rounded,
        title: "Couldn't load this",
        message: message ?? 'Check your connection and try again.',
        action: 'Try again',
        onAction: onRetry,
        error: true,
      );

  final IconData icon;
  final String title;
  final String? message;
  final String? action;
  final VoidCallback? onAction;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    // Full width, so it sits centred even inside a left-aligned section.
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: error ? scheme.errorContainer : scheme.surfaceContainer,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 28, color: error ? scheme.error : scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          Text(title, textAlign: TextAlign.center, style: text.titleMedium),
          if (message != null) ...[
            const SizedBox(height: 6),
            Text(message!, textAlign: TextAlign.center, style: text.bodyMedium!.copyWith(color: scheme.onSurfaceVariant)),
          ],
          if (action != null && onAction != null) ...[
            const SizedBox(height: 20),
            VelixButton.outlined(action!, onPressed: onAction, expand: false),
          ],
        ],
      ),
    );
  }
}

/// A soft placeholder block while something loads.
class VelixSkeleton extends StatelessWidget {
  const VelixSkeleton({super.key, this.height = 16, this.width, this.radius = VelixRadius.control});

  final double height;
  final double? width;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: width,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// A list of placeholder rows shaped like car results.
class VelixListSkeleton extends StatelessWidget {
  const VelixListSkeleton({super.key, this.rows = 4});

  final int rows;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < rows; i++)
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Row(
              children: [
                VelixSkeleton(width: 112, height: 80, radius: VelixRadius.strip),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      VelixSkeleton(height: 16, width: 160),
                      SizedBox(height: 8),
                      VelixSkeleton(height: 12, width: 110),
                      SizedBox(height: 14),
                      VelixSkeleton(height: 14, width: 80),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
