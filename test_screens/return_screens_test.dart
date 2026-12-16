// The customer's return screens, each state the partner moves it through.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:velix_core/velix_core.dart';
import 'package:velix_user/features/bookings/user_return_screen.dart';

import 'harness.dart';

const _angles = ['front', 'rear', 'left', 'right', 'interior', 'dashboard'];

PickupSession session(PickupStatus status, {int photos = 6, bool? agreed}) => PickupSession(
      id: 'rs1',
      bookingId: 'b1',
      isReturn: true,
      status: status,
      requiredPhotos: _angles,
      photos: [for (final a in _angles.take(photos)) PickupPhoto(angle: a, url: 'https://photos.velix.ng/$a.jpg')],
      checklistItems: const [
        ChecklistItem('body', 'Body and paint'),
        ChecklistItem('glass', 'Windscreen and windows'),
        ChecklistItem('lights', 'Lights and indicators'),
        ChecklistItem('tyres', 'Tyres and spare'),
        ChecklistItem('ac', 'Air conditioning'),
      ],
      inspection: status == PickupStatus.open
          ? null
          : const PickupInspection(
              odometerKm: 48690,
              fuelEighths: 5,
              checklist: {
                'body': ChecklistAnswer(ok: true),
                'glass': ChecklistAnswer(ok: true),
                'lights': ChecklistAnswer(ok: true),
                'tyres': ChecklistAnswer(ok: false, note: 'Front left tyre cut'),
                'ac': ChecklistAnswer(ok: true),
              },
            ),
      pickupOdometerKm: 48210,
      pickupFuelEighths: 8,
      comparison: status == PickupStatus.open
          ? null
          : const ReturnComparison(
              kmDriven: 480,
              fuelChangeEighths: -3,
              newIssues: [(key: 'tyres', label: 'Tyres and spare', note: 'Front left tyre cut')],
              lateMinutes: 40,
            ),
      acknowledgement: agreed == null ? null : ReturnAcknowledgement(agreed: agreed, name: 'Adaeze Okafor'),
    );

class ShotReturns implements IReturnRepository {
  ShotReturns(this.current);
  final PickupSession? current;
  @override
  Future<BookingPickup> forBooking(String bookingId) async => BookingPickup(session: current);
  @override
  Future<PickupAgreement> statement(String sessionId) async => const PickupAgreement(
        version: 'r1-2026-12-17',
        hash: '0000000000000000000000000000000000000000000000000000000000000000',
        text: 'VELIX RETURN STATEMENT (r1-2026-12-17)\n\nCar: 2021 Toyota Camry (LSD-482KJ)\n'
            'Rental: Wed 16 Dec 2026, 10:00 to Fri 18 Dec 2026, 10:00\nReturned: Fri 18 Dec 2026, 10:40 (40 min after the booked end)\n\n'
            'CONDITION AT RETURN\nOdometer: 48,690 km (480 km driven). Fuel: 5/8, 3/8 of a tank less than at pickup.\n'
            'New since pickup:\n- Tyres and spare: Front left tyre cut\n\nWHAT YOUR ANSWER MEANS\n1. …',
      );
  @override
  Future<PickupCode> newCode(String sessionId) async =>
      PickupCode(code: '731205', expiresAt: DateTime.now().add(const Duration(minutes: 14, seconds: 32)));
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

void main() {
  setUpAll(setUpShots);
  Widget screen() => const UserReturnScreen(bookingId: 'b1');

  testWidgets('50-return-waiting', (tester) async {
    await shoot(tester, '50-return-waiting', screen, returns: ShotReturns(null));
  });
  testWidgets('51-return-review', (tester) async {
    await shoot(tester, '51-return-review', screen, returns: ShotReturns(session(PickupStatus.inspected)));
  });
  testWidgets('52-return-answer', (tester) async {
    await shoot(tester, '52-return-answer', screen, returns: ShotReturns(session(PickupStatus.inspected)),
        interact: (t) async {
      await t.drag(find.byType(Scrollable).first, const Offset(0, -3000));
      await t.pump(const Duration(milliseconds: 300));
      await t.tap(find.text('Something isn\'t right'));
      await t.pump(const Duration(milliseconds: 300));
      await t.drag(find.byType(Scrollable).first, const Offset(0, -3000));
      await t.pump(const Duration(milliseconds: 300));
    });
  });
  testWidgets('53-return-code', (tester) async {
    await shoot(tester, '53-return-code', screen, returns: ShotReturns(session(PickupStatus.signed, agreed: false)),
        interact: (t) async {
      await t.tap(find.text('Get a code'));
      await Future<void>.delayed(const Duration(milliseconds: 100));
      await t.pump(const Duration(milliseconds: 300));
    });
  });
  testWidgets('54-return-done', (tester) async {
    await shoot(tester, '54-return-done', screen, returns: ShotReturns(session(PickupStatus.completed, agreed: true)));
  });
}
