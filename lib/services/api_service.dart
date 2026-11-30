import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config.dart';

class ApiException implements Exception {
  final String message;
  ApiException(this.message);
  @override
  String toString() => message;
}

class ApiService {
  static const _kToken = 'token';
  static const _kNama = 'nama';
  static const _kNis = 'nis';
  static const _kRiwayat = 'riwayat_cache';

  // ---------- Penyimpanan lokal ----------
  static Future<String?> getToken() async =>
      (await SharedPreferences.getInstance()).getString(_kToken);

  static Future<Map<String, String>> getProfil() async {
    final p = await SharedPreferences.getInstance();
    return {'nama': p.getString(_kNama) ?? '', 'nis': p.getString(_kNis) ?? ''};
  }

  static Future<void> logout() async {
    final p = await SharedPreferences.getInstance();
    await p.clear();
  }

  static Future<List<dynamic>> riwayatCache() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_kRiwayat);
    return raw == null ? [] : jsonDecode(raw) as List<dynamic>;
  }

  // ---------- HTTP helper ----------
  static Future<Map<String, String>> _headers() async {
    final token = await getToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  static dynamic _handle(http.Response res) {
    dynamic body;
    try {
      body = jsonDecode(res.body);
    } catch (_) {
      body = null;
    }
    if (res.statusCode >= 200 && res.statusCode < 300) return body;
    final msg = (body is Map && body['error'] != null)
        ? body['error'].toString()
        : 'Terjadi kesalahan (${res.statusCode})';
    throw ApiException(msg);
  }

  // ---------- Endpoint ----------
  static Future<void> login(String nis, String password) async {
    try {
      final res = await http
          .post(
            Uri.parse('${AppConfig.baseUrl}/api/login'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'nis': nis.trim(), 'password': password}),
          )
          .timeout(const Duration(seconds: 20));
      final data = _handle(res) as Map<String, dynamic>;
      final p = await SharedPreferences.getInstance();
      await p.setString(_kToken, data['token']);
      await p.setString(_kNama, data['siswa']['nama']);
      await p.setString(_kNis, data['siswa']['nis']);
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException('Tidak dapat terhubung ke server. Periksa koneksi internet.');
    }
  }

  static Future<Map<String, dynamic>> absen({
    required double latitude,
    required double longitude,
    required double accuracy,
  }) async {
    try {
      final res = await http
          .post(
            Uri.parse('${AppConfig.baseUrl}/api/absen'),
            headers: await _headers(),
            body: jsonEncode({
              'latitude': latitude,
              'longitude': longitude,
              'accuracy': accuracy,
            }),
          )
          .timeout(const Duration(seconds: 20));
      return _handle(res) as Map<String, dynamic>;
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException('Tidak dapat terhubung ke server. Periksa koneksi internet.');
    }
  }

  /// Ambil riwayat dari server dan simpan ke penyimpanan lokal (cache).
  static Future<List<dynamic>> riwayat() async {
    try {
      final res = await http
          .get(Uri.parse('${AppConfig.baseUrl}/api/riwayat'), headers: await _headers())
          .timeout(const Duration(seconds: 20));
      final data = _handle(res) as List<dynamic>;
      final p = await SharedPreferences.getInstance();
      await p.setString(_kRiwayat, jsonEncode(data));
      return data;
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException('Tidak dapat terhubung ke server.');
    }
  }
}
