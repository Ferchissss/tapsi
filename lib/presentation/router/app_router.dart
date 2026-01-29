import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/cubit/auth_cubit.dart';
import '../features/auth/screens/login_screen.dart';
import '../features/auth/screens/otp_screen.dart';
import '../features/auth/screens/profile_setup_screen.dart';
import '../features/home/screens/home_screen.dart';

class AppRouter {
  static final GoRouter router = GoRouter(
    initialLocation: '/login',
    redirect: (context, state) {
      final authState = context.read<AuthCubit>().state;
      final isAuthenticated = authState.status == AuthStatus.authenticated;
      final hasCompletedProfile = authState.hasCompletedProfile;

      final isLoginPage = state.matchedLocation == '/login';
      final isOtpPage = state.matchedLocation == '/otp';
      final isProfileSetupPage = state.matchedLocation == '/profile-setup';

      // Si el usuario está autenticado
      if (isAuthenticated) {
        // Si no ha completado el perfil, redirigir a profile-setup
        if (!hasCompletedProfile && !isProfileSetupPage) {
          return '/profile-setup';
        }
        // Si ya completó el perfil, redirigir al home
        if (hasCompletedProfile && (isLoginPage || isOtpPage || isProfileSetupPage)) {
          return '/home';
        }
      } else {
        // Si no está autenticado y no está en login/otp, redirigir a login
        if (!isLoginPage && !isOtpPage) {
          return '/login';
        }
      }

      return null; // No hay redirección
    },
    routes: [
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/otp',
        name: 'otp',
        builder: (context, state) {
          final phoneNumber = state.extra as String? ?? '';
          return OTPScreen(phoneNumber: phoneNumber);
        },
      ),
      GoRoute(
        path: '/profile-setup',
        name: 'profile-setup',
        builder: (context, state) {
          final authState = context.read<AuthCubit>().state;
          return ProfileSetupScreen(phone: authState.phoneNumber);
        },
      ),
      GoRoute(
        path: '/home',
        name: 'home',
        builder: (context, state) => const HomeScreen(),
      ),
    ],
  );
}