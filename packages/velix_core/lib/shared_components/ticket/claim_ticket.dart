import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/velix_colors.dart';
import '../../theme/velix_palette.dart';
import '../../theme/velix_typography.dart';

/// The claim ticket and its parts (DESIGN.md, "Claim Ticket (signature)"). The booking is a
/// claim ticket: paper on the stone ground, a dashed perforation with stone notches, a brass
/// claim-number tag, facts, and prices that add up to what the button charges. Colours come from
/// the theme roles, so the same widgets work in the night scheme.

/// The paper body. [lifted] only when it is the object the renter "holds" on that screen.
class ClaimTicket extends StatelessWidget {
  final List<Widget> children;
  final bool lifted;

  const ClaimTicket({super.key, required this.children, this.lifted = false});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: VelixSpacing.ticketInset),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(VelixRadius.card),
        boxShadow: lifted ? VelixShadows.ticketLift : null,
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
    );
  }
}

/// A padded section inside a ticket.
class TicketSection extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;

  const TicketSection({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(VelixSpacing.ticketPad, 16, VelixSpacing.ticketPad, 14),
  });

  @override
  Widget build(BuildContext context) => Padding(padding: padding, child: child);
}

/// Dashed hairline with a 20px stone notch punched at each end, half outside the ticket.
class TicketPerforation extends StatelessWidget {
  const TicketPerforation({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 20,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: VelixSpacing.ticketInset),
            child: CustomPaint(size: const Size(double.infinity, 2), painter: _DashPainter(scheme.outlineVariant)),
          ),
          Positioned(left: -10, child: _Notch(color: scheme.surface)),
          Positioned(right: -10, child: _Notch(color: scheme.surface)),
        ],
      ),
    );
  }
}

class _Notch extends StatelessWidget {
  final Color color;
  const _Notch({required this.color});

  @override
  Widget build(BuildContext context) =>
      Container(width: 20, height: 20, decoration: BoxDecoration(color: color, shape: BoxShape.circle));
}

class _DashPainter extends CustomPainter {
  final Color color;
  _DashPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2;
    const dash = 6.0, gap = 5.0;
    for (double x = 0; x < size.width; x += dash + gap) {
      canvas.drawLine(Offset(x, 1), Offset((x + dash).clamp(0, size.width), 1), paint);
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => old.color != color;
}

/// The mono claim number in brass on brass-soft. Tapping copies it.
class ClaimNumberTag extends StatelessWidget {
  final String number;
  const ClaimNumberTag(this.number, {super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: 'Booking number $number. Tap to copy.',
      child: InkWell(
        borderRadius: BorderRadius.circular(VelixRadius.tag),
        onTap: () {
          Clipboard.setData(ClipboardData(text: number));
          ScaffoldMessenger.maybeOf(context)
            ?..hideCurrentSnackBar()
            ..showSnackBar(const SnackBar(content: Text('Booking number copied'), duration: Duration(seconds: 2)));
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            color: scheme.tertiaryContainer,
            borderRadius: BorderRadius.circular(VelixRadius.tag),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(number, style: VelixTypography.dataSmall.copyWith(color: scheme.onTertiaryContainer)),
              const SizedBox(width: 6),
              Icon(Icons.copy_rounded, size: 12, color: scheme.onTertiaryContainer),
            ],
          ),
        ),
      ),
    );
  }
}

/// Two columns of label-over-value facts.
class TicketFacts extends StatelessWidget {
  final List<(String label, String value)> facts;
  const TicketFacts(this.facts, {super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - 14) / 2;
        return Wrap(
          spacing: 14,
          runSpacing: 12,
          children: [
            for (final (label, value) in facts)
              SizedBox(
                width: width,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: text.labelMedium),
                    const SizedBox(height: 2),
                    Text(value, style: text.titleSmall),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Label left, mono amount right. [total] draws the 1.5px ink rule above and bolds the line.
class PriceLine extends StatelessWidget {
  final String label;
  final String amount;
  final bool total;
  final bool muted;

  const PriceLine(this.label, this.amount, {super.key, this.total = false, this.muted = false});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final base = total
        ? text.titleMedium!.copyWith(fontWeight: FontWeight.w800)
        : text.bodySmall!.copyWith(color: muted ? scheme.onSurfaceVariant : scheme.onSurface);
    final row = Padding(
      padding: EdgeInsets.symmetric(vertical: total ? 8 : 3),
      child: Row(
        children: [
          Expanded(child: Text(label, style: base)),
          Text(amount, style: VelixTypography.number(base, weight: total ? FontWeight.w700 : FontWeight.w600)),
        ],
      ),
    );
    if (!total) return row;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 6),
        Container(height: 1.5, color: scheme.onSurface),
        row,
      ],
    );
  }
}

enum BannerTone { success, warning, alert, neutral }

/// States the server's state plainly: holds, deadlines, outcomes.
class VelixBanner extends StatelessWidget {
  final BannerTone tone;
  final IconData icon;
  final String title;
  final String? body;
  final Widget? trailing;

  const VelixBanner({
    super.key,
    required this.tone,
    required this.icon,
    required this.title,
    this.body,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = VelixColors.of(context);
    final text = Theme.of(context).textTheme;
    final (bg, fg) = switch (tone) {
      BannerTone.success => (colors.successContainer, colors.onSuccessContainer),
      BannerTone.warning => (colors.warningContainer, colors.onWarningContainer),
      BannerTone.alert => (scheme.errorContainer, scheme.onErrorContainer),
      BannerTone.neutral => (scheme.surfaceContainer, scheme.onSurface),
    };
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: VelixSpacing.gutter),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(VelixRadius.control)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: fg),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: text.titleSmall!.copyWith(fontSize: 15, color: fg)),
                if (body != null) ...[
                  const SizedBox(height: 2),
                  Text(body!, style: text.bodyMedium!.copyWith(color: fg)),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 12), trailing!],
        ],
      ),
    );
  }
}

enum TicketStep { done, current, upcoming }

/// The booking's progress: done steps in green, the current one in copper.
class StepList extends StatelessWidget {
  final List<(String title, String? subtitle, TicketStep state)> steps;
  const StepList(this.steps, {super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = VelixColors.of(context);
    final text = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: VelixSpacing.gutter),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(VelixRadius.card),
      ),
      child: Column(
        children: [
          for (var i = 0; i < steps.length; i++) ...[
            if (i > 0) Divider(height: 1, color: scheme.outlineVariant),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Row(
                children: [
                  _dot(steps[i].$3, i + 1, scheme, colors),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          steps[i].$1,
                          style: text.titleSmall!.copyWith(
                            color: steps[i].$3 == TicketStep.upcoming ? scheme.onSurfaceVariant : scheme.onSurface,
                          ),
                        ),
                        if (steps[i].$2 != null) Text(steps[i].$2!, style: text.bodySmall!.copyWith(color: scheme.onSurfaceVariant)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _dot(TicketStep state, int n, ColorScheme scheme, VelixColors colors) {
    final (bg, fg) = switch (state) {
      TicketStep.done => (colors.successContainer, colors.success),
      TicketStep.current => (scheme.secondary, scheme.onSecondary),
      TicketStep.upcoming => (scheme.surfaceContainer, scheme.onSurfaceVariant),
    };
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      alignment: Alignment.center,
      child: state == TicketStep.done
          ? Icon(Icons.check, size: 16, color: fg)
          : Text('$n', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: fg)),
    );
  }
}

/// The one filled ink action, docked at the bottom, with the copper brand dot on light screens.
class VelixDockButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool busy;

  const VelixDockButton({super.key, required this.label, required this.onPressed, this.busy = false});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final light = Theme.of(context).brightness == Brightness.light;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [scheme.surface, scheme.surface.withValues(alpha: 0)],
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 52,
          width: double.infinity,
          child: FilledButton(
            onPressed: busy ? null : onPressed,
            style: FilledButton.styleFrom(
              backgroundColor: scheme.primary,
              foregroundColor: scheme.onPrimary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(VelixRadius.control)),
              textStyle: Theme.of(context).textTheme.titleMedium,
            ),
            child: busy
                ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: scheme.onPrimary))
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (light) ...[
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(color: VelixPalette.copper, shape: BoxShape.circle),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// Formats naira the way every price on the ticket reads: ₦45,000 (kobo only when present).
String formatNaira(num amount) {
  final whole = amount.truncate();
  final kobo = ((amount - whole).abs() * 100).round();
  final digits = whole.abs().toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
  return '${amount < 0 ? '-' : ''}₦$digits${kobo > 0 ? '.${kobo.toString().padLeft(2, '0')}' : ''}';
}

/// "BK-1A2B3C": the booking reference format the backend uses in message threads.
String bookingReference(String id) =>
    'BK-${(id.length > 6 ? id.substring(id.length - 6) : id).toUpperCase()}';
