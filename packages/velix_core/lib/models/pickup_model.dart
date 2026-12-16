/// The pickup handover (velix-web pickup.service.ts). The server enforces every step; these
/// models only carry what it returns.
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

class PickupSession {
  final String id;
  final String bookingId;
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

  const PickupSession({
    required this.id,
    required this.bookingId,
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
  });

  PickupPhoto? photoFor(String angle) => photos.where((p) => p.angle == angle).firstOrNull;
  int get photosTaken => requiredPhotos.where((a) => photoFor(a) != null).length;
  bool get allPhotosTaken => photosTaken == requiredPhotos.length;

  factory PickupSession.fromJson(Map<String, dynamic> j) {
    List<Map<String, dynamic>> maps(dynamic raw) =>
        raw is List ? raw.whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList() : const [];
    final signature = j['signature'] is Map ? Map<String, dynamic>.from(j['signature'] as Map) : null;
    return PickupSession(
      id: '${j['id']}',
      bookingId: '${j['bookingId']}',
      status: _status(j['status'] as String?),
      requiredPhotos: (j['requiredPhotos'] as List? ?? const []).map((e) => '$e').toList(),
      photos: maps(j['photos']).map(PickupPhoto.fromJson).toList(),
      checklistItems: maps(j['checklistItems']).map((m) => ChecklistItem('${m['key']}', '${m['label']}')).toList(),
      inspection: j['inspection'] is Map ? PickupInspection.fromJson(Map<String, dynamic>.from(j['inspection'] as Map)) : null,
      signedName: signature?['name'] as String?,
      signedAt: _date(signature?['signedAt']),
      codeExpiresAt: _date(j['codeExpiresAt']),
      codeLockedUntil: _date(j['codeLockedUntil']),
      completedAt: _date(j['completedAt']),
      cancelReason: j['cancelReason'] as String?,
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

/// The customer's pickup code. The server returns it only when it's made, never again.
class PickupCode {
  final String code;
  final DateTime expiresAt;
  const PickupCode({required this.code, required this.expiresAt});

  factory PickupCode.fromJson(Map<String, dynamic> j) =>
      PickupCode(code: '${j['code']}', expiresAt: _date(j['expiresAt']) ?? DateTime.now());
}
