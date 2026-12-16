import 'package:flutter_test/flutter_test.dart';
import 'package:velix_core/velix_core.dart';

/// The return session as velix-web return.service.ts sends it.
void main() {
  test('a return session carries the comparison, the answer and the clearance', () {
    final s = PickupSession.fromJson({
      'id': 'r1',
      'bookingId': 'b1',
      'kind': 'RETURN',
      'status': 'COMPLETED',
      'requiredPhotos': ['front', 'rear'],
      'photos': [],
      'checklistItems': [
        {'key': 'tyres', 'label': 'Tyres, including the spare'}
      ],
      'inspection': {'odometerKm': 12480, 'fuelEighths': 5, 'checklist': {}, 'inspectedAt': '2029-07-03T11:30:00Z'},
      'pickupReading': {'odometerKm': 12000, 'fuelEighths': 8},
      'comparison': {
        'kmDriven': 480,
        'fuelChangeEighths': -3,
        'newIssues': [
          {'key': 'tyres', 'label': 'Tyres, including the spare', 'note': 'Front left tyre cut'}
        ],
        'lateMinutes': 90
      },
      'acknowledgement': {'answer': 'disputed', 'note': 'Already cut', 'disputeId': 'd1', 'name': 'Ada Obi', 'at': '2029-07-03T11:40:00Z'},
      'clearance': null,
    });
    expect(s.isReturn, isTrue);
    expect(s.pickupOdometerKm, 12000);
    expect(s.comparison!.kmDriven, 480);
    expect(s.comparison!.newIssues.single.note, 'Front left tyre cut');
    expect(s.acknowledgement!.agreed, isFalse);
    expect(s.acknowledgement!.disputeId, 'd1');
    expect(s.signedName, 'Ada Obi');
    expect(s.cleared, isFalse);
  });

  test('a pickup session is not a return, and the code can carry a dispute', () {
    final s = PickupSession.fromJson({'id': 'p1', 'bookingId': 'b1', 'status': 'OPEN', 'requiredPhotos': [], 'photos': [], 'checklistItems': []});
    expect(s.isReturn, isFalse);
    expect(s.comparison, isNull);
    final code = PickupCode.fromJson({'code': '123456', 'expiresAt': '2029-07-03T11:55:00Z', 'disputeId': 'd1'});
    expect(code.disputeId, 'd1');
  });

  test('an uncleared return names the car', () {
    final r = UnclearedReturn.fromJson({
      'id': 'r1',
      'bookingId': 'b1',
      'completedAt': '2029-07-03T12:00:00Z',
      'acknowledgement': 'disputed',
      'vehicle': {'year': 2023, 'make': 'Lexus', 'model': 'RX 350', 'plateNumber': 'LSD-123'}
    });
    expect(r.vehicleName, '2023 Lexus RX 350');
    expect(r.disputed, isTrue);
  });
}
