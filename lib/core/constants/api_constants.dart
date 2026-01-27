class ApiConstants {
  // Base URL (cambiar según tu entorno)
  static const String baseUrl = 'http://192.168.100.106:3000';
  // Para Android emulador: 'http://10.0.2.2:3000'
  // Para iOS simulator: 'http://localhost:3000'
  // Para dispositivo físico: 'http://TU_IP_LOCAL:3000'

  // Endpoints
  static const String sendCode = '/api/v1/auth/send-code';
  static const String verifyCode = '/api/v1/auth/verify-code';
  static const String verifyToken = '/api/v1/auth/verify';
  
  // Timeouts
  static const Duration connectTimeout = Duration(seconds: 30);
  static const Duration receiveTimeout = Duration(seconds: 30);
}