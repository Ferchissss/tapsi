import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:tapsi/core/constants/colors.dart';
import 'package:tapsi/core/constants/text_styles.dart';
import 'package:tapsi/core/theme/theme_manager.dart';
import 'package:tapsi/core/services/location_service.dart';
import 'package:tapsi/data/models/location_model.dart';
import 'package:tapsi/presentation/features/home/cubit/home_cubit.dart';
import 'package:tapsi/presentation/widgets/common/loading_indicator.dart';
import 'package:tapsi/presentation/widgets/custom/open_street_map.dart';
import 'package:tapsi/presentation/features/home/screens/search_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    // El cubit ya se inicializa automáticamente
  }

  void _centerOnMyLocation() {
    final cubit = context.read<HomeCubit>();
    final state = cubit.state;
    
    if (state is HomeLoaded) {
      cubit.updateMapCenter(
        LatLng(
          state.currentLocation.latitude,
          state.currentLocation.longitude,
        ),
        15.0,
      );
    }
  }

  void _goToSearch() {
    final cubit = context.read<HomeCubit>();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => BlocProvider.value(
          value: cubit,
          child: SearchScreen(),
        ),
      ),
    );
  }

  Widget _buildErrorState(HomeError state) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                state.isPermissionError
                    ? Icons.location_off
                    : Icons.error_outline,
                size: 80,
                color: AppColors.error,
              ),
              const SizedBox(height: 24),
              Text(
                state.isPermissionError
                    ? 'Permisos de ubicación requeridos'
                    : 'Error',
                style: AppTextStyles.h2.copyWith(
                  color: isDark 
                      ? AppColors.darkTextPrimary 
                      : AppColors.lightTextPrimary,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                state.message,
                style: AppTextStyles.body.copyWith(
                  color: isDark 
                      ? AppColors.darkTextSecondary 
                      : AppColors.lightTextSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              if (state.isPermissionError)
                ElevatedButton(
                  onPressed: () {
                    context.read<HomeCubit>().requestLocationPermission();
                  },
                  child: const Text('Dar permisos'),
                )
              else
                ElevatedButton(
                  onPressed: () {
                    context.read<HomeCubit>().initialize();
                  },
                  child: const Text('Reintentar'),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHomeContent(HomeLoaded state) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      body: Stack(
        children: [
          // Mapa OpenStreetMap
          OpenStreetMap(
            center: state.mapCenter,
            zoom: state.zoom,
            currentLocation: state.currentLocation,
            selectedLocation: state.selectedLocation,
            onMapMoved: (center, zoom) {
              context.read<HomeCubit>().updateMapCenter(center, zoom);
            },
          ),
          
          // AppBar personalizada
          Positioned(
            top: MediaQuery.of(context).padding.top + 16,
            left: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              decoration: BoxDecoration(
                color: isDark 
                    ? AppColors.darkSurface 
                    : AppColors.lightSurface,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  // Avatar del usuario
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.person,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  
                  const SizedBox(width: 12),
                  
                  // Información de ubicación
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '¿A dónde vas?',
                          style: AppTextStyles.bodyBold.copyWith(
                            color: isDark 
                                ? AppColors.darkTextPrimary 
                                : AppColors.lightTextPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        if (state.currentLocation.address != null)
                          Text(
                            state.currentLocation.address!,
                            style: AppTextStyles.small.copyWith(
                              color: isDark 
                                  ? AppColors.darkTextSecondary 
                                  : AppColors.lightTextSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  ),
                  
                  // Botón de tema
                  Consumer<ThemeManager>(
                    builder: (context, themeManager, child) {
                      return IconButton(
                        icon: Icon(
                          isDark ? Icons.light_mode : Icons.dark_mode,
                          color: AppColors.primary,
                        ),
                        onPressed: () {
                          themeManager.toggleTheme();
                        },
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          
          // Botones flotantes de acción
          Positioned(
            bottom: 140,
            right: 16,
            child: Column(
              children: [
                // Botón para centrar en mi ubicación
                FloatingActionButton.small(
                  heroTag: 'location_fab',
                  onPressed: _centerOnMyLocation,
                  backgroundColor: isDark 
                      ? AppColors.darkSurface 
                      : AppColors.lightSurface,
                  child: Icon(
                    Icons.my_location,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 16),
                
                // Botón para ver historial
                FloatingActionButton.small(
                  heroTag: 'history_fab',
                  onPressed: () {
                    // TODO: Navegar a historial
                  },
                  backgroundColor: isDark 
                      ? AppColors.darkSurface 
                      : AppColors.lightSurface,
                  child: Icon(
                    Icons.history,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
          
          // Botón principal para buscar destino
          Positioned(
            bottom: 40,
            left: 16,
            right: 16,
            child: FloatingActionButton.extended(
              heroTag: 'search_fab',
              onPressed: _goToSearch,
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.search),
              label: const Text('BUSCAR DESTINO'),
              extendedPadding: const EdgeInsets.symmetric(horizontal: 32),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<HomeCubit, HomeState>(
      builder: (context, state) {
        if (state is HomeLoading) {
          return const FullScreenLoader(message: 'Obteniendo ubicación...');
        }
        
        if (state is HomeError) {
          return _buildErrorState(state);
        }
        
        if (state is HomeLoaded) {
          return _buildHomeContent(state);
        }
        
        return const Scaffold(
          body: LoadingIndicator(),
        );
      },
    );
  }
}