import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config.dart';

class ApiException implements Exception {
  final int statusCode;
  final String message;
  ApiException(this.statusCode, this.message);
  @override
  String toString() => message;
}

/// Thin HTTP wrapper: adds the JWT header and turns error responses into ApiException.
class ApiClient {
  String? token;
  final http.Client _http = http.Client();

  Uri _uri(String path) => Uri.parse('${AppConfig.baseUrl}$path');

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  Future<dynamic> get(String path) async => _handle(await _send(() => _http.get(_uri(path), headers: _headers)));

  Future<dynamic> post(String path, Map<String, dynamic> body) async =>
      _handle(await _send(() => _http.post(_uri(path), headers: _headers, body: jsonEncode(body))));

  Future<dynamic> put(String path, Map<String, dynamic> body) async =>
      _handle(await _send(() => _http.put(_uri(path), headers: _headers, body: jsonEncode(body))));

  Future<http.Response> _send(Future<http.Response> Function() call) async {
    try {
      return await call().timeout(const Duration(seconds: 15));
    } catch (_) {
      throw ApiException(0, 'Tidak bisa terhubung ke server. Pastikan API sedang berjalan.');
    }
  }

  dynamic _handle(http.Response r) {
    if (r.statusCode >= 200 && r.statusCode < 300) {
      return r.body.isEmpty ? null : jsonDecode(r.body);
    }
    var msg = 'Permintaan gagal (${r.statusCode}).';
    try {
      final b = jsonDecode(r.body);
      if (b is Map) {
        if (b['message'] != null) {
          msg = b['message'].toString();
        } else if (b['errors'] is Map) {
          msg = (b['errors'] as Map).values.expand((v) => v is List ? v : [v]).join('\n');
        }
      }
    } catch (_) {}
    if (r.statusCode == 401 && !msg.contains('email')) msg = 'Sesi habis atau tidak diizinkan. Silakan masuk lagi.';
    throw ApiException(r.statusCode, msg);
  }
}
