// Car types, from the cars actually listed: each with how many there are and one of their photos.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:velix_core/velix_core.dart';

import '../../core/routing/routes.dart';
import '../../providers/user_app_providers.dart';
import '../../shared/car_filters.dart';

class CarCategoriesScreen extends ConsumerWidget {
  const CarCategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vehicles = ref.watch(vehicleListProvider);
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: VelixTopBar(
          title: 'Types of car', onBack: Navigator.of(context).canPop() ? null : () => context.go(AppRoutes.home)),
      body: vehicles.when(
        loading: () => const VelixListSkeleton(),
        error: (e, _) => Center(
          child: VelixStatePanel.error(
              message: ApiClient.parseErrorMessage(e), onRetry: () => ref.invalidate(vehicleListProvider)),
        ),
        data: (cars) {
          final types = carTypes(cars);
          if (types.isEmpty) {
            return const Center(
                child: VelixStatePanel(icon: Icons.directions_car_outlined, title: 'No cars listed yet'));
          }
          return GridView.builder(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 220,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.95,
            ),
            itemCount: types.length,
            itemBuilder: (_, i) {
              final type = types[i];
              final ofType = cars.where((c) => c.categoryLabel == type).toList();
              final from = ofType.map((c) => c.pricePerDay).reduce((a, b) => a < b ? a : b);
              return Material(
                color: scheme.surfaceContainerLowest,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(VelixRadius.card),
                  side: BorderSide(color: scheme.outlineVariant),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => context.push(carListingLocation(type: type)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: CarPhoto(ofType.first.imageUrl, radius: 0, width: double.infinity)),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(type, style: text.titleSmall!.copyWith(fontSize: 15)),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                Text(ofType.length == 1 ? '1 car · from ' : '${ofType.length} cars · from ',
                                    style: text.bodySmall!.copyWith(color: scheme.onSurfaceVariant)),
                                VelixNum(formatNaira(from),
                                    style: text.bodySmall!.copyWith(color: scheme.onSurfaceVariant)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
