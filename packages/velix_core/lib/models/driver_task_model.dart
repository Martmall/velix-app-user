import 'booking_model.dart';

/// A driver's job on a booking (velix-web driver-tasks.service.ts): run its pickup or its return.
/// The driver moves it forward; the handover itself makes it [DriverTaskStatus.done].
enum DriverTaskStatus { assigned, accepted, onTheWay, arrived, done, cancelled }

extension DriverTaskStatusApi on DriverTaskStatus {
  String get apiName => switch (this) {
        DriverTaskStatus.assigned => 'ASSIGNED',
        DriverTaskStatus.accepted => 'ACCEPTED',
        DriverTaskStatus.onTheWay => 'ON_THE_WAY',
        DriverTaskStatus.arrived => 'ARRIVED',
        DriverTaskStatus.done => 'DONE',
        DriverTaskStatus.cancelled => 'CANCELLED',
      };

  static DriverTaskStatus parse(Object? value) {
    final raw = '${value ?? ''}'.toUpperCase();
    return DriverTaskStatus.values.firstWhere((s) => s.apiName == raw, orElse: () => DriverTaskStatus.assigned);
  }

  bool get isOpen => this != DriverTaskStatus.done && this != DriverTaskStatus.cancelled;

  /// The step the driver takes next, if any (the handover itself finishes the job).
  DriverTaskStatus? get next => switch (this) {
        DriverTaskStatus.assigned => DriverTaskStatus.accepted,
        DriverTaskStatus.accepted => DriverTaskStatus.onTheWay,
        DriverTaskStatus.onTheWay => DriverTaskStatus.arrived,
        _ => null,
      };
}

DateTime? _date(dynamic raw) => raw is String ? DateTime.tryParse(raw)?.toLocal() : null;
String? _text(dynamic raw) => raw == null || '$raw'.isEmpty ? null : '$raw';

class DriverTask {
  final String id;
  final bool isReturn;
  final DriverTaskStatus status;
  final DateTime dueAt;
  final DateTime? acceptedAt;
  final DateTime? onTheWayAt;
  final DateTime? arrivedAt;
  final DateTime? doneAt;
  final DateTime? cancelledAt;
  final String? cancelReason;
  final String driverName;

  final String bookingId;
  final String reference;
  final BookingStatus bookingStatus;
  final DateTime pickupAt;
  final DateTime dropoffAt;
  final String carTitle;
  final String? carColor;
  final String? plate;
  final String? address;

  /// Only on the driver's own jobs; the phone only while the job is open.
  final String? customerName;
  final String? customerPhone;

  /// The pickup or return session, once the handover has been started.
  final String? handoverId;
  final String? handoverStatus;

  const DriverTask({
    required this.id,
    required this.isReturn,
    required this.status,
    required this.dueAt,
    required this.driverName,
    required this.bookingId,
    required this.reference,
    required this.bookingStatus,
    required this.pickupAt,
    required this.dropoffAt,
    required this.carTitle,
    this.acceptedAt,
    this.onTheWayAt,
    this.arrivedAt,
    this.doneAt,
    this.cancelledAt,
    this.cancelReason,
    this.carColor,
    this.plate,
    this.address,
    this.customerName,
    this.customerPhone,
    this.handoverId,
    this.handoverStatus,
  });

  bool get isOpen => status.isOpen;

  /// A return can only be driven to once the car has been picked up (the server says the same).
  bool get canHeadOut => !isReturn || bookingStatus == BookingStatus.active;

  factory DriverTask.fromJson(Map<String, dynamic> j) {
    final b = j['booking'] is Map ? Map<String, dynamic>.from(j['booking'] as Map) : <String, dynamic>{};
    final v = b['vehicle'] is Map ? Map<String, dynamic>.from(b['vehicle'] as Map) : <String, dynamic>{};
    final c = b['customer'] is Map ? Map<String, dynamic>.from(b['customer'] as Map) : null;
    final d = j['driver'] is Map ? Map<String, dynamic>.from(j['driver'] as Map) : <String, dynamic>{};
    final h = j['handover'] is Map ? Map<String, dynamic>.from(j['handover'] as Map) : null;
    final title = _text(v['title']) ?? [v['make'], v['model']].whereType<Object>().join(' ');
    final customer = c == null ? '' : [c['firstName'], c['lastName']].whereType<Object>().join(' ').trim();
    return DriverTask(
      id: '${j['id']}',
      isReturn: '${j['kind']}'.toUpperCase() == 'RETURN',
      status: DriverTaskStatusApi.parse(j['status']),
      dueAt: _date(j['dueAt']) ?? DateTime.now(),
      acceptedAt: _date(j['acceptedAt']),
      onTheWayAt: _date(j['onTheWayAt']),
      arrivedAt: _date(j['arrivedAt']),
      doneAt: _date(j['doneAt']),
      cancelledAt: _date(j['cancelledAt']),
      cancelReason: _text(j['cancelReason']),
      driverName: [d['firstName'], d['lastName']].whereType<Object>().join(' ').trim(),
      bookingId: '${b['id']}',
      reference: _text(b['reference']) ?? '',
      bookingStatus: BookingStatusApi.parse(b['status']),
      pickupAt: _date(b['pickupAt']) ?? DateTime.now(),
      dropoffAt: _date(b['dropoffAt']) ?? DateTime.now(),
      carTitle: title.isEmpty ? 'Car' : title,
      carColor: _text(v['color']),
      plate: _text(v['plateNumber']),
      address: _text(b['address']),
      customerName: customer.isEmpty ? null : customer,
      customerPhone: _text(c?['phone']),
      handoverId: _text(h?['id']),
      handoverStatus: _text(h?['status']),
    );
  }
}

/// The signed-in driver (GET /driver/me).
class DriverProfile {
  final String id;
  final String firstName;
  final String lastName;
  final String? email;
  final String? phone;
  final String? partnerName;

  const DriverProfile({required this.id, required this.firstName, required this.lastName, this.email, this.phone, this.partnerName});

  String get fullName => '$firstName $lastName'.trim();

  factory DriverProfile.fromJson(Map<String, dynamic> j) {
    final partner = j['partner'] is Map ? Map<String, dynamic>.from(j['partner'] as Map) : null;
    return DriverProfile(
      id: '${j['id']}',
      firstName: '${j['firstName'] ?? ''}',
      lastName: '${j['lastName'] ?? ''}',
      email: _text(j['email']),
      phone: _text(j['phone']),
      partnerName: _text(partner?['companyName']),
    );
  }
}

/// One of the partner's own drivers (GET /drivers), as the assign sheet lists them.
class PartnerDriver {
  final String id;
  final String firstName;
  final String lastName;
  final String? phone;
  final DateTime? licenseExpiry;

  /// Whether they've accepted the invitation, so they'll see the job in the Velix Driver app.
  final bool hasAccount;

  const PartnerDriver({required this.id, required this.firstName, required this.lastName, this.phone, this.licenseExpiry, this.hasAccount = false});

  String get fullName => '$firstName $lastName'.trim();

  bool get licenceValid => licenseExpiry == null || licenseExpiry!.isAfter(DateTime.now());

  factory PartnerDriver.fromJson(Map<String, dynamic> j) => PartnerDriver(
        id: '${j['id']}',
        firstName: '${j['firstName'] ?? ''}',
        lastName: '${j['lastName'] ?? ''}',
        phone: _text(j['phone']),
        licenseExpiry: _date(j['licenseExpiry']),
        hasAccount: _text(j['userId']) != null,
      );
}

/// What a partner sees about a booking's driver: the open task for the handover that's next.
extension BookingDriverTasks on List<DriverTask> {
  DriverTask? openFor({required bool isReturn}) {
    for (final t in this) {
      if (t.isOpen && t.isReturn == isReturn) return t;
    }
    return null;
  }
}

/// Words for a driver's progress, used by the partner and customer apps.
String driverStepLabel(DriverTaskStatus s) => switch (s) {
      DriverTaskStatus.assigned => 'Assigned',
      DriverTaskStatus.accepted => 'Accepted',
      DriverTaskStatus.onTheWay => 'On the way',
      DriverTaskStatus.arrived => 'Arrived',
      DriverTaskStatus.done => 'Done',
      DriverTaskStatus.cancelled => 'Removed',
    };
