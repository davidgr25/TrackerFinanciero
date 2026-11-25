import 'api_client.dart';

class AuthUser {
  final String id;
  final String email;
  final String displayName;

  const AuthUser({
    required this.id,
    required this.email,
    required this.displayName,
  });

  factory AuthUser.fromJson(Map<String, dynamic> json) => AuthUser(
    id: json['id'] as String,
    email: json['email'] as String,
    displayName: json['displayName'] as String,
  );
}

class ApiAuthService {
  final ApiClient _client;

  const ApiAuthService(this._client);

  Future<({String token, AuthUser user})> register({
    required String displayName,
    required String email,
    required String password,
  }) async {
    final response = await _client.post('/api/auth/register', {
      'displayName': displayName,
      'email': email,
      'password': password,
    });
    return _parseAuthResponse(response);
  }

  Future<({String token, AuthUser user})> login({
    required String email,
    required String password,
  }) async {
    final response = await _client.post('/api/auth/login', {
      'email': email,
      'password': password,
    });
    return _parseAuthResponse(response);
  }

  Future<AuthUser> getProfile() async {
    final response = await _client.get('/api/auth/me');
    if (response is! Map<String, dynamic>) {
      throw const ApiException('La API devolvió un perfil no válido.');
    }
    return AuthUser.fromJson(response);
  }

  ({String token, AuthUser user}) _parseAuthResponse(Object? response) {
    if (response is! Map<String, dynamic> ||
        response['accessToken'] is! String ||
        response['user'] is! Map<String, dynamic>) {
      throw const ApiException(
        'La API devolvió una respuesta de acceso no válida.',
      );
    }
    return (
      token: response['accessToken'] as String,
      user: AuthUser.fromJson(response['user'] as Map<String, dynamic>),
    );
  }
}
