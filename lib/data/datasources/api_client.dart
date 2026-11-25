import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  final int? statusCode;
  final String message;

  const ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class ApiClient {
  static const _tokenKey = 'finance_access_token';
  static const defaultBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:5216',
  );

  final http.Client _httpClient;
  final FlutterSecureStorage _storage;
  final String baseUrl;

  ApiClient({
    http.Client? httpClient,
    FlutterSecureStorage? storage,
    String? baseUrl,
  }) : _httpClient = httpClient ?? http.Client(),
       _storage = storage ?? const FlutterSecureStorage(),
       baseUrl = (baseUrl ?? defaultBaseUrl).replaceFirst(RegExp(r'/$'), '');

  Future<String?> readToken() => _storage.read(key: _tokenKey);

  Future<void> saveToken(String token) =>
      _storage.write(key: _tokenKey, value: token);

  Future<void> clearToken() => _storage.delete(key: _tokenKey);

  Future<Object?> get(String path) => _send('GET', path);

  Future<Object?> post(String path, Map<String, Object?> body) =>
      _send('POST', path, body: body, authenticated: false);

  Future<Object?> postAuthenticated(String path, Map<String, Object?> body) =>
      _send('POST', path, body: body);

  Future<Object?> put(String path, Map<String, Object?> body) =>
      _send('PUT', path, body: body);

  Future<void> delete(String path) async {
    await _send('DELETE', path);
  }

  Future<Object?> _send(
    String method,
    String path, {
    Map<String, Object?>? body,
    bool authenticated = true,
  }) async {
    final headers = <String, String>{'Accept': 'application/json'};
    if (body != null) headers['Content-Type'] = 'application/json';
    if (authenticated) {
      final token = await readToken();
      if (token != null) headers['Authorization'] = 'Bearer $token';
    }

    final uri = Uri.parse('$baseUrl$path');
    final http.Response response;
    try {
      response = await _httpClient
          .send(
            http.Request(method, uri)
              ..headers.addAll(headers)
              ..body = body == null ? '' : jsonEncode(body),
          )
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 20));
    } on http.ClientException {
      throw const ApiException(
        'No se pudo conectar con la API local. Verifica que esté ejecutándose.',
      );
    } on TimeoutException {
      throw const ApiException('La API tardó demasiado en responder.');
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        _errorMessage(response, path),
        statusCode: response.statusCode,
      );
    }
    if (response.bodyBytes.isEmpty) return null;
    return jsonDecode(utf8.decode(response.bodyBytes));
  }

  String _errorMessage(http.Response response, String path) {
    try {
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      if (body is Map<String, dynamic>) {
        if (response.statusCode == 401) {
          return path == '/api/auth/login'
              ? 'Correo o contraseña incorrectos.'
              : 'Tu sesión expiró. Inicia sesión de nuevo.';
        }
        final detail = body['detail'] ?? body['title'];
        if (detail is String && detail.isNotEmpty) {
          if (response.statusCode == 409) {
            return 'Ya existe una cuenta o registro con esos datos.';
          }
          return detail;
        }
      }
    } on FormatException {
      // Use a safe fallback when the response is not JSON.
    }
    return switch (response.statusCode) {
      400 => 'Revisa los datos ingresados.',
      401 =>
        path == '/api/auth/login'
            ? 'Correo o contraseña incorrectos.'
            : 'Tu sesión expiró. Inicia sesión de nuevo.',
      403 => 'No tienes permiso para realizar esta acción.',
      404 => 'No se encontró el recurso solicitado.',
      409 => 'Ya existe un registro con esos datos.',
      _ => 'La API respondió con un error (${response.statusCode}).',
    };
  }
}
