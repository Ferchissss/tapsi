import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';
import 'trip_state.dart';

class TripCubit extends Cubit<TripState> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  StreamSubscription? _tripSubscription;
  Map<String, dynamic>? currentDriver;

  TripCubit() : super(TripInitial());

  Future<void> requestTrip({
    required String userId,
    required String pickupAddress,
    required String dropoffAddress,
    required double pickupLat,
    required double pickupLng,
    required double dropoffLat,
    required double dropoffLng,
    required String vehicleType,
    required double estimatedPrice,
  }) async {
    try {
      emit(TripLoading());

      final tripData = {
        'userId': userId,
        'pickupAddress': pickupAddress,
        'dropoffAddress': dropoffAddress,
        'pickupLat': pickupLat,
        'pickupLng': pickupLng,
        'dropoffLat': dropoffLat,
        'dropoffLng': dropoffLng,
        'vehicleType': vehicleType,
        'estimatedPrice': estimatedPrice,
        'status': 'searching',
        'createdAt': FieldValue.serverTimestamp(),
      };

      final docRef = await _firestore.collection('trips').add(tripData);
      
      _listenToTripUpdates(docRef.id);

    } catch (e) {
      emit(TripError('Error al solicitar viaje: $e'));
    }
  }

  void _listenToTripUpdates(String tripId) {
    _tripSubscription?.cancel();
    _tripSubscription = _firestore.collection('trips').doc(tripId).snapshots().listen((snapshot) {
      if (!snapshot.exists) {
        emit(TripError('Viaje no encontrado'));
        return;
      }

      final data = snapshot.data() as Map<String, dynamic>;
      final trip = {...data, 'id': tripId};
      final status = data['status'] as String;

      switch (status) {
        case 'searching':
          emit(TripSearchingDriver(trip));
          break;
        case 'assigned':
          if (data['driver'] != null) {
            currentDriver = data['driver'] as Map<String, dynamic>;
            emit(TripDriverAssigned(trip, currentDriver!));
          }
          break;
        case 'arriving':
          if (currentDriver != null) {
            final eta = data['eta'] as int? ?? 5;
            emit(TripDriverArriving(trip, currentDriver!, eta));
          }
          break;
        case 'arrived':
          if (currentDriver != null) {
            emit(TripDriverArrived(trip, currentDriver!));
          }
          break;
        case 'in_progress':
          if (currentDriver != null) {
            emit(TripInProgress(trip, currentDriver!));
          }
          break;
        case 'completed':
          emit(TripCompleted(trip));
          _tripSubscription?.cancel();
          break;
        case 'cancelled':
          emit(TripCancelled('Viaje cancelado'));
          _tripSubscription?.cancel();
          break;
      }
    });
  }

  Future<void> cancelTrip() async {
    try {
      final currentState = state;
      String? tripId;

      if (currentState is TripSearchingDriver) {
        tripId = currentState.trip['id'];
      } else if (currentState is TripDriverAssigned) {
        tripId = currentState.trip['id'];
      } else if (currentState is TripDriverArriving) {
        tripId = currentState.trip['id'];
      }

      if (tripId != null) {
        await _firestore.collection('trips').doc(tripId).update({
          'status': 'cancelled',
          'cancelledAt': FieldValue.serverTimestamp(),
        });
        emit(TripCancelled('Viaje cancelado por el usuario'));
      }
    } catch (e) {
      emit(TripError('Error al cancelar viaje: $e'));
    }
  }

  Future<void> startTrip() async {
    try {
      final currentState = state;
      if (currentState is TripDriverArrived) {
        final tripId = currentState.trip['id'];
        await _firestore.collection('trips').doc(tripId).update({
          'status': 'in_progress',
          'startedAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      emit(TripError('Error al iniciar viaje: $e'));
    }
  }

  @override
  Future<void> close() {
    _tripSubscription?.cancel();
    return super.close();
  }
}