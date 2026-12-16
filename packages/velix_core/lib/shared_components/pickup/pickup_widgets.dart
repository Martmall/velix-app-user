import 'package:flutter/material.dart';

import '../../models/pickup_model.dart';
import '../../theme/app_theme.dart';
import '../ticket/claim_ticket.dart';
import '../time/countdown.dart';

/// Where the handover is, for both sides: photos, inspection, signature, code.
class PickupProgress extends StatelessWidget {
  const PickupProgress({super.key, required this.session, required this.forCustomer});

  final PickupSession? session;
  final bool forCustomer;

  @override
  Widget build(BuildContext context) {
    final s = session?.status;
    final rank = switch (s) {
      null || PickupStatus.cancelled => 0,
      PickupStatus.open => 0,
      PickupStatus.inspected => 2,
      PickupStatus.signed => 3,
      PickupStatus.completed => 4,
    };
    TicketStep at(int i) => i < rank ? TicketStep.done : (i == rank ? TicketStep.current : TicketStep.upcoming);
    final photos = session == null ? null : '${session!.photosTaken} of ${session!.requiredPhotos.length} taken';
    return StepList([
      ('Photos of the car', photos, s == PickupStatus.open && session!.allPhotosTaken ? TicketStep.done : at(0)),
      ('Inspection', forCustomer ? 'The partner checks the car with you' : 'Mileage, fuel and checks', s == PickupStatus.open && session!.allPhotosTaken ? TicketStep.current : at(1)),
      ('Customer signs', forCustomer ? 'You read and sign the agreement' : 'In their app', at(2)),
      ('Pickup code', forCustomer ? 'Show it to the partner' : 'The customer shows you their code', at(3)),
    ]);
  }
}

/// One photo slot: the photo if taken, else a camera prompt.
class PickupPhotoTile extends StatelessWidget {
  const PickupPhotoTile({super.key, required this.angle, this.photo, this.onTap, this.busy = false});

  final String angle;
  final PickupPhoto? photo;
  final VoidCallback? onTap;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final v = VelixColors.of(context);
    final text = Theme.of(context).textTheme;
    final taken = photo != null;
    return Semantics(
      button: onTap != null,
      label: '${pickupAngleLabel(angle)}${taken ? ', taken' : ', not taken yet'}',
      child: Material(
        color: taken ? v.vault : scheme.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(VelixRadius.card),
          side: taken ? BorderSide.none : BorderSide(color: onTap == null ? scheme.outlineVariant : scheme.outline, width: 1.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: busy ? null : onTap,
          child: AspectRatio(
            aspectRatio: 4 / 3,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (photo?.url != null)
                  Image.network(photo!.url!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox()),
                if (!taken)
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(onTap == null ? Icons.hourglass_empty_rounded : Icons.photo_camera_outlined,
                          size: 28, color: onTap == null ? scheme.onSurfaceVariant : scheme.onSurface),
                      const SizedBox(height: 6),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Text(pickupAngleLabel(angle),
                            textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: text.titleSmall),
                      ),
                      if (onTap == null)
                        Text('Not taken yet', style: text.bodySmall!.copyWith(color: scheme.onSurfaceVariant)),
                    ],
                  )
                else
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Container(
                      color: v.vault.withValues(alpha: 0.85),
                      padding: const EdgeInsets.fromLTRB(10, 6, 8, 6),
                      child: Row(
                        children: [
                          Icon(Icons.check_circle, size: 16, color: v.action),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(pickupAngleLabel(angle),
                                maxLines: 1, overflow: TextOverflow.ellipsis, style: text.labelMedium!.copyWith(color: v.onVault)),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (busy) const ColoredBox(color: Color(0x6614213D), child: Center(child: CircularProgressIndicator())),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Every required photo in a two-column grid.
class PickupPhotoGrid extends StatelessWidget {
  const PickupPhotoGrid({super.key, required this.session, this.onTake, this.busyAngle});

  final PickupSession session;
  final ValueChanged<String>? onTake;
  final String? busyAngle;

  @override
  Widget build(BuildContext context) {
    final angles = session.requiredPhotos;
    return LayoutBuilder(builder: (context, box) {
      final width = (box.maxWidth - 12) / 2;
      return Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          for (final a in angles)
            SizedBox(
              width: width,
              child: PickupPhotoTile(
                angle: a,
                photo: session.photoFor(a),
                busy: busyAngle == a,
                onTap: onTake == null ? null : () => onTake!(a),
              ),
            ),
        ],
      );
    });
  }
}

/// The saved inspection: mileage, fuel, and each check.
class PickupInspectionSummary extends StatelessWidget {
  const PickupInspectionSummary({super.key, required this.session});

  final PickupSession session;

  @override
  Widget build(BuildContext context) {
    final inspection = session.inspection;
    if (inspection == null) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    final v = VelixColors.of(context);
    final text = Theme.of(context).textTheme;
    return ClaimTicket(
      children: [
        TicketSection(
          child: TicketFacts([
            ('Mileage', '${_thousands(inspection.odometerKm)} km'),
            ('Fuel', fuelLabel(inspection.fuelEighths)),
          ]),
        ),
        const TicketPerforation(),
        TicketSection(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final item in session.checklistItems) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        (inspection.checklist[item.key]?.ok ?? true) ? Icons.check_circle : Icons.error,
                        size: 20,
                        color: (inspection.checklist[item.key]?.ok ?? true) ? v.success : scheme.error,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.label, style: text.bodyMedium),
                            if (inspection.checklist[item.key]?.ok == false)
                              Text(inspection.checklist[item.key]?.note ?? 'Not OK',
                                  style: text.bodySmall!.copyWith(color: scheme.error, fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if ((inspection.conditionNotes ?? '').isNotEmpty) ...[
                const SizedBox(height: 8),
                Text('Partner\'s notes', style: text.labelMedium!.copyWith(color: scheme.onSurfaceVariant)),
                const SizedBox(height: 2),
                Text(inspection.conditionNotes!, style: text.bodyMedium),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

String _thousands(int n) => n.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');

/// The customer's pickup code, on the navy stub: big digits, the time left, a new one when it runs out.
class PickupCodeStub extends StatelessWidget {
  const PickupCodeStub({super.key, required this.code, required this.onExpired, required this.onRenew, this.renewing = false});

  final PickupCode? code;
  final VoidCallback onExpired;
  final VoidCallback onRenew;
  final bool renewing;

  @override
  Widget build(BuildContext context) {
    final v = VelixColors.of(context);
    final text = Theme.of(context).textTheme;
    return Container(
      decoration: BoxDecoration(color: v.vault, borderRadius: BorderRadius.circular(VelixRadius.card)),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      child: Countdown(
        until: code?.expiresAt,
        onDone: onExpired,
        builder: (left) {
          final live = code != null && left != null && left > Duration.zero;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('YOUR PICKUP CODE', style: VelixTypography.dataSmall.copyWith(color: v.onVaultMuted)),
              const SizedBox(height: 10),
              if (live)
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${code!.code.substring(0, 3)} ${code!.code.substring(3)}',
                    style: VelixTypography.dataLarge.copyWith(color: v.onVault),
                    semanticsLabel: code!.code.split('').join(' '),
                  ),
                )
              else
                Text(code == null ? 'Get your code when you\'re with the partner.' : 'This code has expired.',
                    style: text.titleMedium!.copyWith(color: v.onVault)),
              const SizedBox(height: 10),
              Row(
                children: [
                  if (live)
                    Expanded(
                      child: Text('Works once · ${formatDuration(left)} left',
                          style: text.bodySmall!.copyWith(color: v.onVaultMuted)),
                    )
                  else
                    const Spacer(),
                  FilledButton(
                    onPressed: renewing ? null : onRenew,
                    style: FilledButton.styleFrom(minimumSize: const Size(64, 44)),
                    child: renewing
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : Text(live ? 'New code' : 'Get a code'),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
