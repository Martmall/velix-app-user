// The customer's pickup screens, each state the partner moves it through.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:velix_core/velix_core.dart';
import 'package:velix_user/features/bookings/user_pickup_screen.dart';

import 'harness.dart';

const _angles = ['front', 'rear', 'left', 'right', 'interior', 'dashboard'];

PickupSession session(PickupStatus status, {int photos = 6}) => PickupSession(
      id: 'ps1',
      bookingId: 'b1',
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
              odometerKm: 48210,
              fuelEighths: 6,
              checklist: {
                'body': ChecklistAnswer(ok: true),
                'glass': ChecklistAnswer(ok: true),
                'lights': ChecklistAnswer(ok: true),
                'tyres': ChecklistAnswer(ok: false, note: 'Front left tyre worn, still legal'),
                'ac': ChecklistAnswer(ok: true),
              },
              conditionNotes: 'Small scratch on the rear bumper, already there.',
            ),
      signedName: status == PickupStatus.signed ? 'Adaeze Okafor' : null,
    );

class ShotPickups implements IPickupRepository {
  ShotPickups(this.current);
  final PickupSession? current;
  @override
  Future<BookingPickup> forBooking(String bookingId) async => BookingPickup(session: current);
  @override
  Future<PickupAgreement> agreement(String sessionId) async => const PickupAgreement(
        version: 'v1-2026-12-16',
        hash: '0000000000000000000000000000000000000000000000000000000000000000',
        text: 'VELIX RENTAL AGREEMENT\n\nBooking BK-7LVXAT · Toyota Camry 2021\nPickup: Wed 16 Dec 2026, 10:00, Lekki Phase 1\n'
            'Return: Fri 18 Dec 2026, 10:00\n\n1. The renter has inspected the vehicle with the partner and accepts its condition '
            'as recorded in the photos and inspection above.\n2. The renter will return the vehicle at the agreed time and place, '
            'with the same fuel level.\n3. …',
      );
  @override
  Future<PickupCode> newCode(String sessionId) async =>
      PickupCode(code: '482913', expiresAt: DateTime.now().add(const Duration(minutes: 14, seconds: 32)));
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

void main() {
  setUpAll(setUpShots);
  Widget screen() => const UserPickupScreen(bookingId: 'b1');

  testWidgets('40-pickup-waiting', (tester) async {
    await shoot(tester, '40-pickup-waiting', screen, pickups: ShotPickups(null));
  });
  testWidgets('41-pickup-photos', (tester) async {
    await shoot(tester, '41-pickup-photos', screen, pickups: ShotPickups(session(PickupStatus.open, photos: 4)));
  });
  testWidgets('42-pickup-review', (tester) async {
    await shoot(tester, '42-pickup-review', screen, pickups: ShotPickups(session(PickupStatus.inspected)),
        interact: (t) async {
      await t.drag(find.byType(Scrollable).first, const Offset(0, -760));
      await t.pump(const Duration(milliseconds: 300));
    });
  });
  testWidgets('43-pickup-sign', (tester) async {
    await shoot(tester, '43-pickup-sign', screen, pickups: ShotPickups(session(PickupStatus.inspected)),
        interact: (t) async {
      await t.drag(find.byType(Scrollable).first, const Offset(0, -3000));
      await t.pump(const Duration(milliseconds: 300));
    });
  });
  testWidgets('44-pickup-code', (tester) async {
    await shoot(tester, '44-pickup-code', screen, pickups: ShotPickups(session(PickupStatus.signed)), interact: (t) async {
      await t.tap(find.text('Get a code'));
      await Future<void>.delayed(const Duration(milliseconds: 100));
      await t.pump(const Duration(milliseconds: 300));
    });
  });
  testWidgets('44-pickup-code (night)', (tester) async {
    await shoot(tester, '44-pickup-code', screen, pickups: ShotPickups(session(PickupStatus.signed)), mode: ThemeMode.dark,
        interact: (t) async {
      await t.tap(find.text('Get a code'));
      await Future<void>.delayed(const Duration(milliseconds: 100));
      await t.pump(const Duration(milliseconds: 300));
    });
  });
}
