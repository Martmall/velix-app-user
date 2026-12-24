import '../data_sources/remote/driver_remote_data_source.dart';
import '../models/driver_task_model.dart';

/// Driver jobs. The driver app uses the first four; the partner app reads a booking's tasks and
/// can take the driver off (assigning stays on IBookingRepository.assignDriver).
abstract class IDriverRepository {
  Future<DriverProfile> me();
  Future<List<DriverTask>> tasks({bool done = false});
  Future<DriverTask> task(String id);
  Future<DriverTask> step(String id, DriverTaskStatus to);
  Future<List<DriverTask>> forBooking(String bookingId);
  Future<List<DriverTask>> unassign(String bookingId, {String? reason});
}

class RemoteDriverRepository implements IDriverRepository {
  final DriverRemoteDataSource _remote = DriverRemoteDataSource();

  @override
  Future<DriverProfile> me() => _remote.me();
  @override
  Future<List<DriverTask>> tasks({bool done = false}) => _remote.tasks(done: done);
  @override
  Future<DriverTask> task(String id) => _remote.task(id);
  @override
  Future<DriverTask> step(String id, DriverTaskStatus to) => _remote.step(id, to);
  @override
  Future<List<DriverTask>> forBooking(String bookingId) => _remote.forBooking(bookingId);
  @override
  Future<List<DriverTask>> unassign(String bookingId, {String? reason}) => _remote.unassign(bookingId, reason: reason);
}
