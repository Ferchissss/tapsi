import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  static const String _tokenKey = 'auth_token';
  static const String _userKey = 'user_data';
  static const String _themeKey = 'app_theme';
  static const String _localeKey = 'app_locale';
  static const String _firstLaunchKey = 'first_launch';
  static const String _fcmTokenKey = 'fcm_token';
  
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();
  late SharedPreferences _prefs;

  static final StorageService _instance = StorageService._internal();
  
  factory StorageService() => _instance;
  
  StorageService._internal();

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  // Token JWT
  Future<void> saveToken(String token) async {
    await _secureStorage.write(key: _tokenKey, value: token);
  }

  Future<String?> getToken() async {
    return await _secureStorage.read(key: _tokenKey);
  }

  Future<void> deleteToken() async {
    await _secureStorage.delete(key: _tokenKey);
  }

  // Datos de usuario
  Future<void> saveUser(String userJson) async {
    await _prefs.setString(_userKey, userJson);
  }

  Future<String?> getUser() async {
    return _prefs.getString(_userKey);
  }

  Future<void> deleteUser() async {
    await _prefs.remove(_userKey);
  }

  // Tema de la app
  Future<void> saveTheme(String theme) async {
    await _prefs.setString(_themeKey, theme);
  }

  Future<String?> getTheme() async {
    return _prefs.getString(_themeKey);
  }

  // Primera ejecución
  Future<bool> isFirstLaunch() async {
    final firstLaunch = _prefs.getBool(_firstLaunchKey) ?? true;
    if (firstLaunch) {
      await _prefs.setBool(_firstLaunchKey, false);
    }
    return firstLaunch;
  }

  // FCM Token
  Future<void> saveFCMToken(String token) async {
    await _prefs.setString(_fcmTokenKey, token);
  }

  Future<String?> getFCMToken() async {
    return _prefs.getString(_fcmTokenKey);
  }

  // Métodos adicionales
  Future<void> saveBool(String key, bool value) async {
    await _prefs.setBool(key, value);
  }

  Future<bool?> getBool(String key) async {
    return _prefs.getBool(key);
  }

  Future<void> saveString(String key, String value) async {
    await _prefs.setString(key, value);
  }

  Future<String?> getString(String key) async {
    return _prefs.getString(key);
  }

  Future<void> saveInt(String key, int value) async {
    await _prefs.setInt(key, value);
  }

  Future<int?> getInt(String key) async {
    return _prefs.getInt(key);
  }

  Future<void> remove(String key) async {
    await _prefs.remove(key);
  }

  // Limpiar todo (logout)
  Future<void> clearAll() async {
    await _secureStorage.deleteAll();
    await _prefs.clear();
  }
}