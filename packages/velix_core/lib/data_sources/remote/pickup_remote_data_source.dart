import 'package:dio/dio.dart';

import '../../models/pickup_model.dart';
import '../../network/api_client.dart';

/// The pickup handover and car return routes (velix-web pickup.routes.ts). The two share their
/// shape: `/bookings/:id/pickup` + `/pickups/:id/...`, and `/bookings/:id/return` +
/// `/returns/:id/...`. Use [PickupRemoteDataSource.returns] for the return.
class PickupRemoteDataSource {
  final ApiClient _apiClient = ApiClient();
  final String _one;
  final String _many;

  PickupRemoteDataSource() : _one = 'pickup', _many = 'pickups';
  PickupRemoteDataSource.returns() : _one = 'return', _many = 'returns';

  PickupSession _session(Response<dynamic> response) => PickupSession.fromJson(ApiClient.objectFrom(response.data));

  Future<BookingPickup> forBooking(String bookingId) async {
    final response = await _apiClient.get('/bookings/$bookingId/$_one');
    final body = response.data is Map ? Map<String, dynamic>.from(response.data as Map) : <String, dynamic>{};
    final data = body['data'];
    return BookingPickup(
      session: data is Map ? PickupSession.fromJson(Map<String, dynamic>.from(data)) : null,
      canOpen: body['canOpen'] == true,
    );
  }

  Future<PickupSession> get(String sessionId) async => _session(await _apiClient.get('/$_many/$sessionId'));

  Future<PickupSession> open(String bookingId) async => _session(await _apiClient.post('/bookings/$bookingId/$_one'));

  /// [path] is a photo the app's camera just took; [capturedAt] is when it was taken.
  Future<PickupSession> uploadPhoto(
    String sessionId, {
    required String angle,
    required String path,
    required DateTime capturedAt,
  }) async {
    final lower = path.toLowerCase();
    final type = lower.endsWith('.png')
        ? DioMediaType('image', 'png')
        : lower.endsWith('.webp')
            ? DioMediaType('image', 'webp')
            : DioMediaType('image', 'jpeg');
    final form = FormData.fromMap({
      'angle': angle,
      'capturedAt': capturedAt.toUtc().toIso8601String(),
      'source': 'camera',
      'photo': await MultipartFile.fromFile(path, filename: '$angle.${type.subtype == 'jpeg' ? 'jpg' : type.subtype}', contentType: type),
    });
    return _session(await _apiClient.post('/$_many/$sessionId/photos', data: form));
  }

  Future<PickupSession> saveInspection(
    String sessionId, {
    required int odometerKm,
    required int fuelEighths,
    required Map<String, ChecklistAnswer> checklist,
    String? conditionNotes,
  }) async {
    final response = await _apiClient.post('/$_many/$sessionId/inspection', data: {
      'odometerKm': odometerKm,
      'fuelEighths': fuelEighths,
      'checklist': checklist.map((k, v) => MapEntry(k, v.toJson())),
      if ((conditionNotes ?? '').trim().isNotEmpty) 'conditionNotes': conditionNotes!.trim(),
    });
    return _session(response);
  }

  Future<PickupAgreement> agreement(String sessionId) async {
    final j = ApiClient.objectFrom((await _apiClient.get('/$_many/$sessionId/agreement')).data);
    return PickupAgreement(version: '${j['version']}', text: '${j['text']}', hash: '${j['hash']}');
  }

  Future<PickupCode> sign(String sessionId, {required String fullName, required String agreementHash}) async {
    final response = await _apiClient.post('/$_many/$sessionId/sign', data: {'fullName': fullName, 'agreementHash': agreementHash});
    return PickupCode.fromJson(ApiClient.objectFrom(response.data));
  }

  Future<PickupCode> newCode(String sessionId) async =>
      PickupCode.fromJson(ApiClient.objectFrom((await _apiClient.post('/$_many/$sessionId/code')).data));

  Future<PickupSession> complete(String sessionId, String code) async {
    final response = await _apiClient.post('/$_many/$sessionId/complete', data: {'code': code});
    return _session(response);
  }

  Future<PickupSession> cancel(String sessionId, String reason) async =>
      _session(await _apiClient.post('/$_many/$sessionId/cancel', data: {'reason': reason}));

  // Return only -------------------------------------------------------------------------------

  /// The return statement the customer answers, with its hash.
  Future<PickupAgreement> statement(String sessionId) async {
    final j = ApiClient.objectFrom((await _apiClient.get('/$_many/$sessionId/statement')).data);
    return PickupAgreement(version: '${j['version']}', text: '${j['text']}', hash: '${j['hash']}');
  }

  /// Agree with the return statement, or disagree with a [note] (which opens a dispute).
  Future<PickupCode> acknowledge(String sessionId, {required bool agree, String? note, required String statementHash}) async {
    final response = await _apiClient.post('/$_many/$sessionId/acknowledge', data: {
      'agree': agree,
      if ((note ?? '').trim().isNotEmpty) 'note': note!.trim(),
      'statementHash': statementHash,
    });
    return PickupCode.fromJson(ApiClient.objectFrom(response.data));
  }

  Future<PickupSession> clear(String sessionId, {String? notes}) async => _session(await _apiClient
      .post('/$_many/$sessionId/clear', data: {if ((notes ?? '').trim().isNotEmpty) 'notes': notes!.trim()}));

  Future<List<UnclearedReturn>> uncleared() async {
    final response = await _apiClient.get('/$_many/uncleared');
    final body = response.data is Map ? Map<String, dynamic>.from(response.data as Map) : <String, dynamic>{};
    final data = body['data'];
    return data is List ? data.whereType<Map>().map((m) => UnclearedReturn.fromJson(Map<String, dynamic>.from(m))).toList() : const [];
  }
}
