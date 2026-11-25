import 'package:flutter/foundation.dart';

import '../data/datasources/api_auth_service.dart';
import '../data/datasources/api_client.dart';

class AuthProvider extends ChangeNotifier {
  final ApiClient apiClient;
  late final ApiAuthService _authService;

  AuthUser? _user;
  bool _isLoading = true;
  bool _isBusy = false;
  String? _errorMessage;

  AuthProvider({ApiClient? apiClient}) : apiClient = apiClient ?? ApiClient() {
    _authService = ApiAuthService(this.apiClient);
  }

  AuthUser? get user => _user;
  bool get isAuthenticated => _user != null;
  bool get isLoading => _isLoading;
  bool get isBusy => _isBusy;
  String? get errorMessage => _errorMessage;

  Future<void> initialize() async {
    final token = await apiClient.readToken();
    if (token == null) {
      _isLoading = false;
      notifyListeners();
      return;
    }

    try {
      _user = await _authService.getProfile();
    } on ApiException catch (error) {
      _errorMessage = error.message;
      if (error.statusCode == 401) await apiClient.clearToken();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> login({required String email, required String password}) =>
      _authenticate(() => _authService.login(email: email, password: password));

  Future<bool> register({
    required String displayName,
    required String email,
    required String password,
  }) => _authenticate(
    () => _authService.register(
      displayName: displayName,
      email: email,
      password: password,
    ),
  );

  Future<void> logout() async {
    await apiClient.clearToken();
    _user = null;
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> _authenticate(
    Future<({String token, AuthUser user})> Function() authenticate,
  ) async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final session = await authenticate();
      await apiClient.saveToken(session.token);
      _user = session.user;
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }
}
