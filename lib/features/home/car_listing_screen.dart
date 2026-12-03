// The car list: search, where, type and sort, then result rows. Filters arrive from Explore in
// the link (?city=&category=&search=&sort=) and can be changed here.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:velix_core/velix_core.dart';

import '../../core/routing/routes.dart';
import '../../providers/user_app_providers.dart';
import '../../shared/car_filters.dart';
import '../../shared/favorite_button.dart';

class CarListingScreen extends ConsumerStatefulWidget {
  const CarListingScreen({super.key, this.initialCategory, this.initialSearch, this.initialCity, this.initialSort});

  final String? initialCategory;
  final String? initialSearch;
  final String? initialCity;
  final String? initialSort;

  @override
  ConsumerState<CarListingScreen> createState() => _CarListingScreenState();
}

class _CarListingScreenState extends ConsumerState<CarListingScreen> {
  late String _city;
  late String _type;
  late CarSort _sort;
  late final TextEditingController _search;

  @override
  void initState() {
    super.initState();
    _city = cityOptions.contains(widget.initialCity) ? widget.initialCity! : anyCity;
    _type = widget.initialCategory ?? anyType;
    _sort = CarSort.values.firstWhere((s) => s.name == widget.initialSort, orElse: () => CarSort.recommended);
    _search = TextEditingController(text: widget.initialSearch ?? '');
  }

  @override
  void didUpdateWidget(CarListingScreen old) {
    super.didUpdateWidget(old);
    // A new link from Explore (same screen, new filters).
    if (old.initialCategory != widget.initialCategory ||
        old.initialCity != widget.initialCity ||
        old.initialSort != widget.initialSort) {
      setState(() {
        _city = cityOptions.contains(widget.initialCity) ? widget.initialCity! : anyCity;
        _type = widget.initialCategory ?? anyType;
        _sort = CarSort.values.firstWhere((s) => s.name == widget.initialSort, orElse: () => CarSort.recommended);
      });
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool get _filtered => _city != anyCity || _type != anyType || _search.text.trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final vehicles = ref.watch(vehicleListProvider);
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final all = vehicles.valueOrNull ?? const <CarModel>[];

    return Scaffold(
      appBar:
          VelixTopBar(title: 'Cars', onBack: Navigator.of(context).canPop() ? null : () => context.go(AppRoutes.home)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search by make, model or area',
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear',
                        icon: const Icon(Icons.close_rounded, size: 20),
                        onPressed: () => setState(_search.clear),
                      ),
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _FilterChip(
                  label: _city == anyCity ? 'Where' : _city,
                  active: _city != anyCity,
                  onTap: () async {
                    final picked = await pickOption(context, title: 'Where', options: cityOptions, selected: _city);
                    if (picked != null) setState(() => _city = picked);
                  },
                ),
                _FilterChip(
                  label: _type == anyType ? 'Type' : _type,
                  active: _type != anyType,
                  onTap: () async {
                    final picked = await pickOption(context,
                        title: 'Type of car', options: [anyType, ...carTypes(all)], selected: _type);
                    if (picked != null) setState(() => _type = picked);
                  },
                ),
                _FilterChip(
                  label: _sort.label,
                  icon: Icons.swap_vert_rounded,
                  active: _sort != CarSort.recommended,
                  onTap: () async {
                    final picked = await pickOption(
                      context,
                      title: 'Sort by',
                      options: [for (final s in CarSort.values) s.label],
                      selected: _sort.label,
                    );
                    if (picked != null) setState(() => _sort = CarSort.values.firstWhere((s) => s.label == picked));
                  },
                ),
              ],
            ),
          ),
          Expanded(
            child: vehicles.when(
              loading: () => const Padding(padding: EdgeInsets.only(top: 16), child: VelixListSkeleton()),
              error: (e, _) => Center(
                child: VelixStatePanel.error(
                    message: ApiClient.parseErrorMessage(e), onRetry: () => ref.invalidate(vehicleListProvider)),
              ),
              data: (cars) {
                final results = applyCarFilters(cars, city: _city, type: _type, search: _search.text, sort: _sort);
                if (results.isEmpty) {
                  return Center(
                    child: VelixStatePanel(
                      icon: Icons.search_off_rounded,
                      title: _filtered ? 'No cars match' : 'No cars listed yet',
                      message: _filtered
                          ? 'Try another area or type, or clear the search.'
                          : 'Partners are adding cars. Pull down to check again.',
                      action: _filtered ? 'Clear filters' : null,
                      onAction: () => setState(() {
                        _city = anyCity;
                        _type = anyType;
                        _search.clear();
                      }),
                    ),
                  );
                }
                return RefreshIndicator(
                  onRefresh: () async => ref.invalidate(vehicleListProvider),
                  child: ListView.builder(
                    padding: const EdgeInsets.only(top: 4, bottom: 24),
                    itemCount: results.length + 1,
                    itemBuilder: (_, i) {
                      if (i == 0) {
                        return Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                          child: Text(
                            results.length == 1 ? '1 car' : '${results.length} cars',
                            style: text.labelMedium!.copyWith(color: scheme.onSurfaceVariant),
                          ),
                        );
                      }
                      final car = results[i - 1];
                      return CarResultRow(
                        car: car,
                        onTap: () => context.push(AppRoutes.carDetail, extra: car),
                        trailing:
                            SizedBox(width: 36, height: 36, child: FittedBox(child: FavoriteButton(carId: car.id))),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.label, required this.active, required this.onTap, this.icon});

  final String label;
  final bool active;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        selected: active,
        showCheckmark: false,
        onSelected: (_) => onTap(),
        avatar:
            icon == null ? null : Icon(icon, size: 16, color: active ? scheme.onSecondaryContainer : scheme.onSurface),
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label),
            const SizedBox(width: 2),
            Icon(Icons.expand_more_rounded,
                size: 18, color: active ? scheme.onSecondaryContainer : scheme.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}
