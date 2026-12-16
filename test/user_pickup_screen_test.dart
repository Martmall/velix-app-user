// The customer's pickup: follow the partner, read the inspection and agreement, sign with a
// typed name, then show the code. The fake repository moves like the server does.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:velix_user/features/bookings/user_pickup_screen.dart';
import 'package:velix_user/providers/user_app_providers.dart';
import 'package:velix_core/velix_core.dart';

const hash = 'a1b2c3d4e5f60718293a4b5c6d7e8f90a1b2c3d4e5f60718293a4b5c6d7e8f90';

class FakePickups implements IPickupRepository {
  PickupSession? session;
  final signed = <(String, String)>[];
  int newCodes = 0;

  static PickupSession at(PickupStatus status, {int photos = 2}) => PickupSession(
        id: 'ps1',
        bookingId: 'b1',
        status: status,
        requiredPhotos: const ['front', 'rear'],
        photos: [for (final a in const ['front', 'rear'].take(photos)) PickupPhoto(angle: a)],
        checklistItems: const [ChecklistItem('body', 'Body and paint'), ChecklistItem('tyres', 'Tyres')],
        inspection: status == PickupStatus.open
            ? null
            : const PickupInspection(
                odometerKm: 48210,
                fuelEighths: 4,
                checklist: {'body': ChecklistAnswer(ok: true), 'tyres': ChecklistAnswer(ok: false, note: 'Front left tyre worn')},
                conditionNotes: 'Small scratch on the rear bumper',
              ),
      );

  @override
  Future<BookingPickup> forBooking(String bookingId) async => BookingPickup(session: session);

  @override
  Future<PickupAgreement> agreement(String sessionId) async =>
      const PickupAgreement(version: 'v1-2026-12-16', text: 'VELIX RENTAL AGREEMENT\n\nThe renter agrees…', hash: hash);

  @override
  Future<PickupCode> sign(String sessionId, {required String fullName, required String agreementHash}) async {
    signed.add((fullName, agreementHash));
    session = at(PickupStatus.signed);
    return PickupCode(code: '482913', expiresAt: DateTime.now().add(const Duration(minutes: 15)));
  }

  @override
  Future<PickupCode> newCode(String sessionId) async {
    newCodes++;
    return PickupCode(code: '650114', expiresAt: DateTime.now().add(const Duration(minutes: 15)));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

Future<void> pump(WidgetTester tester, FakePickups repo) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.5;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    overrides: [pickupRepositoryProvider.overrideWithValue(repo)],
    child: MaterialApp(theme: AppTheme.lightTheme, home: const UserPickupScreen(bookingId: 'b1')),
  ));
  await tester.pumpAndSettle();
}

Future<void> unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox()); // stops the refresh timer and the countdown
  await tester.pump(const Duration(seconds: 6)); // lets any toast close
}

Future<void> tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  testWidgets('before the partner starts, it says what will happen', (tester) async {
    await pump(tester, FakePickups());
    expect(find.text('Waiting for the partner'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('follows the photos as the partner takes them', (tester) async {
    final repo = FakePickups()..session = FakePickups.at(PickupStatus.open, photos: 1);
    await pump(tester, repo);
    expect(find.textContaining('1 of 2 photos taken'), findsOneWidget);
    repo.session = FakePickups.at(PickupStatus.open);
    await tester.pump(const Duration(seconds: 5)); // the next check
    await tester.pumpAndSettle();
    expect(find.textContaining('Photos done'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('reads the inspection, signs with a typed name, and shows the code', (tester) async {
    final repo = FakePickups()..session = FakePickups.at(PickupStatus.inspected);
    await pump(tester, repo);
    expect(find.text('Front left tyre worn'), findsOneWidget);
    expect(find.text('48,210 km'), findsOneWidget);
    expect(find.textContaining('VELIX RENTAL AGREEMENT'), findsOneWidget);

    // Not until the box is ticked.
    await tap(tester, find.text('Sign and get my code'));
    expect(repo.signed, isEmpty);

    await tester.scrollUntilVisible(find.byType(Checkbox), 300, scrollable: find.byType(Scrollable).first);
    final name = find.descendant(of: find.widgetWithText(VelixField, 'Your full name'), matching: find.byType(TextField));
    await tester.enterText(name, 'Ada Obi');
    await tap(tester, find.byType(Checkbox));
    await tap(tester, find.text('Sign and get my code'));
    expect(repo.signed, [('Ada Obi', hash)]);
    expect(find.text('482 913'), findsOneWidget);

    await tap(tester, find.text('New code'));
    expect(repo.newCodes, 1);
    expect(find.text('650 114'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('back on a signed pickup, the code has to be fetched again', (tester) async {
    final repo = FakePickups()..session = FakePickups.at(PickupStatus.signed);
    await pump(tester, repo);
    expect(find.text('Get a code'), findsOneWidget);
    await tap(tester, find.text('Get a code'));
    expect(find.text('650 114'), findsOneWidget);
    await unmount(tester);
  });
}
