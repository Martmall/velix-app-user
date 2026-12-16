import '../data_sources/remote/pickup_remote_data_source.dart';
import '../models/pickup_model.dart';

/// The pickup handover. Both apps use it: the partner side (open, photos, inspection,
/// complete) and the customer side (agreement, sign, new code).
abstract class IPickupRepository {
  Future<BookingPickup> forBooking(String bookingId);
  Future<PickupSession> get(String sessionId);
  Future<PickupSession> open(String bookingId);
  Future<PickupSession> uploadPhoto(String sessionId, {required String angle, required String path, required DateTime capturedAt});
  Future<PickupSession> saveInspection(
    String sessionId, {
    required int odometerKm,
    required int fuelEighths,
    required Map<String, ChecklistAnswer> checklist,
    String? conditionNotes,
  });
  Future<PickupAgreement> agreement(String sessionId);
  Future<PickupCode> sign(String sessionId, {required String fullName, required String agreementHash});
  Future<PickupCode> newCode(String sessionId);
  Future<PickupSession> complete(String sessionId, String code);
  Future<PickupSession> cancel(String sessionId, String reason);
}

class RemotePickupRepository implements IPickupRepository {
  final PickupRemoteDataSource _remote;
  RemotePickupRepository([PickupRemoteDataSource? remote]) : _remote = remote ?? PickupRemoteDataSource();

  @override
  Future<BookingPickup> forBooking(String bookingId) => _remote.forBooking(bookingId);
  @override
  Future<PickupSession> get(String sessionId) => _remote.get(sessionId);
  @override
  Future<PickupSession> open(String bookingId) => _remote.open(bookingId);
  @override
  Future<PickupSession> uploadPhoto(String sessionId, {required String angle, required String path, required DateTime capturedAt}) =>
      _remote.uploadPhoto(sessionId, angle: angle, path: path, capturedAt: capturedAt);
  @override
  Future<PickupSession> saveInspection(
    String sessionId, {
    required int odometerKm,
    required int fuelEighths,
    required Map<String, ChecklistAnswer> checklist,
    String? conditionNotes,
  }) =>
      _remote.saveInspection(sessionId,
          odometerKm: odometerKm, fuelEighths: fuelEighths, checklist: checklist, conditionNotes: conditionNotes);
  @override
  Future<PickupAgreement> agreement(String sessionId) => _remote.agreement(sessionId);
  @override
  Future<PickupCode> sign(String sessionId, {required String fullName, required String agreementHash}) =>
      _remote.sign(sessionId, fullName: fullName, agreementHash: agreementHash);
  @override
  Future<PickupCode> newCode(String sessionId) => _remote.newCode(sessionId);
  @override
  Future<PickupSession> complete(String sessionId, String code) => _remote.complete(sessionId, code);
  @override
  Future<PickupSession> cancel(String sessionId, String reason) => _remote.cancel(sessionId, reason);
}

/// The car return. The partner side (open, photos, inspection, complete, clear, uncleared) and
/// the customer side (statement, acknowledge, new code).
abstract class IReturnRepository {
  Future<BookingPickup> forBooking(String bookingId);
  Future<PickupSession> get(String sessionId);
  Future<PickupSession> open(String bookingId);
  Future<PickupSession> uploadPhoto(String sessionId, {required String angle, required String path, required DateTime capturedAt});
  Future<PickupSession> saveInspection(
    String sessionId, {
    required int odometerKm,
    required int fuelEighths,
    required Map<String, ChecklistAnswer> checklist,
    String? conditionNotes,
  });
  Future<PickupAgreement> statement(String sessionId);
  Future<PickupCode> acknowledge(String sessionId, {required bool agree, String? note, required String statementHash});
  Future<PickupCode> newCode(String sessionId);
  Future<PickupSession> complete(String sessionId, String code);
  Future<PickupSession> clear(String sessionId, {String? notes});
  Future<PickupSession> cancel(String sessionId, String reason);
  Future<List<UnclearedReturn>> uncleared();
}

class RemoteReturnRepository implements IReturnRepository {
  final PickupRemoteDataSource _remote;
  RemoteReturnRepository([PickupRemoteDataSource? remote]) : _remote = remote ?? PickupRemoteDataSource.returns();

  @override
  Future<BookingPickup> forBooking(String bookingId) => _remote.forBooking(bookingId);
  @override
  Future<PickupSession> get(String sessionId) => _remote.get(sessionId);
  @override
  Future<PickupSession> open(String bookingId) => _remote.open(bookingId);
  @override
  Future<PickupSession> uploadPhoto(String sessionId, {required String angle, required String path, required DateTime capturedAt}) =>
      _remote.uploadPhoto(sessionId, angle: angle, path: path, capturedAt: capturedAt);
  @override
  Future<PickupSession> saveInspection(
    String sessionId, {
    required int odometerKm,
    required int fuelEighths,
    required Map<String, ChecklistAnswer> checklist,
    String? conditionNotes,
  }) =>
      _remote.saveInspection(sessionId,
          odometerKm: odometerKm, fuelEighths: fuelEighths, checklist: checklist, conditionNotes: conditionNotes);
  @override
  Future<PickupAgreement> statement(String sessionId) => _remote.statement(sessionId);
  @override
  Future<PickupCode> acknowledge(String sessionId, {required bool agree, String? note, required String statementHash}) =>
      _remote.acknowledge(sessionId, agree: agree, note: note, statementHash: statementHash);
  @override
  Future<PickupCode> newCode(String sessionId) => _remote.newCode(sessionId);
  @override
  Future<PickupSession> complete(String sessionId, String code) => _remote.complete(sessionId, code);
  @override
  Future<PickupSession> clear(String sessionId, {String? notes}) => _remote.clear(sessionId, notes: notes);
  @override
  Future<PickupSession> cancel(String sessionId, String reason) => _remote.cancel(sessionId, reason);
  @override
  Future<List<UnclearedReturn>> uncleared() => _remote.uncleared();
}
