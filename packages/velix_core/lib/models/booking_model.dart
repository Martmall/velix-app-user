import 'car_model.dart';

/// The booking flow (backend booking-states.ts): a request waits for the partner, then for
/// payment inside a short hold; payment confirms it.
enum BookingStatus {
  awaitingPartner,
  awaitingPayment,
  confirmed,
  active,
  completed,
  cancelled,
  rejected,
  expired,
}

extension BookingStatusApi on BookingStatus {
  /// The server's name, e.g. AWAITING_PARTNER.
  String get apiName => name.replaceAllMapped(RegExp('[A-Z]'), (m) => '_${m[0]}').toUpperCase();

  /// Plain words for the customer and partner (same as the server's labels).
  String get label => switch (this) {
        BookingStatus.awaitingPartner => 'Waiting for partner',
        BookingStatus.awaitingPayment => 'Waiting for payment',
        BookingStatus.confirmed => 'Confirmed',
        BookingStatus.active => 'On trip',
        BookingStatus.completed => 'Completed',
        BookingStatus.cancelled => 'Cancelled',
        BookingStatus.rejected => 'Declined',
        BookingStatus.expired => 'Expired',
      };

  /// Not yet confirmed by payment.
  bool get isUnconfirmed => this == BookingStatus.awaitingPartner || this == BookingStatus.awaitingPayment;

  /// Finished one way or another; nothing more will happen.
  bool get isClosed =>
      this == BookingStatus.completed ||
      this == BookingStatus.cancelled ||
      this == BookingStatus.rejected ||
      this == BookingStatus.expired;

  static BookingStatus parse(Object? value) {
    final raw = '${value ?? ''}'.toUpperCase();
    // PENDING is the name used before the Week 3 booking flow.
    if (raw == 'PENDING') return BookingStatus.awaitingPartner;
    // Anything unrecognised is shown as still waiting, never as confirmed.
    return BookingStatus.values.firstWhere((s) => s.apiName == raw, orElse: () => BookingStatus.awaitingPartner);
  }
}

class BookingModel {
  final String id;
  final String carId;
  final String carName;
  final String carImage;
  final String userId;
  final String userName;
  final String partnerId;
  final DateTime startDate;
  final DateTime endDate;
  final String pickupLocation;
  final String dropoffLocation;
  final double totalPrice;
  final BookingStatus status;
  final String paymentMethod;
  final bool isKeylessUnlocked;

  // Server-computed price breakdown (booking.service.ts): totalPrice = subtotal + fee + tax.
  // The deposit is a separate refundable hold, not part of totalPrice.
  final double subtotal;
  final double fee;
  final double tax;
  final double depositAmount;
  final String? pickupLocationId;
  final String? driverId;
  final String? notes;
  final String? cancellationReason;

  /// When the partner must answer by (awaitingPartner).
  final DateTime? partnerRespondBy;

  /// When the payment hold ends and the car is released (awaitingPayment).
  final DateTime? paymentDueAt;

  /// The daily rate frozen at request time (from the price snapshot); 0 on older bookings.
  final double dailyRate;

  String get customerName => userName;

  BookingModel({
    required this.id,
    required this.carId,
    required this.carName,
    required this.carImage,
    required this.userId,
    required this.userName,
    required this.partnerId,
    required this.startDate,
    required this.endDate,
    required this.pickupLocation,
    required this.dropoffLocation,
    required this.totalPrice,
    required this.status,
    required this.paymentMethod,
    this.isKeylessUnlocked = false,
    this.subtotal = 0,
    this.fee = 0,
    this.tax = 0,
    this.depositAmount = 0,
    this.pickupLocationId,
    this.driverId,
    this.notes,
    this.cancellationReason,
    this.partnerRespondBy,
    this.paymentDueAt,
    this.dailyRate = 0,
  });

  /// Parses a booking from GET/POST /bookings. The backend returns only ids for the vehicle and
  /// the parties, so vehicle name/image/location are filled in afterwards by [withVehicle] (the
  /// same client-side join the web app does).
  factory BookingModel.fromJson(Map<String, dynamic> json) {
    double money(dynamic value) => value is num ? value.toDouble() : double.tryParse('$value') ?? 0;
    DateTime date(dynamic value) => DateTime.tryParse('${value ?? ''}')?.toLocal() ?? DateTime.now();

    DateTime? maybeDate(dynamic value) => value == null ? null : DateTime.tryParse('$value')?.toLocal();
    final snapshot = json['priceSnapshot'] is Map ? json['priceSnapshot'] as Map : const {};

    return BookingModel(
      id: (json['id'] ?? '').toString(),
      carId: (json['vehicleId'] ?? '').toString(),
      carName: '',
      carImage: '',
      userId: (json['customerId'] ?? '').toString(),
      userName: '',
      partnerId: (json['providerId'] ?? '').toString(),
      startDate: date(json['pickupAt']),
      endDate: date(json['dropoffAt']),
      pickupLocation: '',
      dropoffLocation: '',
      totalPrice: money(json['totalAmount']),
      status: BookingStatusApi.parse(json['status']),
      paymentMethod: 'Flutterwave',
      subtotal: money(json['subtotal']),
      fee: money(json['fee']),
      tax: money(json['tax']),
      depositAmount: money(json['depositAmount']),
      pickupLocationId: json['pickupLocationId']?.toString(),
      driverId: json['driverId']?.toString(),
      notes: json['notes']?.toString(),
      cancellationReason: json['cancellationReason']?.toString(),
      partnerRespondBy: maybeDate(json['partnerRespondBy']),
      paymentDueAt: maybeDate(json['paymentDueAt']),
      dailyRate: money(snapshot['dailyRate']),
    );
  }

  /// Fills in the display fields that come from the booked vehicle.
  BookingModel withVehicle(CarModel car) => copyWith(
        carName: car.name,
        carImage: car.imageUrl,
        pickupLocation: car.location,
        dropoffLocation: car.location,
      );

  int get days {
    final hours = endDate.difference(startDate).inHours;
    return hours <= 0 ? 1 : (hours / 24).ceil();
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'vehicleId': carId,
      'customerId': userId,
      'providerId': partnerId,
      'pickupAt': startDate.toUtc().toIso8601String(),
      'dropoffAt': endDate.toUtc().toIso8601String(),
      'pickupLocationId': pickupLocationId,
      'status': status.apiName,
      'subtotal': subtotal,
      'fee': fee,
      'tax': tax,
      'totalAmount': totalPrice,
      'depositAmount': depositAmount,
    };
  }

  BookingModel copyWith({
    String? id,
    String? carId,
    String? carName,
    String? carImage,
    String? userId,
    String? userName,
    String? partnerId,
    DateTime? startDate,
    DateTime? endDate,
    String? pickupLocation,
    String? dropoffLocation,
    double? totalPrice,
    BookingStatus? status,
    String? paymentMethod,
    bool? isKeylessUnlocked,
    double? subtotal,
    double? fee,
    double? tax,
    double? depositAmount,
    String? pickupLocationId,
    String? driverId,
    String? notes,
    String? cancellationReason,
    DateTime? partnerRespondBy,
    DateTime? paymentDueAt,
    double? dailyRate,
  }) {
    return BookingModel(
      id: id ?? this.id,
      carId: carId ?? this.carId,
      carName: carName ?? this.carName,
      carImage: carImage ?? this.carImage,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      partnerId: partnerId ?? this.partnerId,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      pickupLocation: pickupLocation ?? this.pickupLocation,
      dropoffLocation: dropoffLocation ?? this.dropoffLocation,
      totalPrice: totalPrice ?? this.totalPrice,
      status: status ?? this.status,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      isKeylessUnlocked: isKeylessUnlocked ?? this.isKeylessUnlocked,
      subtotal: subtotal ?? this.subtotal,
      fee: fee ?? this.fee,
      tax: tax ?? this.tax,
      depositAmount: depositAmount ?? this.depositAmount,
      pickupLocationId: pickupLocationId ?? this.pickupLocationId,
      driverId: driverId ?? this.driverId,
      notes: notes ?? this.notes,
      cancellationReason: cancellationReason ?? this.cancellationReason,
      partnerRespondBy: partnerRespondBy ?? this.partnerRespondBy,
      paymentDueAt: paymentDueAt ?? this.paymentDueAt,
      dailyRate: dailyRate ?? this.dailyRate,
    );
  }
}

/// What cancelling a booking right now would refund, under the rules frozen on it.
class CancellationQuote {
  final bool canCancel;

  /// nothing_paid, free_window, late_cancellation, cancelled_by_partner or cancelled_by_velix.
  final String rule;
  final double paidAmount;
  final double refundAmount;
  final double cancellationFee;

  /// Free cancellation until this time (pickup minus the free window).
  final DateTime? freeUntil;
  final double lateFeePercent;

  const CancellationQuote({
    required this.canCancel,
    required this.rule,
    required this.paidAmount,
    required this.refundAmount,
    required this.cancellationFee,
    required this.freeUntil,
    required this.lateFeePercent,
  });

  factory CancellationQuote.fromJson(Map<String, dynamic> json) {
    double money(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;
    return CancellationQuote(
      canCancel: json['canCancel'] == true,
      rule: '${json['rule'] ?? ''}',
      paidAmount: money(json['paidAmount']),
      refundAmount: money(json['refundAmount']),
      cancellationFee: money(json['cancellationFee']),
      freeUntil: DateTime.tryParse('${json['freeUntil'] ?? ''}')?.toLocal(),
      lateFeePercent: money(json['lateFeePercent']),
    );
  }
}
