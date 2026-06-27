import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/app_providers.dart';
import '../screens/onboarding/onboarding_screen.dart';
import '../screens/home_screen.dart';
import '../screens/matchmaking_screen.dart';
import '../screens/match_found_screen.dart';
import '../screens/chat_screen.dart';
import '../screens/settings_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final isOnboarded = ref.watch(isOnboardedProvider);

  return GoRouter(
    initialLocation: isOnboarded ? '/home' : '/onboarding',
    routes: [
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/home',
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/searching',
        builder: (context, state) => const MatchmakingScreen(),
      ),
      GoRoute(
        path: '/match-found',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return MatchFoundScreen(
            sessionId: extra?['sessionId'] ?? '',
            partnerProfile: extra?['partnerProfile'] ?? {},
          );
        },
      ),
      GoRoute(
        path: '/chat',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return ChatScreen(
            sessionId: extra?['sessionId'] ?? '',
            partnerProfile: extra?['partnerProfile'] ?? {},
          );
        },
      ),
    ],
    redirect: (context, state) {
      return null;
    },
    errorBuilder: (context, state) => Scaffold(
      body: Center(child: Text('Page not found: ${state.uri}')),
    ),
  );
});
