import '../../models/driver_task_model.dart';
import '../../network/api_client.dart';

/// Driver tasks (velix-web driver-tasks.service.ts). The driver's own calls are under /driver;
/// the booking's tasks and removing its driver are for the partner (and the customer can read).
class DriverRemoteDataSource {
  final ApiClient _apiClient = ApiClient();

  Future<DriverProfile> me() async => DriverProfile.fromJson(ApiClient.objectFrom((await _apiClient.get('/driver/me')).data));

  Future<List<DriverTask>> tasks({bool done = false}) async {
    final response = await _apiClient.get('/driver/tasks', queryParameters: {'scope': done ? 'done' : 'open'});
    return ApiClient.listFrom(response.data).map(DriverTask.fromJson).toList();
  }

  Future<DriverTask> task(String id) async => DriverTask.fromJson(ApiClient.objectFrom((await _apiClient.get('/driver/tasks/$id')).data));

  Future<DriverTask> step(String id, DriverTaskStatus to) async {
    final response = await _apiClient.post('/driver/tasks/$id/status', data: {'status': to.apiName});
    return DriverTask.fromJson(ApiClient.objectFrom(response.data));
  }

  Future<List<DriverTask>> forBooking(String bookingId) async {
    final response = await _apiClient.get('/bookings/$bookingId/driver-tasks');
    return ApiClient.listFrom(response.data).map(DriverTask.fromJson).toList();
  }

  /// The partner's own active drivers, to choose from when assigning.
  Future<List<PartnerDriver>> partnerDrivers() async {
    final response = await _apiClient.get('/drivers', queryParameters: {'status': 'ACTIVE', 'per_page': 100});
    return ApiClient.listFrom(response.data).map(PartnerDriver.fromJson).toList();
  }

  Future<List<DriverTask>> assign(String bookingId, String driverId) async {
    final response = await _apiClient.post('/bookings/$bookingId/assign-driver', data: {'driverId': driverId});
    return ApiClient.listFrom(response.data).map(DriverTask.fromJson).toList();
  }

  Future<List<DriverTask>> unassign(String bookingId, {String? reason}) async {
    final response = await _apiClient.post('/bookings/$bookingId/unassign-driver', data: {'reason': reason});
    return ApiClient.listFrom(response.data).map(DriverTask.fromJson).toList();
  }
}
