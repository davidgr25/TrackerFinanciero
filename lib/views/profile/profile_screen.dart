import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/theme_colors.dart';
import '../../providers/auth_provider.dart';
import '../../providers/finance_provider.dart';

class ProfileScreen extends StatelessWidget {
  final VoidCallback? onRequestLogin;

  const ProfileScreen({super.key, this.onRequestLogin});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final finance = context.watch<FinanceProvider>();
    final user = auth.user;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: const Text(
          'Mi perfil',
          style: TextStyle(color: AppColors.textPrimary),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF134E3F), AppColors.surface],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 38,
                  backgroundColor: AppColors.mintBackground,
                  child: Text(
                    user?.displayName.isNotEmpty == true
                        ? user!.displayName[0].toUpperCase()
                        : '?',
                    style: const TextStyle(
                      color: AppColors.mint,
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  user?.displayName ?? 'Modo local',
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  user?.email ?? 'Tus datos se guardan en este dispositivo',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 14),
                _ModeBadge(isCloud: user != null),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: _InfoCard(
                  icon: Icons.receipt_long_outlined,
                  label: 'Movimientos',
                  value: '${finance.transactions.length}',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _InfoCard(
                  icon: Icons.savings_outlined,
                  label: 'Presupuestos',
                  value: '${finance.budgets.length}',
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          if (user == null)
            _ProfileAction(
              icon: Icons.cloud_sync_outlined,
              title: 'Iniciar sesión y sincronizar',
              subtitle: 'Conecta tu cuenta para guardar datos en PostgreSQL.',
              onTap: onRequestLogin,
            )
          else
            _ProfileAction(
              icon: Icons.logout,
              title: 'Cerrar sesión',
              subtitle: 'Se eliminará el token guardado en este dispositivo.',
              onTap: () => _confirmLogout(context),
            ),
          const SizedBox(height: 20),
          const Text(
            'Los datos locales existentes permanecen en SQLite. No se copian '
            'automáticamente a tu cuenta en la nube.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text(
          '¿Cerrar sesión?',
          style: TextStyle(color: AppColors.textPrimary),
        ),
        content: const Text(
          'Tus datos seguirán guardados en la cuenta.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await context.read<AuthProvider>().logout();
    }
  }
}

class _ModeBadge extends StatelessWidget {
  final bool isCloud;

  const _ModeBadge({required this.isCloud});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    decoration: BoxDecoration(
      color: isCloud ? AppColors.mintBackground : AppColors.surfaceHigh,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      isCloud ? 'Cuenta sincronizada' : 'Solo este dispositivo',
      style: TextStyle(
        color: isCloud ? AppColors.mint : AppColors.textSecondary,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppColors.mint),
        const SizedBox(height: 12),
        Text(
          value,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(label, style: const TextStyle(color: AppColors.textSecondary)),
      ],
    ),
  );
}

class _ProfileAction extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  const _ProfileAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => ListTile(
    onTap: onTap,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: const BorderSide(color: AppColors.border),
    ),
    tileColor: AppColors.surface,
    leading: Icon(icon, color: AppColors.mint),
    title: Text(title, style: const TextStyle(color: AppColors.textPrimary)),
    subtitle: Text(
      subtitle,
      style: const TextStyle(color: AppColors.textSecondary),
    ),
    trailing: const Icon(Icons.chevron_right, color: AppColors.textSecondary),
  );
}
