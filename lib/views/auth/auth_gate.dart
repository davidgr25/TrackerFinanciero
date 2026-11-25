import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/theme_colors.dart';
import '../../data/datasources/api_finance_repository.dart';
import '../../data/datasources/database_helper.dart';
import '../../providers/auth_provider.dart';
import '../../providers/finance_provider.dart';
import '../main_navigation_screen.dart';
import 'login_screen.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  String? _activeRepositoryIdentity;
  String? _pendingRepositoryIdentity;
  bool _isSwitchingRepository = false;
  bool _localMode = false;

  void _ensureRepository(AuthProvider auth, String identity) {
    if (_activeRepositoryIdentity == identity ||
        _pendingRepositoryIdentity == identity) {
      return;
    }
    _pendingRepositoryIdentity = identity;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || _pendingRepositoryIdentity != identity) return;
      setState(() => _isSwitchingRepository = true);
      final finance = context.read<FinanceProvider>();
      final repository = identity == 'local'
          ? DatabaseHelper.instance
          : ApiFinanceRepository(auth.apiClient);
      await finance.setRepository(repository);
      if (!mounted) return;
      setState(() {
        _activeRepositoryIdentity = identity;
        _pendingRepositoryIdentity = null;
        _isSwitchingRepository = false;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final finance = context.watch<FinanceProvider>();
    final identity = auth.isAuthenticated
        ? 'user:${auth.user!.id}'
        : _localMode
        ? 'local'
        : null;

    if (!auth.isLoading && identity != null) {
      _ensureRepository(auth, identity);
    }

    if (auth.isLoading ||
        _isSwitchingRepository ||
        (identity != null && _activeRepositoryIdentity != identity)) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: CircularProgressIndicator(color: AppColors.mint)),
      );
    }

    if (auth.isAuthenticated || _localMode) {
      if (finance.loadError != null) {
        return Scaffold(
          backgroundColor: AppColors.background,
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.cloud_off_outlined,
                    color: AppColors.warning,
                    size: 40,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'No se pudieron cargar tus datos. Verifica la conexión '
                    'del almacenamiento seleccionado.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: finance.loadAllData,
                    child: const Text('Reintentar'),
                  ),
                  if (auth.isAuthenticated) ...[
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: auth.logout,
                      child: const Text('Cerrar sesión'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      }
      return MainNavigationScreen(
        onRequestLogin: () => setState(() => _localMode = false),
      );
    }

    return LoginScreen(
      onContinueLocally: () {
        setState(() => _localMode = true);
        _ensureRepository(auth, 'local');
      },
    );
  }
}
