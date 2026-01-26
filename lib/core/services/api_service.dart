import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:tapsi/core/constants/api_constants.dart';
import 'package:tapsi/core/services/storage_service.dart';

class ApiService {
  late Dio _dio;
  final StorageService _storageService;

  ApiService(this._storageService) {
    _dio = Dio(
      BaseOptions(
        baseUrl: ApiConstants.baseUrl,
        connectTimeout: ApiConstants.connectTimeout,
        receiveTimeout: ApiConstants.receiveTimeout,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    // Interceptor para agregar token automáticamente
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          // Obtener token del storage
          final token = await _storageService.getToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          return handler.next(options);
        },
        onError: (error, handler) async {
          // Si el error es 401 (no autorizado), podrías hacer logout aquí
          if (error.response?.statusCode == 401) {
            // await _storageService.clearAll();
            // Navigate to login (manejado en otro lugar)
          }
          return handler.next(error);
        },
      ),
    );
  }

  // Método genérico para POST
  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? data,
    Map<String, dynamic>? queryParameters,
    bool requiresAuth = false,
  }) async {
    try {
      final response = await _dio.post(
        path,
        data: data,
        queryParameters: queryParameters,
      );

      return response.data;
    } on DioException catch (e) {
      if (kDebugMode) {
        print('❌ API Error (POST $path): ${e.message}');
        if (e.response != null) {
          print('Response data: ${e.response?.data}');
        }
      }
      
      // Manejar diferentes tipos de errores
      if (e.type == DioExceptionType.connectionTimeout) {
        throw Exception('Tiempo de conexión agotado');
      } else if (e.type == DioExceptionType.receiveTimeout) {
        throw Exception('Tiempo de respuesta agotado');
      } else if (e.response != null) {
        // Error del servidor
        final errorData = e.response!.data;
        throw Exception(errorData['error'] ?? 'Error del servidor');
      } else {
        throw Exception('Error de conexión: ${e.message}');
      }
    }
  }

  // Método genérico para GET
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool requiresAuth = true,
  }) async {
    try {
      final response = await _dio.get(
        path,
        queryParameters: queryParameters,
      );

      return response.data;
    } on DioException catch (e) {
      if (kDebugMode) {
        print('❌ API Error (GET $path): ${e.message}');
      }
      throw Exception(e.message ?? 'Error en la petición');
    }
  }

  // Métodos específicos para autenticación
  Future<Map<String, dynamic>> sendVerificationCode(String phone) async {
    return await post(ApiConstants.sendCode, data: {'phone': phone});
  }

  Future<Map<String, dynamic>> verifyCode(String phone, String code) async {
    return await post(
      ApiConstants.verifyCode,
      data: {'phone': phone, 'code': code},
    );
  }

  Future<Map<String, dynamic>> verifyToken() async {
    return await get(ApiConstants.verifyToken);
  }
}