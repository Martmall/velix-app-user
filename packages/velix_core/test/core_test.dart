import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:velix_core/velix_core.dart';

// Fixtures are trimmed copies of real responses captured from the backend (GET /vehicle-list,
// POST /bookings), so these tests pin the app to the actual API contract.

final vehicleJson = <String, dynamic>{
  'id': 'cmw0mxkxr001nrrusb2tuxi1o',
  'provider_id': 'cmw0mx3dd0012mmusgkxyy5f7',
  'provider_name': 'TEST - Jos Plateau Motors',
  'title': 'Hyundai Tucson 2023',
  'make': 'Hyundai',
  'model': 'Tucson',
  'year': 2023,
  'seats': 5,
  'transmission': 'automatic',
  'fuel_type': 'petrol',
  'daily_rate': 70000,
  'category': 'SUV',
  'average_rating': null,
  'review_count': 0,
  'status': 'AVAILABLE',
  'features': <dynamic>[],
  'location': {
    'id': 'cmw0mxkxp001mrrusg5xl9m81',
    'address': '30 Test Street, Jos',
    'city': 'Jos',
  },
  'images': <dynamic>[],
  'photos': <dynamic>[],
  'main_image': null,
};

final bookingJson = <String, dynamic>{
  'id': 'cmw0myadz0001u8us52q9vkqu',
  'customerId': 'cmw0mplv40001h9ussyi23xo9',
  'providerId': 'cmw0mx3dd0012mmusgkxyy5f7',
  'vehicleId': 'cmw0mxkxr001nrrusb2tuxi1o',
  'pickupLocationId': 'cmw0mxkxp001mrrusg5xl9m81',
  'pickupAt': '2026-12-01T10:00:00.000Z',
  'dropoffAt': '2026-12-04T10:00:00.000Z',
  'status': 'PENDING',
  'subtotal': 210000,
  'fee': 21000,
  'tax': 17325,
  'totalAmount': 248325,
  'depositAmount': 49665,
};

void main() {
  group('PricingService mirrors the backend calculateBookingPricing()', () {
    test('matches a real server-priced booking exactly', () {
      final b = PricingService.calculatePrice(
        baseRatePerDay: 70000,
        pickupDate: DateTime.utc(2026, 12, 1, 10),
        returnDate: DateTime.utc(2026, 12, 4, 10),
      );
      expect(b.days, 3);
      expect(b.subtotal, 210000);
      expect(b.serviceFee, 21000);
      expect(b.vat, 17325);
      expect(b.grandTotal, 248325);
      expect(b.securityDeposit, 49665);
    });

    test('a partial day counts as a whole day, minimum 1', () {
      final start = DateTime.utc(2026, 12, 1, 10);
      expect(PricingService.calculatePrice(baseRatePerDay: 1000, pickupDate: start, returnDate: start.add(const Duration(hours: 25))).days, 2);
      expect(PricingService.calculatePrice(baseRatePerDay: 1000, pickupDate: start, returnDate: start.add(const Duration(hours: 2))).days, 1);
    });

    test('never shows add-ons or discounts the backend cannot charge', () {
      final b = PricingService.calculatePrice(
        baseRatePerDay: 1000,
        pickupDate: DateTime.utc(2026, 1, 1),
        returnDate: DateTime.utc(2026, 1, 2),
      );
      expect([b.chauffeurTotal, b.childSeatTotal, b.discount], [0, 0, 0]);
    });
  });

  group('CarModel.fromJson', () {
    test('parses the backend vehicle shape, including the pickup location id', () {
      final car = CarModel.fromJson(vehicleJson);
      expect(car.id, 'cmw0mxkxr001nrrusb2tuxi1o');
      expect(car.name, 'Hyundai Tucson 2023');
      expect(car.brand, 'Hyundai');
      expect(car.pricePerDay, 70000);
      expect(car.category, 'SUV');
      expect(car.locationId, 'cmw0mxkxp001mrrusg5xl9m81');
      expect(car.location, '30 Test Street, Jos, Jos');
      expect(car.partnerName, 'TEST - Jos Plateau Motors');
      expect(car.isAvailable, isTrue);
      expect(car.transmission, 'Automatic');
    });

    test('does not invent a rating or features the partner never listed', () {
      final car = CarModel.fromJson(vehicleJson);
      expect(car.rating, 0);
      expect(car.features, isEmpty);
    });

    test('car types read as words, not API codes', () {
      expect(CarModel.fromJson({...vehicleJson, 'category': 'VAN_MINIBUS'}).categoryLabel, 'Van / Minibus');
      expect(CarModel.fromJson({...vehicleJson, 'category': 'SUV'}).categoryLabel, 'SUV');
      expect(carCategoryLabel('CONVERTIBLE'), 'Convertible');
    });

    test('a car with no photos has no photo, not a stock picture of another car', () {
      final car = CarModel.fromJson({...vehicleJson, 'images': [], 'photos': [], 'image': null, 'primary_image': null});
      expect(car.imageUrl, isEmpty);
      expect(car.galleryImages, isEmpty);
    });

    test("reads the listing's review state, for the partner's own cars", () {
      final pending = CarModel.fromJson({...vehicleJson, 'moderation_status': 'PENDING'});
      expect(pending.awaitingReview, isTrue);
      final refused = CarModel.fromJson({...vehicleJson, 'moderation_status': 'REJECTED', 'moderation_reason': 'Photos are blurry'});
      expect(refused.refused, isTrue);
      expect(refused.moderationReason, 'Photos are blurry');
      // Older servers don't send it: not "waiting", not "refused".
      expect(CarModel.fromJson(vehicleJson).moderationStatus, isNull);
      expect(CarModel.fromJson({...vehicleJson, 'status': 'MAINTENANCE'}).status, 'MAINTENANCE');
    });
  });

  group('BookingModel.fromJson', () {
    test('parses the backend booking shape with the server totals', () {
      final b = BookingModel.fromJson(bookingJson);
      expect(b.carId, 'cmw0mxkxr001nrrusb2tuxi1o');
      expect(b.userId, 'cmw0mplv40001h9ussyi23xo9');
      expect(b.partnerId, 'cmw0mx3dd0012mmusgkxyy5f7');
      // The fixture says PENDING, the name used before the Week 3 booking flow.
      expect(b.status, BookingStatus.awaitingPartner);
      expect(b.totalPrice, 248325);
      expect(b.depositAmount, 49665);
      expect(b.startDate.toUtc(), DateTime.utc(2026, 12, 1, 10));
      expect(b.days, 3);
    });

    test('an unknown status is shown as still waiting, never as confirmed', () {
      final b = BookingModel.fromJson({...bookingJson, 'status': 'SOMETHING_NEW'});
      expect(b.status, BookingStatus.awaitingPartner);
    });

    test('reads every server state by its API name, and writes it back the same way', () {
      for (final status in BookingStatus.values) {
        final b = BookingModel.fromJson({...bookingJson, 'status': status.apiName});
        expect(b.status, status);
        expect(b.toJson()['status'], status.apiName);
      }
      expect(BookingStatus.awaitingPartner.apiName, 'AWAITING_PARTNER');
      expect(BookingStatus.awaitingPayment.apiName, 'AWAITING_PAYMENT');
    });

    test('knows which states are still being arranged and which are over', () {
      expect(BookingStatus.values.where((s) => s.isUnconfirmed),
          [BookingStatus.awaitingPartner, BookingStatus.awaitingPayment]);
      expect(BookingStatus.values.where((s) => s.isClosed), [
        BookingStatus.completed,
        BookingStatus.cancelled,
        BookingStatus.rejected,
        BookingStatus.expired,
      ]);
      expect(BookingStatus.rejected.label, 'Declined');
    });

    test('reads the deadlines and the daily rate frozen in the price snapshot', () {
      final b = BookingModel.fromJson({
        ...bookingJson,
        'status': 'AWAITING_PAYMENT',
        'partnerRespondBy': null,
        'paymentDueAt': '2026-12-01T09:15:00.000Z',
        'priceSnapshot': {'version': 1, 'dailyRate': 75000, 'days': 3},
      });
      expect(b.paymentDueAt!.toUtc(), DateTime.utc(2026, 12, 1, 9, 15));
      expect(b.partnerRespondBy, isNull);
      expect(b.dailyRate, 75000);
    });

    test('older bookings without a snapshot have no frozen rate', () {
      expect(BookingModel.fromJson(bookingJson).dailyRate, 0);
    });

    test('withVehicle fills the display fields from the booked car', () {
      final b = BookingModel.fromJson(bookingJson).withVehicle(CarModel.fromJson(vehicleJson));
      expect(b.carName, 'Hyundai Tucson 2023');
      expect(b.pickupLocation, '30 Test Street, Jos, Jos');
    });
  });

  group('CancellationQuote.fromJson', () {
    test('parses the refund the server would give', () {
      final q = CancellationQuote.fromJson({
        'canCancel': true,
        'rule': 'late_cancellation',
        'paidAmount': 35475,
        'refundAmount': 17737.5,
        'cancellationFee': 17737.5,
        'freeUntil': '2027-09-14T10:00:00.000Z',
        'lateFeePercent': 50,
      });
      expect(q.canCancel, isTrue);
      expect(q.rule, 'late_cancellation');
      expect(q.refundAmount, 17737.5);
      expect(q.freeUntil!.toUtc(), DateTime.utc(2027, 9, 14, 10));
    });
  });

  group('ticket formatting', () {
    test('formats naira with separators, kobo only when present', () {
      expect(formatNaira(45000), '₦45,000');
      expect(formatNaira(1234567.5), '₦1,234,567.50');
      expect(formatNaira(0), '₦0');
    });

    test('booking reference matches the backend format', () {
      expect(bookingReference('cmwp47c5u000ef5kcc07lvxat'), 'BK-7LVXAT');
    });
  });

  group('ApiClient.parseErrorMessage', () {
    DioException withBody(dynamic data, int status) => DioException(
          requestOptions: RequestOptions(path: '/x'),
          type: DioExceptionType.badResponse,
          response: Response(requestOptions: RequestOptions(path: '/x'), statusCode: status, data: data),
        );

    test('reads the nested { error: { message } } envelope', () {
      expect(
        ApiClient.parseErrorMessage(withBody({'success': false, 'error': {'message': 'This booking has already been paid.'}}, 409)),
        'This booking has already been paid.',
      );
    });

    test('prefers the first field-level validation message', () {
      expect(
        ApiClient.parseErrorMessage(withBody({
          'message': 'Validation failed',
          'all_message': {'pickupAt': ['The pickup time cannot be in the past.']},
        }, 406)),
        'The pickup time cannot be in the past.',
      );
    });

    test('reads a bare { error: "..." } body', () {
      expect(ApiClient.parseErrorMessage(withBody({'error': 'Unauthenticated.'}, 401)), 'Unauthenticated.');
    });
  });

  group('toVehicleCategory', () {
    test('maps UI labels to backend enum values', () {
      expect(toVehicleCategory('SUV'), 'SUV');
      expect(toVehicleCategory('Van / Minibus'), 'VAN_MINIBUS');
      expect(toVehicleCategory('Luxury Cars'), 'LUXURY');
      expect(toVehicleCategory('All'), isNull);
    });
  });
}
