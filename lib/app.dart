import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:tapsi/presentation/features/auth/screens/otp_screen.dart';
import 'package:tapsi/core/constants/app_routes.dart';

import 'core/services/api_service.dart';
import 'core/services/storage_service.dart';
import 'core/services/location_service.dart';
import 'core/theme/theme_manager.dart';
import 'presentation/features/auth/cubit/auth_cubit.dart';
import 'presentation/features/home/cubit/home_cubit.dart';
import 'presentation/features/auth/screens/login_screen.dart';
import 'presentation/features/auth/screens/otp_screen.dart';
import 'presentation/features/home/screens/home_screen.dart';
import 'presentation/features/home/screens/search_screen.dart';
import 'presentation/widgets/common/loading_indicator.dart';

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    final storageService = Provider.of<StorageService>(context);
    final themeManager = Provider.of<ThemeManager>(context);
    
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider.value(value: storageService),
        RepositoryProvider(
          create: (context) => ApiService(storageService),
        ),
        RepositoryProvider(create: (_) => LocationService()),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (context) => AuthCubit(
              storageService: storageService,
              apiService: context.read<ApiService>(),
            ),
          ),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: themeManager.getCurrentTheme(context),
          home: const AppContent(),
          routes: {
            AppRoutes.login: (context) => const LoginScreen(),
            AppRoutes.otp: (context) {
              final args = ModalRoute.of(context)!.settings.arguments as Map?;
              return OTPScreen(phoneNumber: args?['phone'] ?? '');
            },
            AppRoutes.home: (context) => BlocProvider(
                  create: (context) => HomeCubit(
                    locationService: context.read<LocationService>(),
                  ),
                  child: const HomeScreen(),
                ),
            AppRoutes.search: (context) => const SearchScreen(),
          },
        ),
      ),
    );
  }
}

class AppContent extends StatelessWidget {
  const AppContent({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: Firebase.initializeApp(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done) {
          return BlocBuilder<AuthCubit, AuthState>(
            builder: (context, state) {
              if (state is AuthLoading || state is AuthInitial) {
                return const SplashScreen();
              } else if (state is AuthAuthenticated) {
                return BlocProvider(
                  create: (context) => HomeCubit(
                    locationService: context.read<LocationService>(),
                  ),
                  child: const HomeScreen(),
                );
              } else if (state is AuthUnauthenticated) {
                return const LoginScreen();
              } else if (state is VerificationCodeSent) {
                return OTPScreen(phoneNumber: state.phone);
              } else if (state is AuthError) {
                return const LoginScreen();
              } else {
                return const Scaffold(
                  body: LoadingIndicator(),
                );
              }
            },
          );
        }
        
        return const Scaffold(
          body: Center(
            child: CircularProgressIndicator(),
          ),
        );
      },
    );
  }
}

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: isDarkMode 
          ? const Color(0xFF121212) 
          : Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Logo
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF854D63), Color(0xFFA06D7F)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF854D63).withOpacity(0.3),
                    blurRadius: 16,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: const Icon(
                Icons.directions_car,
                color: Colors.white,
                size: 60,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Tapsi',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: isDarkMode ? Colors.white : const Color(0xFF1F1F1F),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Tu viaje, seguro y rápido',
              style: TextStyle(
                fontSize: 14,
                color: isDarkMode ? Colors.white70 : Colors.grey[700],
              ),
            ),
            const SizedBox(height: 48),
            const CircularProgressIndicator(
              color: Color(0xFF854D63),
            ),
          ],
        ),
      ),
    );
  }
}