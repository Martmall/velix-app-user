// Explore: the customer's home tab. A search sheet (where, what kind of car), the booking that
// needs them first, car types with real counts, top-rated cars and the newest listings. Every
// number on it comes from the server; nothing here is a placeholder offer.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:velix_core/velix_core.dart';

import '../../core/routing/routes.dart';
import '../../providers/user_app_providers.dart';
import '../../shared/booking_card.dart';
import '../../shared/car_filters.dart';

class HomeDashboardScreen extends ConsumerStatefulWidget {
  const HomeDashboardScreen({super.key});

  @override
  ConsumerState<HomeDashboardScreen> createState() => _HomeDashboardScreenState();
}

class _HomeDashboardScreenState extends ConsumerState<HomeDashboardScreen> {
  String _city = anyCity;
  String _type = anyType;

  String _greeting() {
    final h = DateTime.now().hour;
    return h < 12 ? 'Good morning' : (h < 17 ? 'Good afternoon' : 'Good evening');
  }

  void _openCar(CarModel car) => context.push(AppRoutes.carDetail, extra: car);

  void _search() {
    context.push(carListingLocation(city: _city, type: _type));
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(userAuthProvider);
    final vehicles = ref.watch(vehicleListProvider);
    final next = auth.isAuthenticated ? ref.watch(nextBookingProvider) : null;
    final unread = auth.isAuthenticated
        ? (ref.watch(userNotificationsProvider).valueOrNull ?? const []).where((n) => !n.isRead).length
        : 0;
    final text = Theme.of(context).textTheme;
    final firstName = auth.user?.fullName.trim().split(RegExp(r'\s+')).first ?? '';
    final cars = vehicles.valueOrNull ?? const <CarModel>[];

    final topInset = MediaQuery.paddingOf(context).top;
    const heroHeight = 250.0;
    const overlap = 44.0;
    final onPhoto = VelixColors.of(context).onVault;
    final onPhotoMuted = VelixColors.of(context).onVaultMuted;

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(vehicleListProvider);
          ref.invalidate(userBookingsProvider);
          ref.invalidate(userNotificationsProvider);
        },
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            // Hero: a car photo under the greeting and the bell, the search sheet lifted over its edge.
            Stack(
              children: [
                SizedBox(
                  height: heroHeight + topInset,
                  width: double.infinity,
                  child: const CarPhoto('assets/images/range_rover_sunset.jpg', radius: 0, width: double.infinity),
                ),
                Container(
                  height: heroHeight + topInset,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xB30A101E), Color(0x330A101E), Color(0xCC0A101E)],
                      stops: [0, 0.45, 1],
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(16, topInset + 12, 12, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (auth.isAuthenticated) ...[
                            InkWell(
                              customBorder: const CircleBorder(),
                              onTap: () => context.go(AppRoutes.userProfile),
                              child: VelixAvatar(
                                  name: auth.user?.fullName ?? '', imageUrl: auth.user?.avatarUrl, size: 44),
                            ),
                            const SizedBox(width: 12),
                          ],
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(_greeting(), style: text.bodySmall!.copyWith(color: onPhotoMuted)),
                                Text(
                                  firstName.isEmpty ? 'Welcome to Velix' : firstName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: text.titleLarge!.copyWith(color: onPhoto, fontWeight: FontWeight.w800),
                                ),
                              ],
                            ),
                          ),
                          if (auth.isAuthenticated)
                            VelixBellButton(
                                unread: unread,
                                onPhoto: true,
                                onPressed: () => context.push(AppRoutes.notificationCenter))
                          else
                            FilledButton(
                              onPressed: () => context.push(AppRoutes.signIn),
                              style: FilledButton.styleFrom(
                                  backgroundColor: VelixPalette.paper, foregroundColor: VelixPalette.ink),
                              child: const Text('Sign in'),
                            ),
                        ],
                      ),
                      const SizedBox(height: 40),
                      Text('Find your car', style: text.headlineMedium!.copyWith(color: onPhoto)),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(color: VelixColors.of(context).success, shape: BoxShape.circle),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            cars.isEmpty
                                ? 'Verified partners in Lagos and Abuja'
                                : '${cars.where((c) => c.isAvailable).length} cars available in Lagos and Abuja',
                            style: text.bodyMedium!.copyWith(color: onPhotoMuted),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.only(top: heroHeight + topInset - overlap),
                  child: VelixSearchSheet(
                    rows: [
                      VelixSearchRow(
                        icon: Icons.place_outlined,
                        label: 'Where',
                        value: _city == anyCity ? 'Lagos or Abuja' : _city,
                        placeholder: _city == anyCity,
                        onTap: () async {
                          final picked =
                              await pickOption(context, title: 'Where', options: cityOptions, selected: _city);
                          if (picked != null) setState(() => _city = picked);
                        },
                      ),
                      VelixSearchRow(
                        icon: Icons.directions_car_outlined,
                        label: 'Type of car',
                        value: _type == anyType ? 'Any type' : _type,
                        placeholder: _type == anyType,
                        onTap: () async {
                          final picked = await pickOption(context,
                              title: 'Type of car', options: [anyType, ...carTypes(cars)], selected: _type);
                          if (picked != null) setState(() => _type = picked);
                        },
                      ),
                    ],
                    actionLabel: 'Show cars',
                    onAction: _search,
                  ),
                ),
              ],
            ),

            if (next != null) ...[
              VelixSection(
                title: next.status == BookingStatus.active ? 'On your trip' : 'Your next booking',
                child: BookingCard(booking: next),
              ),
            ],

            ...vehicles.when(
              loading: () => [const SizedBox(height: 24), const VelixListSkeleton(rows: 3)],
              error: (e, _) => [
                VelixStatePanel.error(
                  message: ApiClient.parseErrorMessage(e),
                  onRetry: () => ref.invalidate(vehicleListProvider),
                ),
              ],
              data: (cars) => cars.isEmpty
                  ? [
                      const VelixStatePanel(
                        icon: Icons.directions_car_outlined,
                        title: 'No cars listed yet',
                        message: 'Partners are adding cars. Pull down to check again.',
                      ),
                    ]
                  : _carSections(cars),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _carSections(List<CarModel> cars) {
    final types = carTypes(cars);
    final topRated = [...cars.where((c) => c.reviewsCount > 0)]..sort((a, b) => b.rating.compareTo(a.rating));
    final cardWidth = MediaQuery.sizeOf(context).width - 56;
    return [
      if (types.length > 1)
        VelixSection(
          title: 'Browse by type',
          padChild: false,
          child: SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final type in types) ...[
                  ActionChip(
                    label: Text('$type  ${cars.where((c) => c.categoryLabel == type).length}'),
                    onPressed: () => context.push(carListingLocation(type: type)),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
        ),
      if (topRated.isNotEmpty)
        VelixSection(
          title: 'Top rated',
          action: 'See all',
          onAction: () => context.push(carListingLocation(sort: CarSort.rating)),
          padChild: false,
          // Nearly full width: one card at a time, with the next one peeking in to show it scrolls.
          child: SizedBox(
            height: (cardWidth * 10 / 16) + 100,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: topRated.take(6).length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (_, i) => CarFeatureCard(car: topRated[i], width: cardWidth, onTap: () => _openCar(topRated[i])),
            ),
          ),
        ),
      VelixSection(
        title: 'All cars',
        action: cars.length > 5 ? 'See all ${cars.length}' : null,
        onAction: () => context.push(AppRoutes.carListing),
        // Full-width cards with a large photo, one under the other.
        child: Column(
          children: [
            for (final car in cars.take(5)) ...[
              CarFeatureCard(car: car, width: double.infinity, onTap: () => _openCar(car)),
              const SizedBox(height: 12),
            ],
          ],
        ),
      ),
    ];
  }
}
