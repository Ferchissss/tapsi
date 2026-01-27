import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:tapsi/core/services/storage_service.dart';

class SocketService {
  IO.Socket? _socket;
  final StorageService _storageService;
  
  SocketService(this._storageService);
  
  Future<void> connect() async {
    try {
      final token = await _storageService.getToken();
      
      if (token == null) {
        throw Exception('No authentication token');
      }
      
      _socket = IO.io(
        'http://10.0.2.2:3000',
        IO.OptionBuilder()
          .setTransports(['websocket'])
          .enableAutoConnect()
          .setExtraHeaders({'Authorization': 'Bearer $token'})
          .build(),
      );
      
      _socket?.connect();
      
      _socket?.onConnect((_) {
        print('✅ Socket connected');
      });
      
      _socket?.onDisconnect((_) {
        print('🔌 Socket disconnected');
      });
      
      _socket?.onError((error) {
        print('❌ Socket error: $error');
      });
      
    } catch (e) {
      print('Error connecting socket: $e');
    }
  }
  
  void joinTrip(String tripId) {
    _socket?.emit('join_trip', {'tripId': tripId});
  }
  
  void updateUserLocation({
    required String tripId,
    required double lat,
    required double lng,
    double? accuracy,
  }) {
    _socket?.emit('user_location_update', {
      'tripId': tripId,
      'lat': lat,
      'lng': lng,
      'accuracy': accuracy,
    });
  }
  
  void sendMessage({
    required String tripId,
    required String content,
  }) {
    _socket?.emit('send_message', {
      'tripId': tripId,
      'content': content,
    });
  }
  
  void onNewMessage(Function(Map<String, dynamic>) callback) {
    _socket?.on('new_message', (data) {
      callback(data);
    });
  }
  
  void onDriverLocation(Function(Map<String, dynamic>) callback) {
    _socket?.on('driver_location', (data) {
      callback(data);
    });
  }
  
  void onTripAccepted(Function(Map<String, dynamic>) callback) {
    _socket?.on('trip_accepted', (data) {
      callback(data);
    });
  }
  
  void disconnect() {
    _socket?.disconnect();
    _socket = null;
  }
}