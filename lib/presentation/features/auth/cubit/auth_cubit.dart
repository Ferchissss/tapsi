import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:tapsi/core/services/storage_service.dart';
import 'package:tapsi/data/models/user_model.dart';
import 'dart:convert';

part 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  final StorageService _storageService;
  final FirebaseAuth _firebaseAuth;
  String? _verificationId;

  AuthCubit({
    required StorageService storageService,
    FirebaseAuth? firebaseAuth,
  })  : _storageService = storageService,
        _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance,
        super(AuthInitial()) {
    _checkAuthStatus();
  }

  Future<void> _checkAuthStatus() async {
    emit(AuthLoading());
    
    try {
      final token = await _storageService.getToken();
      final userJson = await _storageService.getUser();
      
      if (token != null && userJson != null) {
        // Verificar si el token de Firebase sigue válido
        final currentUser = _firebaseAuth.currentUser;
        
        if (currentUser != null) {
          final userMap = jsonDecode(userJson) as Map<String, dynamic>;
          final user = UserModel.fromJson(userMap);
          emit(AuthAuthenticated(user: user));
        } else {
          // Token expirado
          await _storageService.clearAll();
          emit(AuthUnauthenticated());
        }
      } else {
        emit(AuthUnauthenticated());
      }
    } catch (e) {
      emit(AuthUnauthenticated());
    }
  }

  Future<void> sendVerificationCode(String phone) async {
    emit(AuthLoading());
    
    try {
      await _firebaseAuth.verifyPhoneNumber(
        phoneNumber: phone,
        verificationCompleted: (PhoneAuthCredential credential) async {
          // Auto-verificación (en emulador o device linking)
          await _signInWithCredential(credential);
        },
        verificationFailed: (FirebaseAuthException e) {
          emit(AuthError(message: _getErrorMessage(e)));
        },
        codeSent: (String verificationId, int? resendToken) {
          _verificationId = verificationId;
          emit(VerificationCodeSent(phone: phone));
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          _verificationId = verificationId;
        },
        timeout: const Duration(seconds: 60),
      );
    } catch (e) {
      emit(AuthError(message: 'Error al enviar el código: $e'));
    }
  }

  Future<void> verifyCode(String code) async {
    emit(AuthLoading());
    
    try {
      if (_verificationId == null) {
        throw Exception('ID de verificación no disponible');
      }
      
      final credential = PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: code,
      );
      
      await _signInWithCredential(credential);
    } catch (e) {
      emit(AuthError(message: 'Error al verificar el código: $e'));
    }
  }

  Future<void> _signInWithCredential(PhoneAuthCredential credential) async {
    try {
      final userCredential = await _firebaseAuth.signInWithCredential(credential);
      final firebaseUser = userCredential.user;
      
      if (firebaseUser != null) {
        // Crear o actualizar usuario en nuestra base
        final user = UserModel(
          id: firebaseUser.uid,
          name: firebaseUser.displayName ?? 'Usuario Tapsi',
          phone: firebaseUser.phoneNumber ?? '',
          email: firebaseUser.email,
          photoUrl: firebaseUser.photoURL,
          createdAt: DateTime.now(),
        );
        
        // Obtener token
        final token = await firebaseUser.getIdToken();
        
        // Guardar en storage
        await _storageService.saveToken(token ?? '');
        await _storageService.saveUser(user.toJson().toString());
        
        // Verificar si el perfil está completo
        if (firebaseUser.displayName == null || 
            firebaseUser.displayName!.isEmpty) {
          emit(ProfileSetupRequired(
            phone: firebaseUser.phoneNumber ?? '',
            verificationId: _verificationId,
          ));
        } else {
          emit(AuthAuthenticated(user: user));
        }
      } else {
        emit(AuthError(message: 'No se pudo obtener información del usuario'));
      }
    } catch (e) {
      emit(AuthError(message: 'Error al iniciar sesión: $e'));
    }
  }

  Future<void> completeProfile({
    required String name,
    String? email,
  }) async {
    emit(AuthLoading());
    
    try {
      final currentUser = _firebaseAuth.currentUser;
      
      if (currentUser == null) {
        throw Exception('Usuario no autenticado');
      }
      
      // Actualizar en Firebase
      await currentUser.updateDisplayName(name);
      if (email != null && email.isNotEmpty) {
        
      }
      
      // Actualizar nuestro modelo
      final updatedUser = UserModel(
        id: currentUser.uid,
        name: name,
        phone: currentUser.phoneNumber ?? '',
        email: email ?? currentUser.email,
        photoUrl: currentUser.photoURL,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      
      await _storageService.saveUser(updatedUser.toJson().toString());
      
      emit(AuthAuthenticated(user: updatedUser));
    } catch (e) {
      emit(AuthError(message: 'Error al completar perfil: $e'));
    }
  }

  Future<void> logout() async {
    emit(AuthLoading());
    
    try {
      await _firebaseAuth.signOut();
      await _storageService.clearAll();
      emit(AuthUnauthenticated());
    } catch (e) {
      emit(AuthError(message: 'Error al cerrar sesión: $e'));
    }
  }

  String _getErrorMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-phone-number':
        return 'Número de teléfono inválido';
      case 'too-many-requests':
        return 'Demasiados intentos. Intenta más tarde';
      case 'quota-exceeded':
        return 'Límite de SMS excedido. Contacta al soporte';
      case 'session-expired':
        return 'La sesión expiró. Intenta nuevamente';
      default:
        return e.message ?? 'Error desconocido';
    }
  }
}