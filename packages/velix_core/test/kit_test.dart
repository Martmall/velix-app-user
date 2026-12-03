// The redesign kit: nothing overflows on a narrow phone at a large text size, and the pieces
// carry the right content.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:velix_core/velix_core.dart';

Future<void> pumpNarrow(WidgetTester tester, Widget child, {double textScale = 1.6}) async {
  tester.view.physicalSize = const Size(320, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.lightTheme,
    home: MediaQuery(
      data: MediaQueryData(size: const Size(320, 640), textScaler: TextScaler.linear(textScale)),
      child: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  ));
}

final car = CarModel(
  id: 'c1',
  name: 'Toyota Land Cruiser Prado VX Limited Edition',
  brand: 'Toyota',
  category: 'SUV',
  pricePerDay: 120000,
  rating: 4.8,
  reviewsCount: 21,
  imageUrl: '',
  transmission: 'Automatic',
  fuelType: 'Petrol',
  seats: 7,
  partnerId: 'p1',
  partnerName: 'Wuse Motors',
  partnerAvatar: '',
  location: 'Wuse 2, Abuja, Federal Capital Territory',
  year: 2023,
);

void main() {
  testWidgets('a long button label shrinks instead of overflowing', (tester) async {
    await pumpNarrow(tester, VelixButton('Request booking for the whole long weekend', onPressed: () {}));
    expect(tester.takeException(), isNull);
    expect(find.text('Request booking for the whole long weekend'), findsOneWidget);
  });

  testWidgets('result row fits a narrow phone at large text, with price and rating', (tester) async {
    await pumpNarrow(tester, CarResultRow(car: car, onTap: () {}));
    expect(tester.takeException(), isNull);
    expect(find.text('₦120,000'), findsOneWidget);
    expect(find.text('4.8'), findsOneWidget);
  });

  testWidgets('a car with no reviews says New, not 0 stars', (tester) async {
    final fresh = CarModel(
      id: 'c2', name: 'Kia Rio', brand: 'Kia', category: 'Sedan', pricePerDay: 30000, rating: 0, reviewsCount: 0,
      imageUrl: '', transmission: 'Manual', fuelType: 'Petrol', seats: 5, partnerId: 'p', partnerName: 'P',
      partnerAvatar: '', location: 'Ikeja',
    );
    await pumpNarrow(tester, CarResultRow(car: fresh, onTap: () {}), textScale: 1);
    expect(find.text('New'), findsOneWidget);
  });

  testWidgets('rows, sections and the empty state at large text', (tester) async {
    await pumpNarrow(
      tester,
      Column(children: [
        VelixSection(
          title: 'Your Velix',
          action: 'See all',
          onAction: () {},
          padChild: false,
          child: const VelixGroup(children: [
            VelixRow(icon: Icons.account_balance_wallet_outlined, title: 'Wallet', value: '₦42,500', chevron: true),
            VelixRow(title: 'Fingerprint sign-in', subtitle: 'On this phone only'),
          ]),
        ),
        VelixStatePanel.error(onRetry: () {}),
      ]),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('the navigation bar shows its three destinations', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        bottomNavigationBar: VelixNavBar(
          selectedIndex: 1,
          onSelected: (_) {},
          destinations: const [
            VelixDestination(label: 'Explore', icon: Icons.search, selectedIcon: Icons.search),
            VelixDestination(label: 'Bookings', icon: Icons.confirmation_number_outlined, selectedIcon: Icons.confirmation_number),
            VelixDestination(label: 'Account', icon: Icons.person_outline, selectedIcon: Icons.person),
          ],
        ),
      ),
    ));
    for (final label in ['Explore', 'Bookings', 'Account']) {
      expect(find.text(label), findsOneWidget);
    }
  });

  testWidgets('a password field can be shown and hidden', (tester) async {
    await pumpNarrow(tester, const VelixField(label: 'Password', password: true), textScale: 1);
    expect(find.byTooltip('Show password'), findsOneWidget);
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(find.byTooltip('Hide password'), findsOneWidget);
  });
}
