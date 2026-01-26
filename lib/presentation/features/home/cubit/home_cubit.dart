import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:latlong2/latlong.dart';
import 'package:tapsi/core/services/location_service.dart';
import 'package:tapsi/data/models/location_model.dart';
import 'package:geolocator/geolocator.dart';

part 'home_state.dart';

class HomeCubit extends Cubit<HomeState> {
  final LocationService _locationService;
  StreamSubscription<Position>? _positionStream;
  Timer? _locationUpdateTimer;

  HomeCubit({required LocationService locationService})
      : _locationService = locationService,
        super(HomeInitial()) {
    initialize();
  }

  Future<void> initialize() async {
    emit(HomeLoading());
    
    try {
      final hasPermission = await _locationService.checkPermissions();
      if (!hasPermission) {
        emit(HomeError(
          message: 'Permisos de ubicación requeridos',
          isPermissionError: true,
        ));
        return;
      }
      
      final position = await _locationService.getCurrentPosition();
      final address = await _locationService.getAddressFromLatLng(
        position.latitude,
        position.longitude,
      );
      
      final currentLocation = LocationModel(
        latitude: position.latitude,
        longitude: position.longitude,
        address: address,
        name: 'Mi ubicación',
      );
      
      emit(HomeLoaded(
        currentLocation: currentLocation,
        mapCenter: LatLng(position.latitude, position.longitude),
        zoom: 15.0,
      ));

      _startLocationTracking();
      _startPeriodicUpdates();
    } catch (e) {
      emit(HomeError(message: 'Error al obtener ubicación: $e'));
    }
  }

  void _startLocationTracking() {
    _positionStream = _locationService.getPositionStream().listen((position) {
      final state = this.state;
      if (state is HomeLoaded) {
        emit(state.copyWith(
          currentLocation: LocationModel(
            latitude: position.latitude,
            longitude: position.longitude,
            address: state.currentLocation.address,
            name: 'Mi ubicación',
          ),
        ));
      }
    }, onError: (error) {
      print('Error en seguimiento de ubicación: $error');
    });
  }

  void _startPeriodicUpdates() {
    _locationUpdateTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) async {
        try {
          final position = await _locationService.getCurrentPosition();
          final address = await _locationService.getAddressFromLatLng(
            position.latitude,
            position.longitude,
          );
          
          final state = this.state;
          if (state is HomeLoaded) {
            emit(state.copyWith(
              currentLocation: LocationModel(
                latitude: position.latitude,
                longitude: position.longitude,
                address: address,
                name: 'Mi ubicación',
              ),
            ));
          }
        } catch (e) {
          print('Error en actualización periódica: $e');
        }
      },
    );
  }

  void updateMapCenter(LatLng center, double zoom) {
    final state = this.state;
    if (state is HomeLoaded) {
      emit(state.copyWith(
        mapCenter: center,
        zoom: zoom,
      ));
    }
  }

  void selectLocation(LocationModel location) {
    final state = this.state;
    if (state is HomeLoaded) {
      emit(state.copyWith(
        selectedLocation: location,
      ));
    }
  }

  void clearSelectedLocation() {
    final state = this.state;
    if (state is HomeLoaded) {
      emit(state.copyWith(
        selectedLocation: null,
      ));
    }
  }

  Future<void> requestLocationPermission() async {
    emit(HomeLoading());
    await initialize();
  }

  @override
  Future<void> close() {
    _positionStream?.cancel();
    _locationUpdateTimer?.cancel();
    return super.close();
  }
}