/// The pickup handover and the car return (velix-web pickup.service.ts, return.service.ts). Both
/// are the same kind of session; a return adds what changed since pickup, the customer's answer
/// and the partner's clearance. The server enforces every step; these models only carry what it
/// returns.
enum PickupStatus { open, inspected, signed, completed, cancelled }

PickupStatus _status(String? raw) => switch ((raw ?? '').toUpperCase()) {
      'INSPECTED' => PickupStatus.inspected,
      'SIGNED' => PickupStatus.signed,
      'COMPLETED' => PickupStatus.completed,
      'CANCELLED' => PickupStatus.cancelled,
      _ => PickupStatus.open,
    };

DateTime? _date(dynamic raw) => raw is String ? DateTime.tryParse(raw)?.toLocal() : null;

/// Plain names for the photo angles in the admin setting `evidence.pickup_photos`.
String pickupAngleLabel(String angle) => switch (angle) {
      'front' => 'Front',
      'rear' => 'Back',
      'left' => 'Left side',
      'right' => 'Right side',
      'interior' => 'Inside',
      'dashboard' => 'Dashboard (mileage and fuel)',
      'customer' => 'Customer with the car',
      _ => angle.isEmpty ? angle : angle[0].toUpperCase() + angle.substring(1),
    };

String fuelLabel(int eighths) => switch (eighths) {
      8 => 'Full',
      0 => 'Empty',
      4 => 'Half',
      _ => '$eighths/8',
    };

class PickupPhoto {
  final String angle;
  final DateTime? capturedAt;
  final String? url;
  const PickupPhoto({required this.angle, this.capturedAt, this.url});

  factory PickupPhoto.fromJson(Map<String, dynamic> j) =>
      PickupPhoto(angle: '${j['angle'] ?? ''}', capturedAt: _date(j['capturedAt']), url: j['url'] as String?);
}

class ChecklistItem {
  final String key;
  final String label;
  const ChecklistItem(this.key, this.label);
}

class ChecklistAnswer {
  final bool ok;
  final String? note;
  const ChecklistAnswer({required this.ok, this.note});

  Map<String, dynamic> toJson() => {'ok': ok, if (!ok && (note ?? '').trim().isNotEmpty) 'note': note!.trim()};
}

class PickupInspection {
  final int odometerKm;
  final int fuelEighths;
  final Map<String, ChecklistAnswer> checklist;
  final String? conditionNotes;
  const PickupInspection({required this.odometerKm, required this.fuelEighths, required this.checklist, this.conditionNotes});

  factory PickupInspection.fromJson(Map<String, dynamic> j) {
    final raw = j['checklist'] is Map ? Map<String, dynamic>.from(j['checklist'] as Map) : <String, dynamic>{};
    return PickupInspection(
      odometerKm: (j['odometerKm'] as num?)?.toInt() ?? 0,
      fuelEighths: (j['fuelEighths'] as num?)?.toInt() ?? 0,
      checklist: raw.map((k, v) {
        final m = v is Map ? v : const {};
        return MapEntry(k, ChecklistAnswer(ok: m['ok'] == true, note: m['note'] as String?));
      }),
      conditionNotes: j['conditionNotes'] as String?,
    );
  }
}

/// What changed between the pickup and the return inspection (return sessions only).
class ReturnComparison {
  final int kmDriven;

  /// Return minus pickup, in eighths of a tank: negative means it came back with less.
  final int fuelChangeEighths;
  final List<({String key, String label, String? note})> newIssues;
  final int lateMinutes;
  const ReturnComparison({required this.kmDriven, required this.fuelChangeEighths, required this.newIssues, required this.lateMinutes});

  factory ReturnComparison.fromJson(Map<String, dynamic> j) => ReturnComparison(
        kmDriven: (j['kmDriven'] as num?)?.toInt() ?? 0,
        fuelChangeEighths: (j['fuelChangeEighths'] as num?)?.toInt() ?? 0,
        newIssues: (j['newIssues'] as List? ?? const [])
            .whereType<Map>()
            .map((m) => (key: '${m['key']}', label: '${m['label']}', note: m['note'] as String?))
            .toList(),
        lateMinutes: (j['lateMinutes'] as num?)?.toInt() ?? 0,
      );
}

/// The customer's answer to the return statement.
class ReturnAcknowledgement {
  final bool agreed;
  final String? note;
  final String? disputeId;
  final String? name;
  final DateTime? at;
  const ReturnAcknowledgement({required this.agreed, this.note, this.disputeId, this.name, this.at});

  factory ReturnAcknowledgement.fromJson(Map<String, dynamic> j) => ReturnAcknowledgement(
        agreed: j['answer'] == 'agreed',
        note: j['note'] as String?,
        disputeId: j['disputeId'] as String?,
        name: j['name'] as String?,
        at: _date(j['at']),
      );
}

class PickupSession {
  final String id;
  final String bookingId;

  /// True for a return session (kind RETURN), false for a pickup.
  final bool isReturn;
  final PickupStatus status;
  final List<String> requiredPhotos;
  final List<PickupPhoto> photos;
  final List<ChecklistItem> checklistItems;
  final PickupInspection? inspection;
  final String? signedName;
  final DateTime? signedAt;
  final DateTime? codeExpiresAt;
  final DateTime? codeLockedUntil;
  final DateTime? completedAt;
  final String? cancelReason;

  /// Return only: the pickup reading it's measured against, and what changed.
  final int? pickupOdometerKm;
  final int? pickupFuelEighths;
  final ReturnComparison? comparison;
  final ReturnAcknowledgement? acknowledgement;
  final DateTime? clearedAt;
  final String? clearanceNotes;

  const PickupSession({
    required this.id,
    required this.bookingId,
    this.isReturn = false,
    required this.status,
    required this.requiredPhotos,
    required this.photos,
    required this.checklistItems,
    this.inspection,
    this.signedName,
    this.signedAt,
    this.codeExpiresAt,
    this.codeLockedUntil,
    this.completedAt,
    this.cancelReason,
    this.pickupOdometerKm,
    this.pickupFuelEighths,
    this.comparison,
    this.acknowledgement,
    this.clearedAt,
    this.clearanceNotes,
  });

  bool get cleared => clearedAt != null;

  PickupPhoto? photoFor(String angle) => photos.where((p) => p.angle == angle).firstOrNull;
  int get photosTaken => requiredPhotos.where((a) => photoFor(a) != null).length;
  bool get allPhotosTaken => photosTaken == requiredPhotos.length;

  factory PickupSession.fromJson(Map<String, dynamic> j) {
    List<Map<String, dynamic>> maps(dynamic raw) =>
        raw is List ? raw.whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList() : const [];
    Map<String, dynamic>? map(dynamic raw) => raw is Map ? Map<String, dynamic>.from(raw) : null;
    final signature = map(j['signature']);
    final ack = map(j['acknowledgement']);
    final pickupReading = map(j['pickupReading']);
    final comparison = map(j['comparison']);
    final clearance = map(j['clearance']);
    return PickupSession(
      id: '${j['id']}',
      bookingId: '${j['bookingId']}',
      isReturn: '${j['kind']}'.toUpperCase() == 'RETURN',
      status: _status(j['status'] as String?),
      requiredPhotos: (j['requiredPhotos'] as List? ?? const []).map((e) => '$e').toList(),
      photos: maps(j['photos']).map(PickupPhoto.fromJson).toList(),
      checklistItems: maps(j['checklistItems']).map((m) => ChecklistItem('${m['key']}', '${m['label']}')).toList(),
      inspection: j['inspection'] is Map ? PickupInspection.fromJson(Map<String, dynamic>.from(j['inspection'] as Map)) : null,
      signedName: (signature ?? ack)?['name'] as String?,
      signedAt: _date(signature?['signedAt'] ?? ack?['at']),
      codeExpiresAt: _date(j['codeExpiresAt']),
      codeLockedUntil: _date(j['codeLockedUntil']),
      completedAt: _date(j['completedAt']),
      cancelReason: j['cancelReason'] as String?,
      pickupOdometerKm: (pickupReading?['odometerKm'] as num?)?.toInt(),
      pickupFuelEighths: (pickupReading?['fuelEighths'] as num?)?.toInt(),
      comparison: comparison == null ? null : ReturnComparison.fromJson(comparison),
      acknowledgement: ack == null ? null : ReturnAcknowledgement.fromJson(ack),
      clearedAt: _date(clearance?['clearedAt']),
      clearanceNotes: clearance?['notes'] as String?,
    );
  }
}

/// The booking's current pickup (null before one starts) and whether the caller can start one.
class BookingPickup {
  final PickupSession? session;
  final bool canOpen;
  const BookingPickup({this.session, this.canOpen = false});
}

class PickupAgreement {
  final String version;
  final String text;
  final String hash;
  const PickupAgreement({required this.version, required this.text, required this.hash});
}

/// The customer's pickup or return code. The server returns it only when it's made, never again.
class PickupCode {
  final String code;
  final DateTime expiresAt;

  /// Return only: the dispute opened because the customer disagreed.
  final String? disputeId;
  const PickupCode({required this.code, required this.expiresAt, this.disputeId});

  factory PickupCode.fromJson(Map<String, dynamic> j) =>
      PickupCode(code: '${j['code']}', expiresAt: _date(j['expiresAt']) ?? DateTime.now(), disputeId: j['disputeId'] as String?);
}

/// A completed return still waiting for the partner to clear the car (GET /returns/uncleared).
class UnclearedReturn {
  final String id;
  final String bookingId;
  final DateTime? completedAt;
  final bool disputed;
  final String vehicleName;
  final String? plateNumber;
  const UnclearedReturn({
    required this.id,
    required this.bookingId,
    this.completedAt,
    this.disputed = false,
    required this.vehicleName,
    this.plateNumber,
  });

  factory UnclearedReturn.fromJson(Map<String, dynamic> j) {
    final v = j['vehicle'] is Map ? Map<String, dynamic>.from(j['vehicle'] as Map) : const <String, dynamic>{};
    return UnclearedReturn(
      id: '${j['id']}',
      bookingId: '${j['bookingId']}',
      completedAt: _date(j['completedAt']),
      disputed: j['acknowledgement'] == 'disputed',
      vehicleName: [v['year'], v['make'], v['model']].where((e) => e != null && '$e'.isNotEmpty).join(' '),
      plateNumber: v['plateNumber'] as String?,
    );
  }
}
