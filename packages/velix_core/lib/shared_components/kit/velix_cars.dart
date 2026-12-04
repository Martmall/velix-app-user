import 'package:flutter/material.dart';

import '../../models/car_model.dart';
import '../../theme/app_theme.dart';
import '../ticket/claim_ticket.dart' show formatNaira;
import 'velix_layout.dart';

/// A car photo with a quiet placeholder while loading and when there's no photo.
class CarPhoto extends StatelessWidget {
  const CarPhoto(this.url, {super.key, this.width, this.height, this.radius = VelixRadius.strip, this.fit = BoxFit.cover});

  final String url;
  final double? width;
  final double? height;
  final double radius;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final placeholder = Container(
      width: width,
      height: height,
      color: scheme.surfaceContainer,
      alignment: Alignment.center,
      child: Icon(Icons.directions_car_outlined, color: scheme.onSurfaceVariant, size: 28),
    );
    final image = url.startsWith('http')
        ? Image.network(
            url,
            width: width,
            height: height,
            fit: fit,
            errorBuilder: (_, __, ___) => placeholder,
            loadingBuilder: (_, child, progress) => progress == null ? child : placeholder,
          )
        : url.startsWith('assets/')
            ? Image.asset(url, width: width, height: height, fit: fit, errorBuilder: (_, __, ___) => placeholder)
            : placeholder;
    return ClipRRect(borderRadius: BorderRadius.circular(radius), child: image);
  }
}

/// "★ 4.8 (36)" or "New" when there are no reviews yet.
class CarRating extends StatelessWidget {
  const CarRating(this.car, {super.key, this.style});

  final CarModel car;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final base = style ?? Theme.of(context).textTheme.bodySmall!;
    if (car.reviewsCount == 0) return Text('New', style: base.copyWith(color: scheme.onSurfaceVariant));
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.star_rounded, size: 15, color: scheme.tertiary),
        const SizedBox(width: 2),
        VelixNum(car.rating.toStringAsFixed(1), style: base, color: scheme.onSurface),
        Text(' (${car.reviewsCount})', style: base.copyWith(color: scheme.onSurfaceVariant)),
      ],
    );
  }
}

/// The day price: mono amount and "/day".
class CarDayPrice extends StatelessWidget {
  const CarDayPrice(this.amount, {super.key, this.large = false});

  final double amount;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        VelixNum(formatNaira(amount), style: large ? text.titleLarge : text.titleSmall, weight: FontWeight.w700),
        Text(' /day', style: text.bodySmall!.copyWith(color: scheme.onSurfaceVariant)),
      ],
    );
  }
}

/// The result row (DESIGN.md "Result row"): 112×80 photo beside the name, a meta line, the
/// rating and the day price. Lies flat on the ground.
class CarResultRow extends StatelessWidget {
  const CarResultRow({super.key, required this.car, required this.onTap, this.trailing});

  final CarModel car;
  final VoidCallback onTap;

  /// Optional action at the top right (a favourite toggle).
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final meta = [car.categoryLabel, car.transmission, if (car.seats > 0) '${car.seats} seats'].where((s) => s.isNotEmpty).join(' · ');
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(VelixRadius.card),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CarPhoto(car.imageUrl, width: 112, height: 80),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          car.year != null ? '${car.name} ${car.year}' : car.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: text.titleSmall!.copyWith(fontSize: 15),
                        ),
                      ),
                      if (trailing != null) trailing!,
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(meta, maxLines: 1, overflow: TextOverflow.ellipsis, style: text.bodySmall!.copyWith(color: scheme.onSurfaceVariant)),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Icon(Icons.place_outlined, size: 14, color: scheme.onSurfaceVariant),
                      const SizedBox(width: 2),
                      Expanded(
                        child: Text(car.location, maxLines: 1, overflow: TextOverflow.ellipsis, style: text.bodySmall!.copyWith(color: scheme.onSurfaceVariant)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  _RatingAndPrice(car),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A wider card for carousels on Explore: photo on top, name, meta, price.
class CarFeatureCard extends StatelessWidget {
  const CarFeatureCard({super.key, required this.car, required this.onTap, this.width = 260});

  final CarModel car;
  final VoidCallback onTap;
  final double width;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: width,
      child: Material(
        color: scheme.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(VelixRadius.card),
          side: BorderSide(color: scheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(aspectRatio: 16 / 10, child: CarPhoto(car.imageUrl, radius: 0)),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      car.year != null ? '${car.name} ${car.year}' : car.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleSmall!.copyWith(fontSize: 15),
                    ),
                    const SizedBox(height: 2),
                    Text(car.location, maxLines: 1, overflow: TextOverflow.ellipsis, style: text.bodySmall!.copyWith(color: scheme.onSurfaceVariant)),
                    const SizedBox(height: 10),
                    _RatingAndPrice(car),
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

/// Key facts as small icon + label pairs (transmission, seats, fuel).
class CarSpecChips extends StatelessWidget {
  const CarSpecChips(this.car, {super.key});

  final CarModel car;

  @override
  Widget build(BuildContext context) {
    final specs = <(IconData, String)>[
      if (car.transmission.isNotEmpty) (Icons.settings_outlined, car.transmission),
      if (car.seats > 0) (Icons.event_seat_outlined, '${car.seats} seats'),
      if (car.fuelType.isNotEmpty) (Icons.local_gas_station_outlined, car.fuelType),
      if (car.year != null) (Icons.calendar_today_outlined, '${car.year}'),
    ];
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final (icon, label) in specs)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(VelixRadius.chip),
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 16, color: scheme.onSurfaceVariant),
                const SizedBox(width: 6),
                Text(label, style: text.labelLarge),
              ],
            ),
          ),
      ],
    );
  }
}

/// Rating on the left, day price on the right; on a narrow phone at a large text size the price
/// shrinks to fit rather than overflowing.
class _RatingAndPrice extends StatelessWidget {
  const _RatingAndPrice(this.car);

  final CarModel car;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Flexible(
          child: Align(alignment: Alignment.centerLeft, child: FittedBox(fit: BoxFit.scaleDown, child: CarRating(car))),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Align(alignment: Alignment.centerRight, child: FittedBox(fit: BoxFit.scaleDown, child: CarDayPrice(car.pricePerDay))),
        ),
      ],
    );
  }
}
