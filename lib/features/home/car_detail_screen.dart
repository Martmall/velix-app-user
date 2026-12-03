// The car page: the car's own photos full-bleed, a claim ticket overlapping them with the name,
// rating and key facts, then what's included, the partner, and how booking works. The dock
// carries the day price and the one next step, "Request booking".
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:velix_core/velix_core.dart';

import '../../core/routing/routes.dart';
import '../../providers/user_app_providers.dart';
import '../../shared/favorite_button.dart';

class CarDetailScreen extends ConsumerStatefulWidget {
  const CarDetailScreen({super.key, this.car});

  final CarModel? car;

  @override
  ConsumerState<CarDetailScreen> createState() => _CarDetailScreenState();
}

class _CarDetailScreenState extends ConsumerState<CarDetailScreen> {
  final _pages = PageController();
  int _photo = 0;

  static const _photoHeight = 300.0;
  static const _overlap = 40.0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.carListing);
    }
  }

  void _request(CarModel car) {
    if (ref.read(userAuthProvider).user == null) {
      AuthGateModal.show(
        context: context,
        title: 'Sign in to request this car',
        message:
            'Create an account or sign in to send ${car.name} a booking request. Nothing is charged until the partner accepts.',
        onSignIn: () => context.push(AppRoutes.signIn),
        onRegister: () => context.push(AppRoutes.createAccount),
      );
      return;
    }
    ref.read(bookingDraftProvider.notifier).selectCar(car);
    context.push(AppRoutes.bookingDateLocation);
  }

  @override
  Widget build(BuildContext context) {
    final car = widget.car ?? ref.watch(bookingDraftProvider).selectedCar;
    if (car == null) {
      return Scaffold(
        appBar: VelixTopBar(onBack: _back),
        body: const Center(
          child: VelixStatePanel(icon: Icons.directions_car_outlined, title: 'This car is no longer listed'),
        ),
      );
    }

    // Only the car's own photos: never stock pictures standing in for it.
    final photos = car.galleryImages.isNotEmpty ? car.galleryImages : [car.imageUrl];
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final topInset = MediaQuery.paddingOf(context).top;

    return Scaffold(
      bottomNavigationBar: VelixDock(
        child: Row(
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CarDayPrice(car.pricePerDay, large: true),
                Text('Plus service fee and VAT', style: text.bodySmall!.copyWith(color: scheme.onSurfaceVariant)),
              ],
            ),
            const SizedBox(width: 16),
            Expanded(child: VelixButton('Request booking', onPressed: car.isAvailable ? () => _request(car) : null)),
          ],
        ),
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // Photos, full-bleed.
                SizedBox(
                  height: _photoHeight + topInset,
                  child: PageView.builder(
                    controller: _pages,
                    itemCount: photos.length,
                    onPageChanged: (i) => setState(() => _photo = i),
                    itemBuilder: (_, i) =>
                        CarPhoto(photos[i], radius: 0, width: double.infinity, height: _photoHeight + topInset),
                  ),
                ),
                // Top scrim so the buttons stay legible on any photo (DESIGN.md "Elevation").
                IgnorePointer(
                  child: Container(
                    height: 110 + topInset,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x9E0A101E), Color(0x000A101E)],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: topInset + 8,
                  left: 8,
                  right: 8,
                  child: Row(
                    children: [
                      VelixIconButton(Icons.arrow_back_rounded, tooltip: 'Back', onPhoto: true, onPressed: _back),
                      const Spacer(),
                      FavoriteButton(carId: car.id, onPhoto: true),
                    ],
                  ),
                ),
                // The ticket, overlapping the photo by 40px; in the same stack so it paints on top.
                Padding(
                  padding: EdgeInsets.only(top: _photoHeight + topInset - _overlap),
                  child: ClaimTicket(
                    lifted: true,
                    children: [
                      TicketSection(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(car.year != null ? '${car.name} ${car.year}' : car.name, style: text.headlineSmall),
                            const SizedBox(height: 4),
                            Text(
                              [car.categoryLabel, car.location].where((s) => s.isNotEmpty).join(' · '),
                              style: text.bodySmall!.copyWith(color: scheme.onSurfaceVariant),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                CarRating(car, style: text.bodyMedium),
                                const Spacer(),
                                if (!car.isAvailable) const VelixTag('Not available now', tone: VelixTagTone.warning),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const TicketPerforation(),
                      TicketSection(
                        child: TicketFacts([
                          if (car.transmission.isNotEmpty) ('Transmission', car.transmission),
                          if (car.seats > 0) ('Seats', '${car.seats}'),
                          if (car.fuelType.isNotEmpty) ('Fuel', car.fuelType),
                          if (car.licensePlate != null && car.licensePlate!.isNotEmpty) ('Plate', car.licensePlate!),
                        ]),
                      ),
                    ],
                  ),
                ),
                if (photos.length > 1)
                  Positioned(
                    right: 16,
                    top: _photoHeight + topInset - _overlap - 40,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: VelixPalette.ink.withValues(alpha: 0.72),
                        borderRadius: BorderRadius.circular(VelixRadius.full),
                      ),
                      child: VelixNum(
                        '${_photo + 1}/${photos.length}',
                        style: text.labelMedium!.copyWith(color: VelixPalette.onInk),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if ((car.description ?? '').trim().isNotEmpty)
                    VelixSection(
                      title: 'About this car',
                      child: Text(car.description!.trim(), style: text.bodyMedium),
                    ),
                  if (car.features.isNotEmpty)
                    VelixSection(
                      title: "What's included",
                      child: Column(
                        children: [
                          for (final f in car.features)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                children: [
                                  Icon(Icons.check_circle_outline_rounded,
                                      size: 18, color: VelixColors.of(context).success),
                                  const SizedBox(width: 10),
                                  Expanded(child: Text(f, style: text.bodyMedium)),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  VelixSection(
                    title: 'Listed by',
                    padChild: false,
                    child: VelixGroup(
                      children: [
                        VelixRow(
                          title: car.partnerName.isNotEmpty ? car.partnerName : 'Velix partner',
                          subtitle: 'Accepts or declines your request, then hands the car over at pickup',
                          trailing: VelixAvatar(
                              name: car.partnerName.isNotEmpty ? car.partnerName : 'V',
                              imageUrl: car.partnerAvatar,
                              size: 40),
                        ),
                      ],
                    ),
                  ),
                  const VelixSection(
                    title: 'How booking works',
                    padChild: false,
                    child: StepList([
                      ('Request the car', 'Choose your dates. Nothing is charged.', TicketStep.upcoming),
                      ('The partner accepts', "You're told as soon as they answer.", TicketStep.upcoming),
                      ('Pay to confirm', 'The car is held for you while you pay.', TicketStep.upcoming),
                      ('Pick it up', 'Show your booking number to the partner.', TicketStep.upcoming),
                    ]),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
