// Saved cars: the cars the customer hearted, kept on this phone.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:velix_core/velix_core.dart';

import '../../core/routing/routes.dart';
import '../../providers/user_app_providers.dart';
import '../../shared/favorite_button.dart';

class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vehicles = ref.watch(vehicleListProvider);
    final saved = ref.watch(favoriteIdsProvider).valueOrNull ?? const <String>{};
    return Scaffold(
      appBar: VelixTopBar(
          title: 'Saved cars', onBack: Navigator.of(context).canPop() ? null : () => context.go(AppRoutes.home)),
      body: vehicles.when(
        loading: () => const VelixListSkeleton(),
        error: (e, _) => Center(
          child: VelixStatePanel.error(
              message: ApiClient.parseErrorMessage(e), onRetry: () => ref.invalidate(vehicleListProvider)),
        ),
        data: (cars) {
          final mine = cars.where((c) => saved.contains(c.id)).toList();
          if (mine.isEmpty) {
            return Center(
              child: VelixStatePanel(
                icon: Icons.favorite_border_rounded,
                title: 'No saved cars yet',
                message: 'Tap the heart on any car to keep it here. Saved cars stay on this phone.',
                action: 'Browse cars',
                onAction: () => context.push(AppRoutes.carListing),
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.only(top: 4, bottom: 24),
            children: [
              for (final car in mine)
                CarResultRow(
                  car: car,
                  onTap: () => context.push(AppRoutes.carDetail, extra: car),
                  trailing: SizedBox(width: 36, height: 36, child: FittedBox(child: FavoriteButton(carId: car.id))),
                ),
            ],
          );
        },
      ),
    );
  }
}
