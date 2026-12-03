// Filters shared by Explore, the car list and saved cars. Done on the phone over the cars the
// server returned: the vehicle API has no city or sort parameters yet.
import 'package:flutter/material.dart';
import 'package:velix_core/velix_core.dart';

import '../core/routing/routes.dart';

const anyCity = 'Anywhere';
const anyType = 'Any type';
const cityOptions = [anyCity, 'Lagos', 'Abuja'];

enum CarSort {
  recommended('Recommended'),
  priceLow('Price: low to high'),
  priceHigh('Price: high to low'),
  rating('Top rated');

  const CarSort(this.label);
  final String label;
}

/// The car types present in [cars] (as people read them), most common first.
List<String> carTypes(List<CarModel> cars) {
  final counts = <String, int>{};
  for (final c in cars) {
    if (c.categoryLabel.isNotEmpty) counts.update(c.categoryLabel, (n) => n + 1, ifAbsent: () => 1);
  }
  return counts.keys.toList()..sort((a, b) => counts[b]!.compareTo(counts[a]!));
}

List<CarModel> applyCarFilters(
  List<CarModel> cars, {
  String city = anyCity,
  String type = anyType,
  String search = '',
  CarSort sort = CarSort.recommended,
}) {
  final q = search.trim().toLowerCase();
  final out = cars.where((c) {
    if (city != anyCity && !c.location.toLowerCase().contains(city.toLowerCase())) return false;
    if (type != anyType && c.categoryLabel != type) return false;
    if (q.isNotEmpty && !'${c.name} ${c.brand} ${c.categoryLabel} ${c.location}'.toLowerCase().contains(q)) return false;
    return true;
  }).toList();
  switch (sort) {
    case CarSort.recommended:
      break;
    case CarSort.priceLow:
      out.sort((a, b) => a.pricePerDay.compareTo(b.pricePerDay));
    case CarSort.priceHigh:
      out.sort((a, b) => b.pricePerDay.compareTo(a.pricePerDay));
    case CarSort.rating:
      out.sort((a, b) => b.rating.compareTo(a.rating));
  }
  return out;
}

/// The car list, filtered: `/user/cars?city=Lagos&category=SUV&sort=rating`.
String carListingLocation({String city = anyCity, String type = anyType, String? search, CarSort? sort}) {
  final params = {
    if (city != anyCity) 'city': city,
    if (type != anyType) 'category': type,
    if (search != null && search.isNotEmpty) 'search': search,
    if (sort != null && sort != CarSort.recommended) 'sort': sort.name,
  };
  return Uri(path: AppRoutes.carListing, queryParameters: params.isEmpty ? null : params).toString();
}

/// A bottom sheet listing [options]; returns the one picked, or null if dismissed.
Future<String?> pickOption(BuildContext context,
    {required String title, required List<String> options, required String selected}) {
  return showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(title, style: Theme.of(ctx).textTheme.titleLarge),
          ),
          for (final option in options)
            ListTile(
              title: Text(option),
              trailing:
                  option == selected ? Icon(Icons.check_rounded, color: Theme.of(ctx).colorScheme.secondary) : null,
              onTap: () => Navigator.pop(ctx, option),
            ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// "Fri 5 Dec".
String shortDate(DateTime d) => '${_days[d.weekday - 1]} ${d.day} ${_months[d.month - 1]}';
