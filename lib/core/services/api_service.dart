// lib/core/services/api_service.dart
import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:tapsi/core/constants/api_constants.dart';
import 'package:tapsi/core/services/storage_service.dart';
import 'package:tapsi/core/utils/logger.dart';

class ApiService {
  late Dio _dio;
  final StorageService _storageService;
  final Connectivity _connectivity = Connectivity();

  ApiService(this._storageService) {
    _initializeDio();
  }

  void _initializeDio() {
    _dio = Dio(
      BaseOptions(
        baseUrl: ApiConstants.baseUrl,
        connectTimeout: ApiConstants.connectTimeout,
        receiveTimeout: ApiConstants.receiveTimeout,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'X-App-Version': '1.0.0',
          'X-Platform': Platform.isAndroid ? 'android' : 'ios',
        },
        validateStatus: (status) => status! < 500,
      ),
    );

    // Interceptores
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: _onRequest,
      onResponse: _onResponse,
      onError: _onError,
    ));

    // Logs en desarrollo
    if (kDebugMode) {
      _dio.interceptors.add(LogInterceptor(
        request: true,
        requestHeader: false,
        requestBody: true,
        responseHeader: false,
        responseBody: true,
        error: true,
        logPrint: (log) => Logger.d(log.toString()),
      ));
    }
  }

  Future<void> _onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    try {
      // Agregar token JWT
      final token = await _storageService.getToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }

      // Agregar timestamp para evitar cache
      if (options.method == 'GET') {
        options.queryParameters['_t'] = DateTime.now().millisecondsSinceEpoch;
      }

      Logger.i('🌐 ${options.method} ${options.path}');
      handler.next(options);
    } catch (error) {
      handler.reject(DioException(
        requestOptions: options,
        error: error,
        type: DioExceptionType.unknown,
      ));
    }
  }

  void _onResponse(
    Response response,
    ResponseInterceptorHandler handler,
  ) {
    Logger.i('✅ ${response.requestOptions.method} ${response.requestOptions.path} - ${response.statusCode}');
    
    // Verificar estructura de respuesta
    if (response.data is Map && response.data.containsKey('success')) {
      if (response.data['success'] == false) {
        final error = response.data['error'] ?? 'Unknown error';
        handler.reject(DioException(
          requestOptions: response.requestOptions,
          response: response,
          type: DioExceptionType.badResponse,
          error: error,
        ));
        return;
      }
    }
    
    handler.next(response);
  }

  Future<void> _onError(
    DioException error,
    ErrorInterceptorHandler handler,
  ) async {
    Logger.e('❌ ${error.requestOptions.method} ${error.requestOptions.path} - ${error.type}');

    // Manejar errores 401 (token expirado)
    if (error.response?.statusCode == 401) {
      await _handleUnauthorized(error);
    }

    // Formatear mensaje de error
    final formattedError = _formatError(error);
    handler.next(formattedError);
  }

  Future<void> _handleUnauthorized(DioException error) async {
    try {
      await _storageService.deleteToken();
      await _storageService.deleteUser();
      // Aquí podrías emitir un evento global si lo necesitas
    } catch (e) {
      Logger.e('Error handling unauthorized: $e');
    }
  }

  DioException _formatError(DioException error) {
    String message = 'Error de conexión';
    int? statusCode;

    if (error.response != null) {
      statusCode = error.response!.statusCode;
      final data = error.response!.data;

      if (data is Map && data.containsKey('error')) {
        message = data['error'].toString();
      } else if (data is Map && data.containsKey('message')) {
        message = data['message'].toString();
      } else if (data is String) {
        message = data;
      } else {
        message = 'Error ${error.response!.statusCode}';
      }
    } else if (error.type == DioExceptionType.connectionTimeout) {
      message = 'Tiempo de conexión agotado';
    } else if (error.type == DioExceptionType.receiveTimeout) {
      message = 'Tiempo de respuesta agotado';
    } else if (error.type == DioExceptionType.sendTimeout) {
      message = 'Tiempo de envío agotado';
    } else if (error.type == DioExceptionType.connectionError) {
      message = 'Error de conexión a internet';
    } else if (error.type == DioExceptionType.badResponse) {
      message = 'Respuesta inválida del servidor';
    } else if (error.type == DioExceptionType.cancel) {
      message = 'Solicitud cancelada';
    }

    return DioException(
      requestOptions: error.requestOptions,
      response: error.response,
      type: error.type,
      error: message,
    );
  }

  // MÉTODOS HTTP (manteniendo compatibilidad con tu código existente)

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
      throw Exception(e.error ?? 'Error en la petición');
    }
  }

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
      throw Exception(e.error ?? 'Error en la petición');
    }
  }

  // NUEVOS MÉTODOS para Fase 4

  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? data,
    bool requiresAuth = true,
    }) async {
    try {
        final response = await _dio.put(
        path,
        data: data,
        );
        return response.data;
    } on DioException catch (e) {
        if (kDebugMode) {
        print('❌ API Error (PUT $path): ${e.message}');
        }
        throw Exception(e.error ?? 'Error en la petición');
    }
    }

  Future<Response> patch(
    String path, {
    dynamic data,
    Options? options,
  }) async {
    try {
      return await _dio.patch(
        path,
        data: data,
        options: options,
      );
    } on DioException catch (e) {
      throw _formatError(e);
    }
  }

  Future<Response> delete(
    String path, {
    dynamic data,
    Options? options,
  }) async {
    try {
      return await _dio.delete(
        path,
        data: data,
        options: options,
      );
    } on DioException catch (e) {
      throw _formatError(e);
    }
  }

  // Método para retry automático
  Future<Response> retryRequest(
    Future<Response> Function() request, {
    int maxRetries = 3,
    Duration delay = const Duration(seconds: 1),
  }) async {
    for (int i = 0; i < maxRetries; i++) {
      try {
        return await request();
      } on DioException catch (e) {
        if (i == maxRetries - 1) rethrow;
        
        await Future.delayed(delay * (i + 1));
        
        if (e.type == DioExceptionType.connectionTimeout ||
            e.type == DioExceptionType.receiveTimeout ||
            e.type == DioExceptionType.sendTimeout ||
            e.type == DioExceptionType.connectionError) {
          continue;
        }
        rethrow;
      }
    }
    throw Exception('Max retries exceeded');
  }
  // Métodos específicos para autenticación - AGREGAR ESTOS

Future<Map<String, dynamic>> sendVerificationCode(String phone) async {
  try {
    final response = await post(
      ApiConstants.sendCode,  // Usa la constante de ApiConstants
      data: {'phone': phone},
      requiresAuth: false,
    );
    return response;
  } on DioException catch (e) {
    throw _formatError(e);
  } catch (e) {
    throw Exception('Error sending verification code: $e');
  }
}

Future<Map<String, dynamic>> verifyCode(String phone, String code) async {
  try {
    final response = await post(
      ApiConstants.verifyCode,  // Usa la constante de ApiConstants
      data: {'phone': phone, 'code': code},
      requiresAuth: false,
    );
    return response;
  } on DioException catch (e) {
    throw _formatError(e);
  } catch (e) {
    throw Exception('Error verifying code: $e');
  }
}

Future<Map<String, dynamic>> verifyToken() async {
  try {
    final response = await get(
      ApiConstants.verifyToken,  // Usa la constante de ApiConstants
      requiresAuth: true,
    );
    return response;
  } on DioException catch (e) {
    throw _formatError(e);
  } catch (e) {
    throw Exception('Error verifying token: $e');
  }
}

  // Verificar conexión
  Future<bool> isConnected() async {
    final result = await _connectivity.checkConnectivity();
    return result != ConnectivityResult.none;
  }
}