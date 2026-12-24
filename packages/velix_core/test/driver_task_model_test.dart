import 'package:flutter_test/flutter_test.dart';
import 'package:velix_core/velix_core.dart';

Map<String, dynamic> job({String kind = 'PICKUP', String status = 'ASSIGNED', String bookingStatus = 'CONFIRMED', Map<String, dynamic>? customer}) => {
      'id': 'dt_1',
      'kind': kind,
      'status': status,
      'dueAt': '2027-01-04T09:00:00.000Z',
      'onTheWayAt': null,
      'driver': {'id': 'drv_1', 'firstName': 'Tunde', 'lastName': 'Bello'},
      'booking': {
        'id': 'cmwp47c5u000ef5kcc07lvxat',
        'reference': 'BK-7LVXAT',
        'status': bookingStatus,
        'pickupAt': '2027-01-04T09:00:00.000Z',
        'dropoffAt': '2027-01-06T09:00:00.000Z',
        'vehicle': {'title': 'Lexus RX 350', 'make': 'Lexus', 'model': 'RX 350', 'color': 'Black', 'plateNumber': 'LSD-123AB'},
        'address': '1 Admiralty Way, Lekki',
        'customer': customer ?? {'firstName': 'Chioma', 'lastName': 'Obi', 'phone': '+2348011112222'},
      },
      'handover': {'id': 'ps_1', 'status': 'OPEN'},
    };

void main() {
  test('reads a job as the API sends it', () {
    final t = DriverTask.fromJson(job());
    expect(t.isReturn, isFalse);
    expect(t.status, DriverTaskStatus.assigned);
    expect(t.status.next, DriverTaskStatus.accepted);
    expect(t.reference, 'BK-7LVXAT');
    expect(t.bookingStatus, BookingStatus.confirmed);
    expect(t.carTitle, 'Lexus RX 350');
    expect(t.plate, 'LSD-123AB');
    expect(t.address, '1 Admiralty Way, Lekki');
    expect(t.customerName, 'Chioma Obi');
    expect(t.customerPhone, '+2348011112222');
    expect(t.handoverId, 'ps_1');
    expect(t.driverName, 'Tunde Bello');
    expect(t.isOpen, isTrue);
  });

  test('steps run accepted, on the way, arrived; the handover finishes the job', () {
    expect(DriverTaskStatusApi.parse('ON_THE_WAY'), DriverTaskStatus.onTheWay);
    expect(DriverTaskStatus.onTheWay.apiName, 'ON_THE_WAY');
    expect(DriverTaskStatus.onTheWay.next, DriverTaskStatus.arrived);
    expect(DriverTaskStatus.arrived.next, isNull);
    expect(DriverTaskStatus.done.isOpen, isFalse);
    expect(DriverTaskStatus.cancelled.isOpen, isFalse);
  });

  test("a return can't be driven to before the car is out", () {
    expect(DriverTask.fromJson(job(kind: 'RETURN')).canHeadOut, isFalse);
    expect(DriverTask.fromJson(job(kind: 'RETURN', bookingStatus: 'ACTIVE')).canHeadOut, isTrue);
    expect(DriverTask.fromJson(job()).canHeadOut, isTrue);
  });

  test('a finished job has no phone number', () {
    final t = DriverTask.fromJson(job(status: 'DONE', customer: {'firstName': 'Chioma', 'lastName': 'Obi', 'phone': null}));
    expect(t.customerPhone, isNull);
    expect(t.isOpen, isFalse);
  });

  test('the driver profile', () {
    final p = DriverProfile.fromJson({'id': 'drv_1', 'firstName': 'Tunde', 'lastName': 'Bello', 'partner': {'companyName': 'Lekki Prestige Motors'}});
    expect(p.fullName, 'Tunde Bello');
    expect(p.partnerName, 'Lekki Prestige Motors');
  });

  test('a partner driver: account and licence', () {
    final d = PartnerDriver.fromJson({'id': 'drv_1', 'firstName': 'Tunde', 'lastName': 'Bello', 'userId': 'u1', 'licenseExpiry': '2031-01-01T00:00:00.000Z'});
    expect(d.fullName, 'Tunde Bello');
    expect(d.hasAccount, isTrue);
    expect(d.licenceValid, isTrue);
    expect(PartnerDriver.fromJson({'id': 'drv_2', 'firstName': 'A', 'lastName': 'B', 'userId': null}).hasAccount, isFalse);
  });

  test("the partner sees the open task for the handover that's next", () {
    final tasks = [
      DriverTask.fromJson(job(status: 'DONE')),
      DriverTask.fromJson({...job(kind: 'RETURN', status: 'ON_THE_WAY', bookingStatus: 'ACTIVE'), 'id': 'dt_2'}),
    ];
    expect(tasks.openFor(isReturn: false), isNull);
    expect(tasks.openFor(isReturn: true)?.id, 'dt_2');
    expect(driverStepLabel(DriverTaskStatus.onTheWay), 'On the way');
  });
}
