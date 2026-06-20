import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dio/dio.dart';
import '../models/models.dart';
import '../services/api_service.dart';

class AuthProvider extends ChangeNotifier {
  final ApiService _api = ApiService();

  User?   _user;
  bool    _loading = false;
  String? _error;

  User?   get user      => _user;
  bool    get loading   => _loading;
  String? get error     => _error;
  bool    get isLoggedIn => _user != null;

  // ── Auto login dari token tersimpan ─────────────────────────
  Future<void> tryAutoLogin() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    if (token == null) return;
    try {
      _user = await _api.getMe();
      notifyListeners();
    } catch (_) {
      // Token expired / invalid → hapus
      await prefs.remove('token');
    }
  }

  // ── Login ────────────────────────────────────────────────────
  Future<bool> login(String email, String password) async {
    _loading = true;
    _error   = null;
    notifyListeners();
    try {
      final data  = await _api.login(email, password);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('token', data['token']);
      _user    = User.fromJson(data['user']);
      _loading = false;
      notifyListeners();
      return true;
    } catch (e) {
      if (e is DioException && e.response?.data != null) {
        final resData = e.response!.data;
        if (resData is Map && resData.containsKey('message')) {
          _error = resData['message'];
        } else {
          _error = 'Email atau password salah.';
        }
      } else {
        _error = 'Koneksi ke server gagal. Periksa jaringan Anda.';
      }
      _loading = false;
      notifyListeners();
      return false;
    }
  }

  // ── Register ─────────────────────────────────────────────────
  Future<bool> register(String name, String email, String password) async {
    _loading = true;
    _error   = null;
    notifyListeners();
    try {
      final data  = await _api.register(name, email, password);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('token', data['token']);
      _user    = User.fromJson(data['user']);
      _loading = false;
      notifyListeners();
      return true;
    } catch (e) {
      if (e is DioException && e.response?.data != null) {
        final resData = e.response!.data;
        if (resData is Map && resData.containsKey('message')) {
          _error = resData['message'];
        } else {
          _error = 'Registrasi gagal. Email mungkin sudah terdaftar.';
        }
      } else {
        _error = 'Koneksi ke server gagal. Periksa jaringan Anda.';
      }
      _loading = false;
      notifyListeners();
      return false;
    }
  }

  // ── Logout ───────────────────────────────────────────────────
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    _user = null;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
