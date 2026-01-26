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

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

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

  @override
  void initState() {
    super.initState();
    _searchFocusNode.requestFocus();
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

        setState(() {
          _searchResults = results;
          _isSearching = false;
        });
      } catch (e) {
        setState(() {
          _isSearching = false;
          _searchResults = [];
        });
      }
    });
  }

  void _selectLocation(LocationModel location) {
    // Actualizar en el home cubit
    context.read<HomeCubit>().selectLocation(location);
    
    // Navegar de regreso al home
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
        title: const Text('Buscar destino'),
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
                hintText: 'Escribe tu destino...',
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

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    _debounceTimer?.cancel();
    super.dispose();
  }
}