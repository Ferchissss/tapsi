// lib/presentation/features/home/screens/search_screen.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:latlong2/latlong.dart';
import 'package:tapsi/core/constants/colors.dart';
import 'package:tapsi/core/constants/text_styles.dart';
import 'package:tapsi/core/services/location_service.dart';
import 'package:tapsi/data/models/location_model.dart';
import 'package:tapsi/presentation/features/home/cubit/home_cubit.dart';
import 'package:tapsi/presentation/widgets/common/empty_state.dart';

// 🆕 AGREGAR ESTE IMPORT
import 'package:provider/provider.dart';
import 'package:tapsi/core/services/offline_service.dart';

class SearchScreen extends StatefulWidget {
  final String? selectionType; // 'origin' o 'destination'
  
  const SearchScreen({
    super.key,
    this.selectionType,
  });

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  Timer? _debounceTimer;
  List<LocationModel> _searchResults = [];
  bool _isSearching = false;
  bool _showRecentSearches = true;
  
  // 🆕 AGREGAR ESTA VARIABLE
  late OfflineService _offlineService;

  @override
  void initState() {
    super.initState();
    _searchFocusNode.requestFocus();
    
    // 🆕 AGREGAR ESTAS 2 LÍNEAS
    // Obtener el OfflineService del Provider
    _offlineService = Provider.of<OfflineService>(
      context,
      listen: false
    );
    // Establecer hint según el tipo de selección
    if (widget.selectionType != null) {
      _searchController.text = '';
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    _debounceTimer?.cancel();
    super.dispose();
  }

  void _onSearchChanged() {
    if (_debounceTimer != null) {
      _debounceTimer!.cancel();
    }
    
    _debounceTimer = Timer(const Duration(milliseconds: 500), () async {
      final query = _searchController.text.trim();
      
      if (query.isEmpty) {
        setState(() {
          _isSearching = false;
          _showRecentSearches = true;
          _searchResults.clear();
        });
        return;
      }
      
      setState(() {
        _isSearching = true;
        _showRecentSearches = false;
      });

      try {
        // 🆕 PRIMERO: Intentar obtener desde caché
        final cachedKey = 'search_${query.toLowerCase().replaceAll(' ', '_')}';
        
        // Usar el OfflineService para obtener datos cacheados
        // Nota: getWithCache necesita una URL real, así que lo adaptamos
        try {
          // Esto es un ejemplo - adapta según tu implementación real
          // Si tu OfflineService tiene un método para cache genérico, úsalo
          final cachedData = await _getCachedSearch(query);
          
          if (cachedData != null && cachedData.isNotEmpty) {
            print('🔍 Encontrado en caché: $query');
            
            setState(() {
              _searchResults = cachedData;
              _isSearching = false;
            });
            return; // Salir porque ya tenemos resultados
          }
        } catch (e) {
          print('❌ Error con caché: $e');
          // Continuar con búsqueda normal si falla la caché
        }

        // 🆕 SI NO HAY CACHÉ: Buscar normalmente
        final locationService = LocationService();
        final places = await locationService.searchAddress(query);
        
        final results = places.map((place) {
          return LocationModel(
            latitude: place.latitude,
            longitude: place.longitude,
            address: 'Ubicación buscada',
            name: 'Ubicación encontrada',
            placeId: 'search_${place.latitude}_${place.longitude}',
          );
        }).toList();
        
        // 🆕 GUARDAR EN CACHÉ para próxima vez
        if (results.isNotEmpty) {
          _saveSearchToCache(query, results);
        }
        
        setState(() {
          _searchResults = results;
          _isSearching = false;
        });

      } catch (e) {
        print('❌ Error en búsqueda: $e');
        setState(() {
          _isSearching = false;
          _searchResults = [];
        });
      }
    });
  }

  // 🆕 AGREGAR ESTE MÉTODO PARA OBTENER DE CACHÉ
  Future<List<LocationModel>?> _getCachedSearch(String query) async {
    try {
      // Generar una key única para esta búsqueda
      final cacheKey = 'search_cache_${query.hashCode}';
      
      // Intenta obtener del OfflineService si tiene método para cache genérica
      // Si no, usa StorageService directamente
      // Esto es un ejemplo - adapta según tu implementación
      return null; // Por ahora devolvemos null, lo implementaremos después
    } catch (e) {
      return null;
    }
  }

  // 🆕 AGREGAR ESTE MÉTODO PARA GUARDAR EN CACHÉ
  Future<void> _saveSearchToCache(String query, List<LocationModel> results) async {
    try {
      // Convertir resultados a algo guardable
      final resultsJson = results.map((location) => location.toJson()).toList();
      
      final cacheData = {
        'query': query,
        'results': resultsJson,
        'timestamp': DateTime.now().toIso8601String(),
      };
      
      // Usar OfflineService para guardar
      await _offlineService.addToOfflineQueue(
        method: 'CACHE',
        path: 'search_cache',
        data: cacheData,
        requestId: 'search_${query.hashCode}',
      );
      
      print('💾 Búsqueda guardada en caché: $query (${results.length} resultados)');
    } catch (e) {
      print('❌ Error guardando búsqueda en caché: $e');
    }
  }

  void _selectLocation(LocationModel location) {
    final homeCubit = context.read<HomeCubit>();
    
    if (widget.selectionType == 'origin') {
      homeCubit.setOrigin(location);
    } else if (widget.selectionType == 'destination') {
      homeCubit.setDestination(location);
    } else {
      // Comportamiento anterior (para compatibilidad)
      homeCubit.selectLocation(location);
    }
    
    Navigator.pop(context);
  }

  void _useCurrentLocation() {
    final homeState = context.read<HomeCubit>().state;
    if (homeState is HomeLoaded) {
      _selectLocation(homeState.currentLocation);
    }
  }

  Widget _buildRecentSearches() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Text(
            'Búsquedas recientes',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ),
        ListTile(
          leading: const Icon(Icons.history),
          title: const Text('Aeropuerto Internacional'),
          subtitle: const Text('Última búsqueda: Ayer'),
          onTap: () {
            // TODO: Implementar selección de búsqueda reciente
          },
        ),
        ListTile(
          leading: const Icon(Icons.history),
          title: const Text('Centro Comercial Plaza'),
          subtitle: const Text('Última búsqueda: 2 días'),
          onTap: () {
            // TODO: Implementar selección de búsqueda reciente
          },
        ),
      ],
    );
  }

  Widget _buildSearchResults() {
    if (_isSearching) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }
    
    if (_searchResults.isEmpty && _searchController.text.isNotEmpty) {
      return const EmptyState(
        title: 'No se encontraron resultados',
        description: 'Intenta con otra dirección',
        icon: Icons.search_off,
      );
    }
    
    return ListView.builder(
      itemCount: _searchResults.length,
      itemBuilder: (context, index) {
        final location = _searchResults[index];
        return ListTile(
          leading: const Icon(Icons.location_on),
          title: Text(location.name ?? 'Ubicación'),
          subtitle: Text(location.address ?? ''),
          onTap: () => _selectLocation(location),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.selectionType == 'origin' 
            ? 'Buscar origen'
            : widget.selectionType == 'destination'
              ? 'Buscar destino'
              : 'Buscar destino',
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          // Barra de búsqueda
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              focusNode: _searchFocusNode,
              autofocus: true,
              decoration: InputDecoration(
                hintText: widget.selectionType == 'origin' 
                  ? 'Buscar origen...' 
                : widget.selectionType == 'destination'
                  ? 'Buscar destino...'
                  : 'Escribe tu destino...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {
                            _showRecentSearches = true;
                            _searchResults.clear();
                          });
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: isDark
                    ? AppColors.darkSurface
                    : AppColors.lightSurface,
              ),
              onChanged: (_) => _onSearchChanged(),
            ),
          ),
          
          // Lista de resultados o búsquedas recientes
          Expanded(
            child: _showRecentSearches
                ? ListView(
                    children: [
                      // Ubicación actual
                      ListTile(
                        leading: const Icon(Icons.my_location),
                        title: const Text('Usar ubicación actual'),
                        subtitle: BlocBuilder<HomeCubit, HomeState>(
                          builder: (context, state) {
                            if (state is HomeLoaded) {
                              return Text(
                                state.currentLocation.address ?? 'Mi ubicación',
                                overflow: TextOverflow.ellipsis,
                              );
                            }
                            return const Text('Cargando...');
                          },
                        ),
                        onTap: _useCurrentLocation,
                      ),
                      const Divider(),
                      _buildRecentSearches(),
                    ],
                  )
                : _buildSearchResults(),
          ),
        ],
      ),
    );
  }
}