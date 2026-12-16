// Screenshot harness for the redesign: renders real screens with the brand fonts, realistic
// Lagos/Abuja data from fake repositories, and local photos served for every network image.
// Not part of `flutter test` (it lives outside test/). Run:
//   flutter test test_screens --update-goldens
// PNGs land in test_screens/shots/<set>/ (git-ignored); used for before/after in reports.
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:velix_core/velix_core.dart';
import 'package:velix_user/core/routing/app_shell.dart';
import 'package:velix_user/providers/user_app_providers.dart';

const shellDestinations = UserAppShell.destinations;

/// Which set the shots go into: `--dart-define=SHOTS=after` (default `before`).
const shotSet = String.fromEnvironment('SHOTS', defaultValue: 'before');

const phone = Size(390, 844);
const narrowPhone = Size(360, 740);

// ---------------------------------------------------------------------------------------------
// Fonts and images

Future<void> loadFonts() async {
  Future<void> family(String name, List<String> assets) async {
    final loader = FontLoader(name);
    for (final a in assets) {
      loader.addFont(rootBundle.load(a));
    }
    await loader.load();
  }

  const base = 'packages/velix_core/assets/fonts';
  await family('packages/velix_core/HankenGrotesk', [
    for (final w in ['Regular', 'SemiBold', 'Bold', 'ExtraBold']) '$base/HankenGrotesk-$w.ttf',
  ]);
  await family('packages/velix_core/RedHatMono', [
    for (final w in ['Medium', 'SemiBold', 'Bold']) '$base/RedHatMono-$w.ttf',
  ]);
  final flutterRoot = Platform.environment['FLUTTER_ROOT'] ??
      File(Platform.resolvedExecutable).parent.parent.parent.parent.parent.parent.path;
  final icons = File('$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons.existsSync()) {
    final loader = FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())));
    await loader.load();
  }
  // Neither brand face has ₦; phones fall back to the system font. Give the test engine one.
  for (final path in ['/System/Library/Fonts/Supplemental/Arial Unicode.ttf', '/Library/Fonts/Arial Unicode.ttf']) {
    final f = File(path);
    if (f.existsSync()) {
      final loader = FontLoader('Roboto')..addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
      await loader.load();
      break;
    }
  }
}

/// Serves a local car photo for any network image, chosen by the URL so each car keeps its photo.
class _PhotoHttpOverrides extends HttpOverrides {
  _PhotoHttpOverrides(this.photos);
  final List<Uint8List> photos;
  @override
  HttpClient createHttpClient(SecurityContext? context) => _FakeClient(photos);
}

class _FakeClient implements HttpClient {
  _FakeClient(this.photos);
  final List<Uint8List> photos;
  @override
  bool autoUncompress = true;
  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _FakeRequest(photos[url.toString().hashCode.abs() % photos.length]);
  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) => getUrl(url);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeRequest implements HttpClientRequest {
  _FakeRequest(this.bytes);
  final Uint8List bytes;
  @override
  HttpHeaders get headers => _FakeHeaders();
  @override
  Future<HttpClientResponse> close() async => _FakeResponse(bytes);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeHeaders implements HttpHeaders {
  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {}
  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeResponse extends Stream<List<int>> implements HttpClientResponse {
  _FakeResponse(this.bytes);
  final Uint8List bytes;
  @override
  int get statusCode => 200;
  @override
  int get contentLength => bytes.length;
  @override
  HttpClientResponseCompressionState get compressionState => HttpClientResponseCompressionState.notCompressed;
  @override
  StreamSubscription<List<int>> listen(void Function(List<int>)? onData,
          {Function? onError, void Function()? onDone, bool? cancelOnError}) =>
      Stream<List<int>>.value(bytes).listen(onData, onError: onError, onDone: onDone, cancelOnError: cancelOnError);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> setUpShots() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await loadFonts();
  final photos = <Uint8List>[];
  for (final name in ['lexus_suv', 'mercedes_luxury', 'range_rover_sunset', 'tesla_electric', 'sports_exotic']) {
    final f = File('assets/images/$name.jpg');
    if (f.existsSync()) photos.add(f.readAsBytesSync());
  }
  HttpOverrides.global = _PhotoHttpOverrides(photos);
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({});
  // Secure storage and other plugins: answer every platform call with null.
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
    const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
    (_) async => null,
  );
}

// ---------------------------------------------------------------------------------------------
// Data

final demoUser = UserModel(
  id: 'u_demo',
  fullName: 'Adaeze Okafor',
  email: 'adaeze.okafor@example.com',
  phone: '+234 803 555 0142',
  role: UserRole.user,
  isVerified: true,
  licenseVerificationStatus: 'VERIFIED',
  walletBalance: 42500,
  createdAt: DateTime(2026, 6, 2),
);

CarModel car(String id, String name, String brand, String category, double rate, String location,
        {double rating = 4.8, int reviews = 36, int seats = 5, String transmission = 'Automatic', int year = 2023}) =>
    CarModel(
      id: id,
      name: name,
      brand: brand,
      category: category,
      pricePerDay: rate,
      rating: rating,
      reviewsCount: reviews,
      imageUrl: 'https://photos.velix.test/$id.jpg',
      galleryImages: [for (var i = 1; i <= 4; i++) 'https://photos.velix.test/$id-$i.jpg'],
      transmission: transmission,
      fuelType: 'Petrol',
      seats: seats,
      partnerId: 'p_$id',
      partnerName: 'Lekki Prestige Motors',
      partnerAvatar: '',
      location: location,
      year: year,
      features: const ['Air conditioning', 'Bluetooth', 'Reverse camera', 'Apple CarPlay'],
      description: 'Clean, well kept and serviced every 5,000 km. Inspected before every rental.',
    );

final demoCars = [
  car('c1', 'Toyota Camry', 'Toyota', 'Sedan', 45000, 'Lekki Phase 1, Lagos'),
  car('c2', 'Lexus RX 350', 'Lexus', 'SUV', 85000, 'Victoria Island, Lagos', rating: 4.9, reviews: 58),
  car('c3', 'Toyota Land Cruiser Prado', 'Toyota', 'SUV', 120000, 'Wuse 2, Abuja', seats: 7, reviews: 21),
  car('c4', 'Honda Accord', 'Honda', 'Sedan', 40000, 'Ikeja GRA, Lagos', rating: 4.7, reviews: 44, year: 2022),
  car('c5', 'Mercedes-Benz GLE 450', 'Mercedes-Benz', 'Luxury', 150000, 'Ikoyi, Lagos', rating: 5.0, reviews: 12),
  car('c6', 'Hyundai Elantra', 'Hyundai', 'Sedan', 35000, 'Maitama, Abuja', rating: 4.6, reviews: 29, year: 2022),
];

BookingModel demoBooking(BookingStatus status, {int inDays = 3}) {
  final start = DateTime.now().add(Duration(days: inDays));
  final c = demoCars[1];
  return BookingModel(
    id: 'cmwp47c5u000ef5kcc07lvxat',
    carId: c.id,
    carName: '${c.name} ${c.year}',
    carImage: c.imageUrl,
    userId: demoUser.id,
    userName: demoUser.fullName,
    partnerId: c.partnerId,
    startDate: DateTime(start.year, start.month, start.day, 10),
    endDate: DateTime(start.year, start.month, start.day + 2, 10),
    pickupLocation: c.location,
    dropoffLocation: c.location,
    totalPrice: 197800,
    status: status,
    paymentMethod: 'Flutterwave',
    subtotal: 170000,
    fee: 13600,
    tax: 14200,
    dailyRate: 85000,
  );
}

final demoNotifications = [
  NotificationModel(id: 'n1', recipientId: 'u_demo', title: 'Booking confirmed', message: 'Your Lexus RX 350 is booked for Friday. Show your booking number at pickup.', timestamp: DateTime.now().subtract(const Duration(minutes: 12))),
  NotificationModel(id: 'n2', recipientId: 'u_demo', title: 'The partner accepted', message: 'Pay within 15 minutes to hold the car.', timestamp: DateTime.now().subtract(const Duration(minutes: 30)), isRead: true),
  NotificationModel(id: 'n3', recipientId: 'u_demo', title: 'Refund sent', message: "We've refunded ₦45,000 to the card you paid with.", timestamp: DateTime.now().subtract(const Duration(days: 2)), isRead: true),
];

// ---------------------------------------------------------------------------------------------
// Fake repositories

class FakeAuth implements IAuthRepository {
  FakeAuth({this.signedIn = true});
  final bool signedIn;
  @override
  Future<UserModel?> getCurrentUser({bool refresh = false}) async => signedIn ? demoUser : null;
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('FakeAuth.${invocation.memberName}');
}

class FakeVehicles implements IVehicleRepository {
  @override
  Future<List<CarModel>> getVehicles({String? category, String? searchQuery, String? location}) async =>
      demoCars.where((c) => category == null || category == 'All' || c.category == category).toList();
  @override
  Stream<List<CarModel>> streamVehicles({String? category, String? searchQuery, String? location}) =>
      Stream.fromFuture(getVehicles(category: category, searchQuery: searchQuery, location: location));
  @override
  Future<CarModel?> getVehicleById(String id) async => demoCars.firstWhere((c) => c.id == id);
  @override
  Future<List<CarModel>> getFavorites() async => [demoCars[1], demoCars[4]];
  @override
  Future<Set<String>> getFavoriteIds() async => {'c2', 'c5'};
  @override
  Future<bool> toggleFavorite(String carId) async => true;
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('FakeVehicles.${invocation.memberName}');
}

class FakeBookings implements IBookingRepository {
  FakeBookings(this.bookings);
  final List<BookingModel> bookings;
  @override
  Future<List<BookingModel>> getMyBookings() async => bookings;
  @override
  Stream<List<BookingModel>> streamMyBookings() => Stream.value(bookings);
  @override
  Future<BookingModel> getBookingById(String id) async => bookings.firstWhere((b) => b.id == id);
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('FakeBookings.${invocation.memberName}');
}

class FakePayments implements IPaymentRepository {
  @override
  Future<WalletSummary> getWallet() async => WalletSummary(balance: 42500, currency: 'NGN');
  @override
  Future<List<WalletTransactionModel>> getWalletTransactions() async => [];
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('FakePayments.${invocation.memberName}');
}

class FakeSupport implements ISupportRepository {
  @override
  Future<List<NotificationModel>> getNotifications() async => demoNotifications;
  @override
  Future<List<SupportTicketModel>> getMyTickets() async => [];
  @override
  Future<List<ChatMessageModel>> getSupportChat({required String currentUserId}) async => [];
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('FakeSupport.${invocation.memberName}');
}

// ---------------------------------------------------------------------------------------------
// Rendering

/// Renders [screen] (at [location] in a router that knows every app path) and saves the shot.
Future<void> shoot(
  WidgetTester tester,
  String name,
  Widget Function() screen, {
  bool signedIn = true,
  List<BookingModel> bookings = const [],
  Size size = phone,
  ThemeMode mode = ThemeMode.light,
  Object? extra,
  Future<void> Function(WidgetTester tester)? interact,
  IPickupRepository? pickups,
  IReturnRepository? returns,

  /// Draws the app's navigation bar with this tab selected (hub screens live in the shell).
  int? tab,
}) async {
  // Overflows and failed decodes are part of what a "before" shot shows; record, don't fail.
  final problems = <String>[];
  final previous = FlutterError.onError;
  FlutterError.onError = (details) => problems.add(details.exceptionAsString().split('\n').first);
  addTearDown(() {
    FlutterError.onError = previous;
    if (problems.isNotEmpty) debugPrint('[$name] ${problems.toSet().join(' | ')}');
  });
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  final router = GoRouter(
    initialLocation: '/__shot',
    routes: [
      GoRoute(
        path: '/__shot',
        builder: (_, __) => tab == null
            ? screen()
            : Scaffold(
                body: screen(),
                bottomNavigationBar: VelixNavBar(destinations: shellDestinations, selectedIndex: tab, onSelected: (_) {}),
              ),
      ),
      // Any other path the screen links to resolves to a blank page.
      GoRoute(path: '/:rest(.*)', builder: (_, s) => Scaffold(body: Center(child: Text(s.uri.toString())))),
    ],
  );

  await tester.runAsync(() async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(FakeAuth(signedIn: signedIn)),
          vehicleRepositoryProvider.overrideWithValue(FakeVehicles()),
          bookingRepositoryProvider.overrideWithValue(FakeBookings(bookings)),
          paymentRepositoryProvider.overrideWithValue(FakePayments()),
          supportRepositoryProvider.overrideWithValue(FakeSupport()),
          if (pickups != null) pickupRepositoryProvider.overrideWithValue(pickups),
          if (returns != null) returnRepositoryProvider.overrideWithValue(returns),
        ],
        child: MaterialApp.router(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: mode,
          routerConfig: router,
        ),
      ),
    );
    // Let fake futures resolve and images decode.
    for (var i = 0; i < 6; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 120));
      await tester.pump(const Duration(milliseconds: 120));
    }
    for (final element in find.byType(Image).evaluate()) {
      final image = (element.widget as Image).image;
      await precacheImage(image, element, onError: (_, __) {});
    }
    await tester.pump(const Duration(milliseconds: 300));
    if (interact != null) await interact(tester);
    await tester.pump(const Duration(milliseconds: 300));
  });

  final suffix = mode == ThemeMode.dark ? '-night' : (size == narrowPhone ? '-narrow' : '');
  await expectLater(find.byType(MaterialApp), matchesGoldenFile('shots/$shotSet/$name$suffix.png'));
  // Stop screens that refresh on a timer.
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 6));
}
