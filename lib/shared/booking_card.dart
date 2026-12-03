import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:velix_core/velix_core.dart';

import '../core/routing/routes.dart';
import 'car_filters.dart';

/// Status colour for a booking: amber when the customer must act, green when it's going ahead,
/// neutral while waiting or once it's over.
VelixTagTone bookingTone(BookingStatus s) => switch (s) {
      BookingStatus.awaitingPayment => VelixTagTone.warning,
      BookingStatus.confirmed || BookingStatus.active || BookingStatus.completed => VelixTagTone.success,
      BookingStatus.awaitingPartner => VelixTagTone.brand,
      _ => VelixTagTone.neutral,
    };

/// What tapping the booking leads to, in the customer's words.
String bookingNextStep(BookingStatus s) => switch (s) {
      BookingStatus.awaitingPayment => 'Pay to confirm',
      BookingStatus.awaitingPartner => 'Waiting for the partner',
      BookingStatus.active => 'View trip',
      BookingStatus.completed => 'View receipt',
      _ => 'View booking',
    };

/// A compact booking ticket: photo, status, car, dates, booking number and total.
class BookingCard extends StatelessWidget {
  const BookingCard({super.key, required this.booking, this.showNextStep = true});

  final BookingModel booking;
  final bool showNextStep;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final muted = text.bodySmall!.copyWith(color: scheme.onSurfaceVariant);
    return Material(
      color: scheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(VelixRadius.card),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push(AppRoutes.bookingDetailFor(booking.id), extra: booking),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CarPhoto(booking.carImage, width: 80, height: 60),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        VelixTag(booking.status.label, tone: bookingTone(booking.status)),
                        const SizedBox(height: 6),
                        Text(booking.carName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.titleSmall!.copyWith(fontSize: 15)),
                        const SizedBox(height: 2),
                        VelixNum('${shortDate(booking.startDate)} – ${shortDate(booking.endDate)}',
                            style: muted, weight: FontWeight.w500),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Divider(height: 1, color: scheme.outlineVariant),
              const SizedBox(height: 10),
              Row(
                children: [
                  ClaimNumberTag(bookingReference(booking.id)),
                  const Spacer(),
                  if (showNextStep && !booking.status.isClosed)
                    Text(bookingNextStep(booking.status), style: text.labelLarge!.copyWith(color: scheme.secondary))
                  else
                    VelixNum(formatNaira(booking.totalPrice), style: text.titleSmall, weight: FontWeight.w700),
                  const SizedBox(width: 2),
                  Icon(Icons.chevron_right_rounded, size: 20, color: scheme.onSurfaceVariant),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
