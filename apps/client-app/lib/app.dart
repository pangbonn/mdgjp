import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/auth/screens/login_screen.dart';
import 'features/splash/splash_screen.dart';
import 'features/splash/onboarding_screen.dart';
import 'features/home/screens/home_screen.dart';
import 'features/tours/screens/tour_list_screen.dart';
import 'features/tours/screens/tour_detail_screen.dart';
import 'features/booking/screens/step1_seat_screen.dart';
import 'features/bookings/screens/bookings_list_screen.dart';
import 'features/bookings/screens/booking_detail_screen.dart';
import 'features/reviews/screens/write_review_screen.dart';
import 'features/account/screens/profile_screen.dart';
import 'features/help/screens/help_screen.dart';
import 'features/about/screens/about_screen.dart';

// ── Router Provider ──────────────────────────────────────────
final _routerProvider = Provider<GoRouter>((ref) {
  final authAsync = ref.watch(authStateProvider);
  return GoRouter(
    initialLocation: '/splash',
    debugLogDiagnostics: false,
    redirect: (context, state) {
      final path = state.uri.path;
      // Splash / Onboarding — never redirect
      if (path == '/splash' || path == '/onboarding') return null;

      final isLoggedIn = authAsync.whenData((s) => s.session != null).valueOrNull ?? false;
      final protectedPaths = ['/bookings', '/profile'];
      final needsAuth = protectedPaths.any((p) => path.startsWith(p));
      if (needsAuth && !isLoggedIn) {
        return '/login?next=${Uri.encodeComponent(path)}';
      }
      return null;
    },
    routes: [
      // Splash & Onboarding (ไม่ผ่าน auth guard)
      GoRoute(path: '/splash',     builder: (_, __) => const SplashScreen()),
      GoRoute(path: '/onboarding', builder: (_, __) => const OnboardingScreen()),

      // Home
      GoRoute(path: '/', builder: (_, __) => const HomeScreen()),

      // Login
      GoRoute(
        path: '/login',
        builder: (_, state) => LoginScreen(nextPath: state.uri.queryParameters['next']),
      ),

      // Tours
      GoRoute(path: '/tours', builder: (_, __) => const TourListScreen()),
      GoRoute(
        path: '/tours/:id',
        builder: (_, state) => TourDetailScreen(tourId: state.pathParameters['id']!),
      ),

      // Booking flow
      GoRoute(
        path: '/booking/:packageId',
        builder: (_, state) => Step1SeatScreen(packageId: state.pathParameters['packageId']!),
      ),

      // My Bookings
      GoRoute(path: '/bookings', builder: (_, __) => const BookingsListScreen()),
      GoRoute(
        path: '/bookings/:id',
        builder: (_, state) => BookingDetailScreen(bookingId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/bookings/:id/review',
        builder: (_, state) => WriteReviewScreen(bookingId: state.pathParameters['id']!),
      ),

      // Profile
      GoRoute(path: '/profile', builder: (_, __) => const ProfileScreen()),

      // Help
      GoRoute(path: '/help', builder: (_, __) => const HelpScreen()),

      // About
      GoRoute(path: '/about', builder: (_, __) => const AboutScreen()),
    ],
  );
});

// ── App Widget ───────────────────────────────────────────────
class MardaApp extends ConsumerWidget {
  const MardaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(_routerProvider);
    return MaterialApp.router(
      title: 'Marda Tour',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      routerConfig: router,
      locale: const Locale('th'),
      supportedLocales: const [Locale('th'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
    );
  }
}
