// Every customer screen outside the rental itself, plus the booking screens for reference.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:velix_core/velix_core.dart';
import 'package:velix_user/features/auth/identity_verification_screen.dart';
import 'package:velix_user/features/auth/set_up_screen.dart';
import 'package:velix_user/features/auth/user_create_account_screen.dart';
import 'package:velix_user/features/auth/user_otp_verification_screen.dart';
import 'package:velix_user/features/auth/user_sign_in_screen.dart';
import 'package:velix_user/features/bookings/my_bookings_screen.dart';
import 'package:velix_user/features/home/car_categories_screen.dart';
import 'package:velix_user/features/home/car_detail_screen.dart';
import 'package:velix_user/features/home/car_listing_screen.dart';
import 'package:velix_user/features/home/favorites_screen.dart';
import 'package:velix_user/features/home/home_dashboard_screen.dart';
import 'package:velix_user/features/onboarding/user_onboarding_screen.dart';
import 'package:velix_user/features/onboarding/welcome_screen.dart';
import 'package:velix_user/features/profile/help_support_screen.dart';
import 'package:velix_user/features/profile/live_chat_screen.dart';
import 'package:velix_user/features/profile/notification_center_screen.dart';
import 'package:velix_user/features/profile/submit_ticket_screen.dart';
import 'package:velix_user/features/profile/user_profile_screen.dart';
import 'package:velix_user/features/profile/wallet_screen.dart';

import 'harness.dart';

void main() {
  setUpAll(setUpShots);

  final upcoming = [demoBooking(BookingStatus.confirmed), demoBooking(BookingStatus.completed, inDays: -20)];

  final screens = <String, (Widget Function(), bool, List<BookingModel>)>{
    '01-welcome': (() => const WelcomeScreen(), false, const []),
    '02-onboarding': (() => const UserOnboardingScreen(), false, const []),
    '03-create-account': (() => const UserCreateAccountScreen(), false, const []),
    '04-sign-in': (() => const UserSignInScreen(), false, const []),
    '04b-email-code': (() => const UserOtpVerificationScreen(email: 'adaeze.okafor@example.com'), false, const []),
    '05-set-up': (() => const SetUpScreen(), true, const []),
    '06-identity': (() => const IdentityVerificationScreen(), true, const []),
    '10-home': (() => const HomeDashboardScreen(), true, upcoming),
    '11-categories': (() => const CarCategoriesScreen(), true, const []),
    '12-listing': (() => const CarListingScreen(), true, const []),
    '13-car-detail': (() => CarDetailScreen(car: demoCars[1]), true, const []),
    '14-favourites': (() => const FavoritesScreen(), true, const []),
    '20-my-bookings': (() => const MyBookingsScreen(), true, upcoming),
    '30-profile': (() => const UserProfileScreen(), true, upcoming),
    '31-wallet': (() => const WalletScreen(), true, const []),
    '32-notifications': (() => const NotificationCenterScreen(), true, const []),
    '33-help': (() => const HelpSupportScreen(), true, const []),
    '34-live-chat': (() => const LiveChatScreen(), true, const []),
    '35-submit-ticket': (() => const SubmitTicketScreen(), true, const []),
  };

  // Hub screens are drawn inside the app shell's navigation bar.
  int? tabOf(String key) => switch (key.substring(0, 2)) {
        '10' || '11' || '12' || '14' => 0,
        '20' => 1,
        '30' => 2,
        _ => null,
      };

  for (final entry in screens.entries) {
    testWidgets(entry.key, (tester) async {
      final (screen, signedIn, bookings) = entry.value;
      await shoot(tester, entry.key, screen, signedIn: signedIn, bookings: bookings, tab: shotSet == 'after' ? tabOf(entry.key) : null);
    });
  }

  testWidgets('10-home (night)', (tester) async {
    await shoot(tester, '10-home', () => const HomeDashboardScreen(), bookings: upcoming, mode: ThemeMode.dark, tab: 0);
  });
  testWidgets('13-car-detail (narrow)', (tester) async {
    await shoot(tester, '13-car-detail', () => CarDetailScreen(car: demoCars[1]), size: narrowPhone);
  });
}
