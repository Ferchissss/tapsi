import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tapsi/core/services/firebase_auth_service.dart';
import 'package:tapsi/data/models/user_model.dart';

part 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  final FirebaseAuthService _authService;

  AuthCubit({
    required FirebaseAuthService authService,
  })  : _authService = authService,
        super(AuthInitial()) {
    _checkAuthStatus();
  }

  Future<void> _checkAuthStatus() async {
    emit(AuthLoading());
    
    // Firebase maneja la autenticación automáticamente
    if (_authService.isAuthenticated) {
      try {
        final userId = _authService.currentUser!.uid;
        final userData = await _authService.getUserData(userId);
        
        final user = UserModel(
          id: userData['id'],
          name: userData['name'],
          phone: userData['phone'],
          email: userData['email'],
          photoUrl: userData['photoUrl'],
          createdAt: DateTime.parse(userData['createdAt'] ?? DateTime.now().toIso8601String()),
        );
        
        emit(AuthAuthenticated(user: user));
      } catch (e) {
        emit(AuthUnauthenticated());
      }
    } else {
      emit(AuthUnauthenticated());
    }
  }

  Future<void> sendVerificationCode(String phone) async {
    emit(AuthLoading());
    
    try {
      final result = await _authService.sendVerificationCode(phone);
      
      if (result['success'] == true) {
        emit(VerificationCodeSent(phone: phone));
      } else {
        emit(AuthError(message: result['error'] ?? 'Error al enviar código'));
      }
    } catch (e) {
      emit(AuthError(message: 'Error: $e'));
    }
  }

  Future<void> verifyCode(String code, String phone) async {
    emit(AuthLoading());
    
    try {
      final result = await _authService.verifyCode(code);
      
      if (result['success'] == true) {
        final userData = result['data']['user'];
        final isNewUser = result['data']['isNewUser'] ?? false;
        
        final user = UserModel(
          id: userData['id'],
          name: userData['name'],
          phone: userData['phone'],
          email: userData['email'],
          photoUrl: userData['photoUrl'],
          createdAt: DateTime.parse(userData['createdAt'] ?? DateTime.now().toIso8601String()),
        );
        
        // Verificar si necesita completar perfil
        final defaultName = 'Usuario ${phone.substring(phone.length - 4)}';
        final nameIsDefault = user.name == defaultName;
        
        if (isNewUser || nameIsDefault) {
          emit(ProfileSetupRequired(phone: phone));
        } else {
          emit(AuthAuthenticated(user: user));
        }
      } else {
        emit(AuthError(message: result['error'] ?? 'Código inválido'));
      }
    } catch (e) {
      emit(AuthError(message: 'Error al verificar código: $e'));
    }
  }

  Future<void> completeProfile({
    required String name,
    String? email,
  }) async {
    emit(AuthLoading());
    
    try {
      final result = await _authService.completeProfile(
        name: name,
        email: email,
      );
      
      if (result['success'] == true) {
        final userData = result['data']['user'];
        
        final user = UserModel(
          id: userData['id'],
          name: userData['name'],
          phone: userData['phone'],
          email: userData['email'],
          photoUrl: userData['photoUrl'],
          createdAt: DateTime.parse(userData['createdAt'] ?? DateTime.now().toIso8601String()),
        );
        
        emit(AuthAuthenticated(user: user));
      } else {
        emit(AuthError(message: result['error'] ?? 'Error al completar perfil'));
      }
    } catch (e) {
      emit(AuthError(message: 'Error: $e'));
    }
  }

  Future<void> logout() async {
    emit(AuthLoading());
    
    try {
      await _authService.signOut();
      emit(AuthUnauthenticated());
    } catch (e) {
      emit(AuthError(message: 'Error al cerrar sesión: $e'));
    }
  }
}