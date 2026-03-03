import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../features/auth/screens/onboaring_screen.dart';
import '../features/auth/screens/splash_screen.dart';
import '../features/auth/screens/phone_screen.dart';
import '../features/auth/screens/otp_screen.dart';

import '../features/dashboard/screens/dashboard_screen.dart';
import '../features/alerts/screens/alerts_screen.dart';
import '../features/bills/screens/bills_screen.dart';
import '../features/goals/screens/goals_screen.dart';
import '../features/welfare/screens/summary_screen.dart';
import '../features/welfare/screens/welfare_screen.dart';
import '../shared/main_shell.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/splash',
    redirect: (context, state) {
      final session = Supabase.instance.client.auth.currentSession;
      final isAuth = session != null;
      final location = state.matchedLocation;

      // final authRoutes = ['/splash', '/phone', '/otp', '/onboarding'];
      final authRoutes = ['/splash', '/onboarding'];
      final isAuthRoute = authRoutes.any((r) => location.startsWith(r));

      if (!isAuth && !isAuthRoute) return '/phone';
      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/phone',
        builder: (context, state) => const PhoneScreen(),
      ),
      GoRoute(
        path: '/otp',
        builder: (context, state) {
          final phone = state.extra as String;
          return OtpScreen(phone: phone);
        },
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) => MainShell(child: child),
        routes: [
          GoRoute(
            path: '/dashboard',
            builder: (context, state) => const DashboardScreen(),
          ),
          GoRoute(
            path: '/alerts',
            builder: (context, state) => const AlertsScreen(),
          ),
          GoRoute(
            path: '/bills',
            builder: (context, state) => const BillsScreen(),
          ),
          GoRoute(
            path: '/goals',
            builder: (context, state) => const GoalsScreen(),
          ),
          GoRoute(
            path: '/welfare',
            builder: (context, state) => const WelfareScreen(),
          ),
          GoRoute(
            path: '/summary',
            builder: (context, state) => const SummaryScreen(),
          ),
        ],
      ),
    ],
  );
});