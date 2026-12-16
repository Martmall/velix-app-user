// The phone's Back button, through the app's real router: it goes back a screen, returns to
// Explore from the other tabs, and only closes the app after a second press on Explore.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:velix_core/velix_core.dart';
import 'package:velix_user/core/routing/app_router.dart';
import 'package:velix_user/core/routing/routes.dart';
import 'package:velix_user/providers/user_app_providers.dart';

import '../test_screens/harness.dart' show FakeAuth, FakeBookings, FakePayments, FakeSupport, FakeVehicles, demoBooking;

late int appClosed;

Future<GoRouter> start(WidgetTester tester, {bool signedIn = true, String at = AppRoutes.home}) async {
  final router = createUserAppRouter(initialLocation: at);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      authRepositoryProvider.overrideWithValue(FakeAuth(signedIn: signedIn)),
      vehicleRepositoryProvider.overrideWithValue(FakeVehicles()),
      bookingRepositoryProvider.overrideWithValue(FakeBookings([demoBooking(BookingStatus.confirmed)])),
      paymentRepositoryProvider.overrideWithValue(FakePayments()),
      supportRepositoryProvider.overrideWithValue(FakeSupport()),
    ],
    child: MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router),
  ));
  await settle(tester);
  return router;
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Scrolls the item into view first if it's below the fold.
Future<void> tapText(WidgetTester tester, String text) async {
  final finder = find.text(text);
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(finder, 200, scrollable: find.byType(Scrollable).last);
    // Bring it to the top of the list: scrolled only just into view, it can sit under the
    // navigation bar and the tap lands on a tab instead.
    await tester.ensureVisible(finder.first);
    await tester.pump();
  }
  await tester.tap(finder.first);
  await settle(tester);
}

Future<void> back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await settle(tester);
}

/// The screen on top: a pushed route doesn't change the router's URL, so read the last match.
String where(GoRouter r) {
  final config = r.routerDelegate.currentConfiguration;
  final last = config.last;
  return Uri.parse(last is ImperativeRouteMatch ? last.matches.uri.toString() : config.uri.toString()).path;
}

void main() {
  setUp(() {
    appClosed = 0;
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemNavigator.pop') appClosed++;
      return null;
    });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'), (_) async => null);
  });

  testWidgets('Explore → Show cars → Back returns to Explore', (tester) async {
    final r = await start(tester);
    await tester.tap(find.text('Show cars'));
    await settle(tester);
    expect(where(r), AppRoutes.carListing);
    await back(tester);
    expect(where(r), AppRoutes.home);
    expect(appClosed, 0);
  });

  testWidgets('Car list → car page → Back → Back walks back to Explore', (tester) async {
    final r = await start(tester);
    await tester.tap(find.text('Show cars'));
    await settle(tester);
    await tapText(tester, 'Toyota Camry 2023');
    expect(where(r), AppRoutes.carDetail);
    await back(tester);
    expect(where(r), AppRoutes.carListing);
    await back(tester);
    expect(where(r), AppRoutes.home);
    expect(appClosed, 0);
  });

  testWidgets('car page → Request booking → Back returns to the car page', (tester) async {
    final r = await start(tester);
    await tester.tap(find.text('Show cars'));
    await settle(tester);
    await tapText(tester, 'Toyota Camry 2023');
    await tester.tap(find.text('Request booking'));
    await settle(tester);
    expect(where(r), AppRoutes.bookingDateLocation);
    await back(tester);
    expect(where(r), AppRoutes.carDetail);
    expect(appClosed, 0);
  });

  testWidgets('Back on the Bookings tab goes to Explore, not out of the app', (tester) async {
    final r = await start(tester);
    await tester.tap(find.text('Bookings').last);
    await settle(tester);
    expect(where(r), AppRoutes.myBookings);
    await back(tester);
    expect(where(r), AppRoutes.home);
    expect(appClosed, 0);
  });

  testWidgets('Account → Wallet → Back → Back → Explore; then twice more closes the app', (tester) async {
    final r = await start(tester);
    await tester.tap(find.text('Account').last);
    await settle(tester);
    await tester.tap(find.text('Wallet'));
    await settle(tester);
    expect(where(r), AppRoutes.wallet);
    await back(tester);
    expect(where(r), AppRoutes.userProfile);
    await back(tester);
    expect(where(r), AppRoutes.home);

    await back(tester);
    expect(appClosed, 0, reason: 'first Back on Explore only warns');
    expect(find.text('Press back again to close Velix'), findsOneWidget);
    await back(tester);
    expect(appClosed, 1, reason: 'second Back within 2 seconds closes the app');
  });

  testWidgets('Account → Saved cars → Back returns to Account', (tester) async {
    final r = await start(tester);
    await tester.tap(find.text('Account').last);
    await settle(tester);
    await tester.tap(find.text('Saved cars'));
    await settle(tester);
    expect(where(r), AppRoutes.favorites);
    await back(tester);
    expect(where(r), AppRoutes.userProfile);
  });

  testWidgets('a guest tapping Sign in on Account can come back with Back', (tester) async {
    final r = await start(tester, signedIn: false);
    await tester.tap(find.text('Account').last);
    await settle(tester);
    await tester.tap(find.text('Sign in'));
    await settle(tester);
    expect(where(r), AppRoutes.signIn);
    await back(tester);
    expect(where(r), AppRoutes.userProfile);
    expect(appClosed, 0);
  });

  testWidgets('Help → Open a ticket → Back returns to Help', (tester) async {
    final r = await start(tester, at: AppRoutes.userProfile);
    await tapText(tester, 'Help and support');
    await tester.tap(find.text('Open a ticket'));
    await settle(tester);
    expect(where(r), AppRoutes.submitTicket);
    await back(tester);
    expect(where(r), AppRoutes.helpSupport);
    await back(tester);
    expect(where(r), AppRoutes.userProfile);
    expect(appClosed, 0);
  });
}
