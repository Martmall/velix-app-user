import 'package:dio/dio.dart';

import '../../models/pickup_model.dart';
import '../../network/api_client.dart';

/// The pickup handover routes (velix-web pickup.routes.ts).
class PickupRemoteDataSource {
  final ApiClient _apiClient = ApiClient();

  PickupSession _session(Response<dynamic> response) => PickupSession.fromJson(ApiClient.objectFrom(response.data));

  Future<BookingPickup> forBooking(String bookingId) async {
    final response = await _apiClient.get('/bookings/$bookingId/pickup');
    final body = response.data is Map ? Map<String, dynamic>.from(response.data as Map) : <String, dynamic>{};
    final data = body['data'];
    return BookingPickup(
      session: data is Map ? PickupSession.fromJson(Map<String, dynamic>.from(data)) : null,
      canOpen: body['canOpen'] == true,
    );
  }

  Future<PickupSession> get(String sessionId) async => _session(await _apiClient.get('/pickups/$sessionId'));

  Future<PickupSession> open(String bookingId) async => _session(await _apiClient.post('/bookings/$bookingId/pickup'));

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
    return _session(await _apiClient.post('/pickups/$sessionId/photos', data: form));
  }

  Future<PickupSession> saveInspection(
    String sessionId, {
    required int odometerKm,
    required int fuelEighths,
    required Map<String, ChecklistAnswer> checklist,
    String? conditionNotes,
  }) async {
    final response = await _apiClient.post('/pickups/$sessionId/inspection', data: {
      'odometerKm': odometerKm,
      'fuelEighths': fuelEighths,
      'checklist': checklist.map((k, v) => MapEntry(k, v.toJson())),
      if ((conditionNotes ?? '').trim().isNotEmpty) 'conditionNotes': conditionNotes!.trim(),
    });
    return _session(response);
  }

  Future<PickupAgreement> agreement(String sessionId) async {
    final j = ApiClient.objectFrom((await _apiClient.get('/pickups/$sessionId/agreement')).data);
    return PickupAgreement(version: '${j['version']}', text: '${j['text']}', hash: '${j['hash']}');
  }

  Future<PickupCode> sign(String sessionId, {required String fullName, required String agreementHash}) async {
    final response = await _apiClient.post('/pickups/$sessionId/sign', data: {'fullName': fullName, 'agreementHash': agreementHash});
    return PickupCode.fromJson(ApiClient.objectFrom(response.data));
  }

  Future<PickupCode> newCode(String sessionId) async =>
      PickupCode.fromJson(ApiClient.objectFrom((await _apiClient.post('/pickups/$sessionId/code')).data));

  Future<PickupSession> complete(String sessionId, String code) async {
    final response = await _apiClient.post('/pickups/$sessionId/complete', data: {'code': code});
    return _session(response);
  }

  Future<PickupSession> cancel(String sessionId, String reason) async =>
      _session(await _apiClient.post('/pickups/$sessionId/cancel', data: {'reason': reason}));
}
