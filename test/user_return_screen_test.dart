// The customer's return: follow the partner, see what changed since pickup, agree or say what's
// wrong (a dispute), then show the code. The fake repository moves like the server does.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:velix_user/features/bookings/user_return_screen.dart';
import 'package:velix_user/providers/user_app_providers.dart';
import 'package:velix_core/velix_core.dart';

const hash = 'b1b2c3d4e5f60718293a4b5c6d7e8f90a1b2c3d4e5f60718293a4b5c6d7e8f90';

class FakeReturns implements IReturnRepository {
  PickupSession? session;
  final answers = <(bool, String?, String)>[];
  int newCodes = 0;

  static PickupSession at(PickupStatus status, {bool? agreed}) => PickupSession(
        id: 'rs1',
        bookingId: 'b1',
        isReturn: true,
        status: status,
        requiredPhotos: const ['front', 'rear'],
        photos: const [PickupPhoto(angle: 'front'), PickupPhoto(angle: 'rear')],
        checklistItems: const [ChecklistItem('body', 'Body and paint'), ChecklistItem('tyres', 'Tyres')],
        inspection: status == PickupStatus.open
            ? null
            : const PickupInspection(
                odometerKm: 48690,
                fuelEighths: 5,
                checklist: {'body': ChecklistAnswer(ok: true), 'tyres': ChecklistAnswer(ok: false, note: 'Front left tyre cut')},
              ),
        pickupOdometerKm: 48210,
        pickupFuelEighths: 8,
        comparison: status == PickupStatus.open
            ? null
            : const ReturnComparison(
                kmDriven: 480,
                fuelChangeEighths: -3,
                newIssues: [(key: 'tyres', label: 'Tyres', note: 'Front left tyre cut')],
                lateMinutes: 90,
              ),
        acknowledgement: agreed == null ? null : ReturnAcknowledgement(agreed: agreed),
      );

  @override
  Future<BookingPickup> forBooking(String bookingId) async => BookingPickup(session: session);

  @override
  Future<PickupAgreement> statement(String sessionId) async =>
      const PickupAgreement(version: 'r1-2026-12-17', text: 'VELIX RETURN STATEMENT\n\n480 km driven…', hash: hash);

  @override
  Future<PickupCode> acknowledge(String sessionId, {required bool agree, String? note, required String statementHash}) async {
    answers.add((agree, note, statementHash));
    session = at(PickupStatus.signed, agreed: agree);
    return PickupCode(code: '731205', expiresAt: DateTime.now().add(const Duration(minutes: 15)), disputeId: agree ? null : 'd1');
  }

  @override
  Future<PickupCode> newCode(String sessionId) async {
    newCodes++;
    return PickupCode(code: '650114', expiresAt: DateTime.now().add(const Duration(minutes: 15)));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

Future<void> pump(WidgetTester tester, FakeReturns repo) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.5;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    overrides: [returnRepositoryProvider.overrideWithValue(repo)],
    child: MaterialApp(theme: AppTheme.lightTheme, home: const UserReturnScreen(bookingId: 'b1')),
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
    await pump(tester, FakeReturns());
    expect(find.text('Waiting for the partner'), findsOneWidget);
    expect(find.text('Return code'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('shows what changed since pickup, and agreeing gets the code', (tester) async {
    final repo = FakeReturns()..session = FakeReturns.at(PickupStatus.inspected);
    await pump(tester, repo);
    expect(find.text('480 km'), findsOneWidget);
    expect(find.text('3/8 tank less'), findsOneWidget);
    expect(find.text('1 h 30 min late'), findsOneWidget);
    expect(find.text('Front left tyre cut'), findsWidgets);
    expect(find.text('48,210 km'), findsOneWidget); // then
    expect(find.text('48,690 km'), findsWidgets); // now

    // Nothing until a choice is made.
    await tap(tester, find.text('Agree and get my code'));
    expect(repo.answers, isEmpty);

    await tester.scrollUntilVisible(find.text('This is right'), 300, scrollable: find.byType(Scrollable).first);
    await tap(tester, find.text('This is right'));
    await tap(tester, find.text('Agree and get my code'));
    expect(repo.answers, [(true, null, hash)]);
    expect(find.text('731 205'), findsOneWidget);
    expect(find.text('YOUR RETURN CODE'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('disagreeing needs a note, then opens a dispute and still gets the code', (tester) async {
    final repo = FakeReturns()..session = FakeReturns.at(PickupStatus.inspected);
    await pump(tester, repo);
    await tester.scrollUntilVisible(find.text('Something isn\'t right'), 300, scrollable: find.byType(Scrollable).first);
    await tap(tester, find.text('Something isn\'t right'));

    await tap(tester, find.text('Send and get my code'));
    expect(repo.answers, isEmpty);

    final note = find.descendant(of: find.widgetWithText(VelixField, 'What\'s wrong?'), matching: find.byType(TextField));
    await tester.scrollUntilVisible(note, 300, scrollable: find.byType(Scrollable).first);
    await tester.enterText(note, 'The tyre was already cut at pickup.');
    await tester.pump();
    await tap(tester, find.text('Send and get my code'));
    expect(repo.answers, [(false, 'The tyre was already cut at pickup.', hash)]);
    expect(find.text('Velix will look into it'), findsOneWidget);
    expect(find.text('731 205'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('back on an answered return, the code has to be fetched again', (tester) async {
    final repo = FakeReturns()..session = FakeReturns.at(PickupStatus.signed, agreed: true);
    await pump(tester, repo);
    await tap(tester, find.text('Get a code'));
    expect(repo.newCodes, 1);
    expect(find.text('650 114'), findsOneWidget);
    await unmount(tester);
  });
}
