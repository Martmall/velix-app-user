import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:velix_core/velix_core.dart';

import '../providers/user_app_providers.dart';

/// The heart on a car: saved on this phone, shown at once everywhere.
class FavoriteButton extends ConsumerWidget {
  const FavoriteButton({super.key, required this.carId, this.onPhoto = false});

  final String carId;
  final bool onPhoto;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(favoriteIdsProvider).valueOrNull?.contains(carId) ?? false;
    return VelixIconButton(
      saved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
      tooltip: saved ? 'Remove from saved' : 'Save this car',
      onPhoto: onPhoto,
      color: saved ? Theme.of(context).colorScheme.secondary : null,
      onPressed: () => toggleFavorite(ref, carId),
    );
  }
}
