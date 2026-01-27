import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tapsi/core/services/api_service.dart';
import 'package:tapsi/data/models/trip_model.dart';

part 'trip_state.dart';

class TripCubit extends Cubit<TripState> {
  final ApiService _apiService;
  
  TripCubit(this._apiService) : super(TripInitial());
  
  Future<void> createTrip({
    required double originLat,
    required double originLng,
    required String originAddress,
    required double destLat,
    required double destLng,
    required String destAddress,
    required String vehicleType,
  }) async {
    emit(TripLoading());
    
    try {
      final response = await _apiService.post(
        '/api/v1/trips',
        data: {
          'origin': {
            'lat': originLat,
            'lng': originLng,
            'address': originAddress,
          },
          'destination': {
            'lat': destLat,
            'lng': destLng,
            'address': destAddress,
          },
          'vehicleType': vehicleType,
        },
      );
      
      final trip = TripModel.fromJson(response['data']['trip']);
      emit(TripCreated(trip: trip));
      
    } catch (e) {
      emit(TripError(message: 'Error creating trip: $e'));
    }
  }
  
  Future<void> getTripHistory() async {
    emit(TripLoading());
    
    try {
      final response = await _apiService.get('/api/v1/trips/history');
      
      final trips = (response['data']['trips'] as List)
          .map((json) => TripModel.fromJson(json))
          .toList();
      
      emit(TripHistoryLoaded(trips: trips));
      
    } catch (e) {
      emit(TripError(message: 'Error loading trip history: $e'));
    }
  }
  
  Future<void> cancelTrip(String tripId) async {
    emit(TripLoading());
    
    try {
      await _apiService.patch('/api/v1/trips/$tripId/cancel');
      emit(TripCancelled());
      
    } catch (e) {
      emit(TripError(message: 'Error cancelling trip: $e'));
    }
  }
}