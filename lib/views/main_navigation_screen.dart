import 'package:flutter/material.dart';
import '../core/theme/theme_colors.dart';
import 'profile/profile_screen.dart';
import 'home/home_screen.dart';
import 'statistics/statistics_screen.dart';
import 'budgets/budgets_screen.dart';
import 'transaction/add_transaction_sheet.dart';

class MainNavigationScreen extends StatefulWidget {
  final VoidCallback? onRequestLogin;

  const MainNavigationScreen({super.key, this.onRequestLogin});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;

  void _showAddTransactionModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => const AddTransactionSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      HomeScreen(onOpenBudgets: () => setState(() => _currentIndex = 2)),
      const StatisticsScreen(),
      const BudgetsScreen(),
      ProfileScreen(onRequestLogin: widget.onRequestLogin),
    ];
    return Scaffold(
      body: screens[_currentIndex],
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: _currentIndex == 3
          ? null
          : FloatingActionButton(
              onPressed: _showAddTransactionModal,
              backgroundColor: AppColors.mint,
              shape: const CircleBorder(),
              child: const Icon(
                Icons.add,
                color: AppColors.textOnMint,
                size: 30,
              ),
            ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        backgroundColor: AppColors.bottomNav,
        selectedItemColor: AppColors.mint,
        unselectedItemColor: AppColors.textSecondary,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            label: 'Inicio',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart_outlined),
            label: 'Estadísticas',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.access_time),
            label: 'Presupuestos',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }
}
