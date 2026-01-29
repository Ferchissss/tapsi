// lib/core/services/firebase_auth_service.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:tapsi/data/models/user_model.dart';

class FirebaseAuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  String? _verificationId;
  
  // Obtener usuario actual
  User? get currentUser => _auth.currentUser;
  
  // Stream del estado de autenticación
  Stream<User?> get authStateChanges => _auth.authStateChanges();
  
  // Enviar código SMS
  Future<Map<String, dynamic>> sendVerificationCode(String phoneNumber) async {
    try {
      await _auth.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        timeout: const Duration(seconds: 60),
        verificationCompleted: (PhoneAuthCredential credential) async {
          // Auto-verificación en Android
          if (kDebugMode) {
            print('📱 Verificación automática completada');
          }
        },
        verificationFailed: (FirebaseAuthException e) {
          if (kDebugMode) {
            print('❌ Error de verificación: ${e.message}');
          }
        },
        codeSent: (String verificationId, int? resendToken) {
          _verificationId = verificationId;
          if (kDebugMode) {
            print('✅ Código enviado. VerificationId: $verificationId');
          }
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          _verificationId = verificationId;
        },
      );

      return {
        'success': true,
        'message': 'Código enviado correctamente',
      };
    } catch (e) {
      return {
        'success': false,
        'error': 'Error al enviar código: $e',
      };
    }
  }

  // Verificar código SMS
  Future<Map<String, dynamic>> verifyCode(String code) async {
    try {
      if (_verificationId == null) {
        return {
          'success': false,
          'error': 'No hay ID de verificación',
        };
      }

      // Crear credencial
      final credential = PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: code,
      );

      // Iniciar sesión con la credencial
      final userCredential = await _auth.signInWithCredential(credential);
      final user = userCredential.user;

      if (user == null) {
        return {
          'success': false,
          'error': 'No se pudo autenticar',
        };
      }

      // Verificar si el usuario existe en Firestore
      final userDoc = await _firestore.collection('users').doc(user.uid).get();
      
      final isNewUser = !userDoc.exists;
      
      // Si es nuevo usuario, crear documento básico
      if (isNewUser) {
        await _firestore.collection('users').doc(user.uid).set({
          'id': user.uid,
          'phone': user.phoneNumber,
          'name': 'Usuario ${user.phoneNumber?.substring(user.phoneNumber!.length - 4)}',
          'email': null,
          'photoUrl': null,
          'isActive': true,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      // Obtener datos actualizados
      final userData = await getUserData(user.uid);

      return {
        'success': true,
        'data': {
          'user': userData,
          'isNewUser': isNewUser,
        },
      };
    } catch (e) {
      return {
        'success': false,
        'error': 'Error al verificar código: $e',
      };
    }
  }

  // Completar perfil
  Future<Map<String, dynamic>> completeProfile({
    required String name,
    String? email,
  }) async {
    try {
      final user = currentUser;
      if (user == null) {
        return {
          'success': false,
          'error': 'Usuario no autenticado',
        };
      }

      await _firestore.collection('users').doc(user.uid).update({
        'name': name,
        'email': email,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      final userData = await getUserData(user.uid);

      return {
        'success': true,
        'data': {'user': userData},
      };
    } catch (e) {
      return {
        'success': false,
        'error': 'Error al completar perfil: $e',
      };
    }
  }

  // Obtener datos del usuario
  Future<Map<String, dynamic>> getUserData(String userId) async {
    try {
      final doc = await _firestore.collection('users').doc(userId).get();
      
      if (!doc.exists) {
        throw Exception('Usuario no encontrado');
      }

      final data = doc.data()!;
      
      return {
        'id': userId,
        'phone': data['phone'] ?? '',
        'name': data['name'] ?? '',
        'email': data['email'],
        'photoUrl': data['photoUrl'],
        'createdAt': (data['createdAt'] as Timestamp?)?.toDate().toIso8601String(),
        'updatedAt': (data['updatedAt'] as Timestamp?)?.toDate().toIso8601String(),
      };
    } catch (e) {
      throw Exception('Error al obtener datos: $e');
    }
  }

  // Cerrar sesión
  Future<void> signOut() async {
    await _auth.signOut();
  }

  // Verificar si hay usuario autenticado
  bool get isAuthenticated => currentUser != null;
}