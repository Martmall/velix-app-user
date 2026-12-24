// The booking page in every state: what the customer is told and what they can do. Covers the
// v0.2 smoke-test bugs: "Pay now" after paying, "Live trip updates" on every booking, and Back.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:velix_core/velix_core.dart';
import 'package:velix_user/core/routing/routes.dart';
import 'package:velix_user/features/bookings/user_booking_detail_screen.dart';
import 'package:velix_user/providers/user_app_providers.dart';

BookingModel booking(BookingStatus status, {DateTime? paymentDueAt, DateTime? partnerRespondBy, String? driverId}) => BookingModel(
      id: 'cmwp47c5u000ef5kcc07lvxat',
      carId: 'veh_1',
      carName: 'Nissan Juke 2023',
      carImage: '',
      userId: 'u1',
      userName: '',
      partnerId: 'p1',
      startDate: DateTime(2027, 9, 14, 10),
      endDate: DateTime(2027, 9, 15, 10),
      pickupLocation: 'Lekki Phase 1, Lagos',
      dropoffLocation: '',
      totalPrice: 35475,
      status: status,
      paymentMethod: 'Flutterwave',
      subtotal: 30000,
      fee: 3000,
      tax: 2475,
      dailyRate: 30000,
      paymentDueAt: paymentDueAt,
      partnerRespondBy: partnerRespondBy,
      driverId: driverId,
    );

class _TestPayments implements IPaymentRepository {
  final List<String> paid = [];
  @override
  Future<PaymentOutcome> payBookingForTesting(String bookingId) async {
    paid.add(bookingId);
    return PaymentOutcome.paid;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

Future<void> pump(WidgetTester tester, BookingModel b, {bool testPayments = false, IPaymentRepository? payments, List<DriverTask>? driverTasks}) async {
  final router = GoRouter(
    initialLocation: AppRoutes.myBookings,
    routes: [
      GoRoute(
        path: AppRoutes.myBookings,
        builder: (context, _) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => context.push(AppRoutes.bookingDetailFor(b.id)),
              child: const Text('My bookings list'),
            ),
          ),
        ),
      ),
      GoRoute(
        path: '${AppRoutes.bookingDetail}/:id',
        builder: (_, state) => UserBookingDetailScreen(bookingId: state.pathParameters['id']!),
      ),
      for (final path in [AppRoutes.returnFor('cmwp47c5u000ef5kcc07lvxat'), AppRoutes.home, AppRoutes.leaveReview])
        GoRoute(path: path, builder: (_, __) => Scaffold(body: Text('route $path'))),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        bookingDetailProvider.overrideWith((ref, id) => Stream.value(b)),
        testPaymentsShownProvider.overrideWithValue(testPayments),
        if (payments != null) paymentRepositoryProvider.overrideWithValue(payments),
        if (driverTasks != null) bookingDriverTasksProvider.overrideWith((ref, id) async => driverTasks),
      ],
      child: MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router),
    ),
  );
  await tester.tap(find.text('My bookings list'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  testWidgets('waiting for the partner: time left to answer, no Pay, can cancel the request', (tester) async {
    await pump(tester, booking(BookingStatus.awaitingPartner, partnerRespondBy: DateTime.now().add(const Duration(minutes: 90))));
    expect(find.text('Waiting for the partner'), findsOneWidget);
    expect(find.textContaining('to accept'), findsOneWidget);
    expect(find.textContaining('Pay '), findsNothing);
    await tester.scrollUntilVisible(find.text('Cancel request'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('Cancel request'), findsOneWidget);
    expect(find.text('Live trip updates'), findsNothing);
  });

  testWidgets('waiting for payment: countdown and the one Pay button with the exact total', (tester) async {
    await pump(tester, booking(BookingStatus.awaitingPayment, paymentDueAt: DateTime.now().add(const Duration(minutes: 12))));
    expect(find.text('Pay to confirm your booking'), findsOneWidget);
    expect(find.text('Pay ₦35,475'), findsOneWidget);
    expect(find.textContaining(RegExp(r'^1[12]:\d\d$')), findsOneWidget); // mm:ss
    expect(find.text('₦35,475'), findsOneWidget); // the ticket total matches the button
  });

  testWidgets('release builds: no test payment button', (tester) async {
    await pump(tester, booking(BookingStatus.awaitingPayment, paymentDueAt: DateTime.now().add(const Duration(minutes: 12))));
    expect(find.textContaining('Test payment'), findsNothing);
  });

  testWidgets('staging builds: the test payment pays this booking, the real Pay stays', (tester) async {
    final payments = _TestPayments();
    await pump(tester, booking(BookingStatus.awaitingPayment, paymentDueAt: DateTime.now().add(const Duration(minutes: 12))),
        testPayments: true, payments: payments);
    expect(find.text('Pay ₦35,475'), findsOneWidget);
    await tester.tap(find.text('Test payment (staging, no charge)'));
    await tester.pump();
    expect(payments.paid, ['cmwp47c5u000ef5kcc07lvxat']);
    expect(find.textContaining('Test payment done'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('staging builds: no test payment once the booking is confirmed', (tester) async {
    await pump(tester, booking(BookingStatus.confirmed), testPayments: true);
    expect(find.textContaining('Test payment'), findsNothing);
  });

  DriverTask driverTask(String kind, String status) => DriverTask.fromJson({
        'id': 'dt_$kind',
        'kind': kind,
        'status': status,
        'dueAt': '2027-09-14T09:00:00.000Z',
        'driver': {'id': 'drv_1', 'firstName': 'Tunde', 'lastName': 'Bello'},
        'booking': {'id': 'cmwp47c5u000ef5kcc07lvxat', 'status': 'CONFIRMED', 'vehicle': {'title': 'Nissan Juke'}},
      });

  testWidgets('a driver bringing the car: who, and that they are on the way', (tester) async {
    await pump(tester, booking(BookingStatus.confirmed, driverId: 'drv_1'),
        driverTasks: [driverTask('PICKUP', 'ON_THE_WAY'), driverTask('RETURN', 'ASSIGNED')]);
    await tester.pump();
    expect(find.text('Tunde is on the way'), findsOneWidget);
    expect(find.text('Your driver is bringing the car to you.'), findsOneWidget);
  });

  testWidgets('during the trip it is about the return', (tester) async {
    await pump(tester, booking(BookingStatus.active, driverId: 'drv_1'),
        driverTasks: [driverTask('PICKUP', 'DONE'), driverTask('RETURN', 'ARRIVED')]);
    await tester.pump();
    expect(find.text('Tunde has arrived'), findsOneWidget);
    expect(find.text('Meet your driver to hand the car back.'), findsOneWidget);
  });

  testWidgets('no driver: no driver banner', (tester) async {
    await pump(tester, booking(BookingStatus.confirmed), driverTasks: [driverTask('PICKUP', 'ON_THE_WAY')]);
    await tester.pump();
    expect(find.textContaining('Tunde'), findsNothing);
  });

  testWidgets('a lapsed hold hides Pay even before the server catches up', (tester) async {
    await pump(tester, booking(BookingStatus.awaitingPayment, paymentDueAt: DateTime.now().subtract(const Duration(seconds: 5))));
    expect(find.text('The hold has run out'), findsOneWidget);
    expect(find.textContaining('Pay ₦'), findsNothing);
  });

  testWidgets('confirmed (paid): no Pay button, no trip updates, booking number shown', (tester) async {
    await pump(tester, booking(BookingStatus.confirmed));
    expect(find.text('Booking confirmed'), findsOneWidget);
    expect(find.textContaining('Pay ₦'), findsNothing);
    expect(find.text('Live trip updates'), findsNothing);
    expect(find.text('BK-7LVXAT'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Cancel booking'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('Cancel booking'), findsOneWidget);
  });

  testWidgets('on trip: returning the car is the action, and Back from it returns here', (tester) async {
    await pump(tester, booking(BookingStatus.active));
    expect(find.text('Trip in progress'), findsOneWidget);
    await tester.tap(find.text('Return the car'));
    await tester.pumpAndSettle();
    expect(find.text('route ${AppRoutes.returnFor('cmwp47c5u000ef5kcc07lvxat')}'), findsOneWidget);
    final nav = tester.state<NavigatorState>(find.byType(Navigator).last);
    nav.pop();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Trip in progress'), findsOneWidget);
  });

  for (final (status, title) in [
    (BookingStatus.rejected, "The partner couldn't take this booking"),
    (BookingStatus.expired, 'This booking expired'),
  ]) {
    testWidgets('${status.name}: explained plainly, nothing charged, find another car', (tester) async {
      await pump(tester, booking(status));
      expect(find.text(title), findsOneWidget);
      expect(find.textContaining("haven't been charged"), findsOneWidget);
      expect(find.text('Find another car'), findsOneWidget);
      expect(find.textContaining('Cancel'), findsNothing);
    });
  }

  testWidgets('Back returns to the bookings list instead of closing the app', (tester) async {
    await pump(tester, booking(BookingStatus.confirmed));
    await tester.tap(find.byTooltip('Back'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('My bookings list'), findsOneWidget);
  });

  testWidgets('the ticket shows the frozen price breakdown adding up to the total', (tester) async {
    await pump(tester, booking(BookingStatus.confirmed));
    expect(find.text('₦30,000 × 1 day'), findsOneWidget);
    expect(find.text('₦3,000'), findsOneWidget);
    expect(find.text('₦2,475'), findsOneWidget);
    expect(find.text('Price fixed when you requested this booking.'), findsOneWidget);
  });
}
