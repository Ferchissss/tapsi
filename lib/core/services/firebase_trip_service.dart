// lib/core/services/firebase_trip_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:tapsi/data/models/trip_model.dart';
import 'package:tapsi/data/models/driver_model.dart';

class FirebaseTripService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Crear viaje
  Future<Map<String, dynamic>> createTrip({
    required double originLat,
    required double originLng,
    required String originAddress,
    required double destLat,
    required double destLng,
    required String destAddress,
    required String vehicleType,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        return {
          'success': false,
          'error': 'Usuario no autenticado',
        };
      }

      // Calcular estimado (simulado)
      final estimatedDistance = 5000.0; // 5km
      final estimatedDuration = 10; // 10 minutos
      final baseFare = 5.0;
      final perKmRate = 2.5;
      double estimatedFare = baseFare + (estimatedDistance / 1000) * perKmRate;

      // Ajustar por tipo de vehículo
      if (vehicleType == 'premium') estimatedFare *= 1.5;
      if (vehicleType == 'van') estimatedFare *= 2.0;

      // Buscar conductor disponible
      final driver = await _findAvailableDriver(vehicleType);

      // Crear documento del viaje
      final tripRef = _firestore.collection('trips').doc();
      
      final tripData = {
        'id': tripRef.id,
        'userId': user.uid,
        'driverId': driver?['id'],
        'status': driver != null ? 'accepted' : 'searching',
        'originLat': originLat,
        'originLng': originLng,
        'originAddress': originAddress,
        'destLat': destLat,
        'destLng': destLng,
        'destAddress': destAddress,
        'vehicleType': vehicleType,
        'estimatedFare': estimatedFare,
        'finalFare': null,
        'estimatedDistance': estimatedDistance,
        'actualDistance': null,
        'estimatedDuration': estimatedDuration,
        'actualDuration': null,
        'requestedAt': FieldValue.serverTimestamp(),
        'acceptedAt': driver != null ? FieldValue.serverTimestamp() : null,
        'arrivedAt': null,
        'startedAt': null,
        'completedAt': null,
        'cancelledAt': null,
        'userRating': null,
        'driverRating': null,
        'userComment': null,
        'driverComment': null,
      };

      await tripRef.set(tripData);

      // Si hay conductor, actualizar su estado
      if (driver != null) {
        await _firestore.collection('drivers').doc(driver['id']).update({
          'status': 'busy',
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      return {
        'success': true,
        'data': {
          'trip': tripData,
          'driver': driver,
        },
      };
    } catch (e) {
      return {
        'success': false,
        'error': 'Error al crear viaje: $e',
      };
    }
  }

  // Buscar conductor disponible
  Future<Map<String, dynamic>?> _findAvailableDriver(String vehicleType) async {
    try {
      final driversQuery = await _firestore
          .collection('drivers')
          .where('status', isEqualTo: 'available')
          .where('isVerified', isEqualTo: true)
          .where('vehicle.type', isEqualTo: vehicleType)
          .limit(10)
          .get();

      if (driversQuery.docs.isEmpty) {
        return null;
      }

      // Seleccionar conductor al azar
      final randomIndex = DateTime.now().millisecond % driversQuery.docs.length;
      final driverDoc = driversQuery.docs[randomIndex];
      
      final data = driverDoc.data();
      
      return {
        'id': driverDoc.id,
        'userId': data['userId'],
        'name': data['name'],
        'photoUrl': data['photoUrl'],
        'licenseNumber': data['licenseNumber'],
        'status': 'busy',
        'rating': data['rating'] ?? 5.0,
        'totalTrips': data['totalTrips'] ?? 0,
        'vehicle': data['vehicle'],
        'currentLat': data['currentLat'],
        'currentLng': data['currentLng'],
      };
    } catch (e) {
      print('Error buscando conductor: $e');
      return null;
    }
  }

  // Obtener viaje por ID
  Future<Map<String, dynamic>> getTripById(String tripId) async {
    try {
      final doc = await _firestore.collection('trips').doc(tripId).get();
      
      if (!doc.exists) {
        return {
          'success': false,
          'error': 'Viaje no encontrado',
        };
      }

      return {
        'success': true,
        'data': {'trip': doc.data()},
      };
    } catch (e) {
      return {
        'success': false,
        'error': 'Error al obtener viaje: $e',
      };
    }
  }

  // Stream del viaje (para actualizaciones en tiempo real)
  Stream<DocumentSnapshot> getTripStream(String tripId) {
    return _firestore.collection('trips').doc(tripId).snapshots();
  }

  // Obtener historial de viajes
  Future<Map<String, dynamic>> getTripHistory({int page = 1, int limit = 20}) async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        return {
          'success': false,
          'error': 'Usuario no autenticado',
        };
      }

      final query = await _firestore
          .collection('trips')
          .where('userId', isEqualTo: user.uid)
          .orderBy('requestedAt', descending: true)
          .limit(limit)
          .get();

      final trips = query.docs.map((doc) => doc.data()).toList();

      return {
        'success': true,
        'data': {
          'trips': trips,
          'pagination': {
            'page': page,
            'limit': limit,
            'total': trips.length,
            'hasMore': trips.length == limit,
          },
        },
      };
    } catch (e) {
      return {
        'success': false,
        'error': 'Error al obtener historial: $e',
      };
    }
  }

  // Cancelar viaje
  Future<Map<String, dynamic>> cancelTrip(String tripId) async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        return {
          'success': false,
          'error': 'Usuario no autenticado',
        };
      }

      // Obtener viaje
      final tripDoc = await _firestore.collection('trips').doc(tripId).get();
      
      if (!tripDoc.exists) {
        return {
          'success': false,
          'error': 'Viaje no encontrado',
        };
      }

      final tripData = tripDoc.data()!;
      
      // Verificar permisos
      if (tripData['userId'] != user.uid) {
        return {
          'success': false,
          'error': 'No autorizado',
        };
      }

      // Actualizar estado del viaje
      await _firestore.collection('trips').doc(tripId).update({
        'status': 'cancelled',
        'cancelledAt': FieldValue.serverTimestamp(),
      });

      // Si hay conductor asignado, liberarlo
      if (tripData['driverId'] != null) {
        await _firestore.collection('drivers').doc(tripData['driverId']).update({
          'status': 'available',
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      return {
        'success': true,
        'data': {'message': 'Viaje cancelado'},
      };
    } catch (e) {
      return {
        'success': false,
        'error': 'Error al cancelar viaje: $e',
      };
    }
  }

  // Actualizar estado del viaje
  Future<void> updateTripStatus(String tripId, String status) async {
    await _firestore.collection('trips').doc(tripId).update({
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}