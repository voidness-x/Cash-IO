import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../dashboard/presentation/dashboard_screen.dart';
import '../../accounts/presentation/accounts_screen.dart';
import '../../envelopes/presentation/envelopes_screen.dart';
import '../../forecast/presentation/forecast_screen.dart';
import '../../settings/presentation/settings_screen.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/cashio_logo.dart';

/// Main application shell featuring a clean, docked 5-tab navigation bar
/// (`Wallets`, `Budgets`, `Home` with centered spinning `VaultOMark`, `Insights`, `Settings`)
/// and slow, silky pop-up screen transitions (zero sliding).
class MainScaffold extends StatefulWidget {
  final VoidCallback? onSwitchProfile;

  const MainScaffold({super.key, this.onSwitchProfile});

  @override
  State<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends State<MainScaffold> {
  /// Index 2 is the center Home tab.
  int _currentIndex = 2;

  Widget _buildScreen(int index) {
    switch (index) {
      case 0:
        return const AccountsScreen();
      case 1:
        return const EnvelopesScreen();
      case 2:
        return DashboardScreen(onSwitchProfile: widget.onSwitchProfile);
      case 3:
        return const ForecastScreen();
      case 4:
        return SettingsScreen(onSwitchProfile: widget.onSwitchProfile);
      default:
        return DashboardScreen(onSwitchProfile: widget.onSwitchProfile);
    }
  }

  void _selectTab(int index) {
    if (_currentIndex != index) {
      HapticFeedback.selectionClick();
      setState(() => _currentIndex = index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final disableAnim = MediaQuery.disableAnimationsOf(context);

    return Scaffold(
      extendBody: false,
      body: AnimatedSwitcher(
        duration: disableAnim ? Duration.zero : const Duration(milliseconds: 360),
        switchInCurve: Curves.easeOutQuart,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) {
          if (disableAnim) return child;
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutQuart,
          );
          final scale = Tween<double>(begin: 0.97, end: 1.0).animate(curved);
          return FadeTransition(
            opacity: curved,
            child: ScaleTransition(scale: scale, child: child),
          );
        },
        child: KeyedSubtree(
          key: ValueKey<int>(_currentIndex),
          child: _buildScreen(_currentIndex),
        ),
      ),
      bottomNavigationBar: Container(
        key: const ValueKey('floating_nav_bar'),
        decoration: BoxDecoration(
          color: tokens.bgSurface,
          border: Border(
            top: BorderSide(color: tokens.borderSubtle, width: 1.0),
          ),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 62,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(
                children: [
                  _buildDockTab(
                    tokens: tokens,
                    key: const ValueKey('nav_tab_wallets'),
                    index: 0,
                    icon: Icons.account_balance_wallet_outlined,
                    activeIcon: Icons.account_balance_wallet_rounded,
                    label: 'Wallets',
                  ),
                  _buildDockTab(
                    tokens: tokens,
                    key: const ValueKey('nav_tab_budgets'),
                    index: 1,
                    icon: Icons.pie_chart_outline_rounded,
                    activeIcon: Icons.pie_chart_rounded,
                    label: 'Budgets',
                  ),
                  _buildCenterHomeTab(tokens: tokens),
                  _buildDockTab(
                    tokens: tokens,
                    key: const ValueKey('nav_tab_forecast'),
                    index: 3,
                    icon: Icons.insights_outlined,
                    activeIcon: Icons.insights_rounded,
                    label: 'Insights',
                  ),
                  _buildDockTab(
                    tokens: tokens,
                    key: const ValueKey('nav_tab_settings'),
                    index: 4,
                    icon: Icons.tune_outlined,
                    activeIcon: Icons.tune_rounded,
                    label: 'Settings',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCenterHomeTab({required CashIOThemeExtension tokens}) {
    final isSelected = _currentIndex == 2;
    return Expanded(
      child: Semantics(
        label: 'Home',
        button: true,
        selected: isSelected,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: const ValueKey('center_dashboard_o_button'),
            borderRadius: BorderRadius.circular(18),
            onTap: () => _selectTab(2),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutQuart,
              margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 4),
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
              decoration: BoxDecoration(
                color: isSelected
                    ? tokens.accentGold.withValues(alpha: 0.14)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(18),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: tokens.accentGold.withValues(alpha: 0.14),
                          blurRadius: 14,
                          spreadRadius: 0,
                        ),
                      ]
                    : null,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedScale(
                    scale: isSelected ? 1.06 : 0.96,
                    duration: const Duration(milliseconds: 280),
                    curve: Curves.easeOutQuart,
                    child: VaultOMark(
                      size: 22,
                      animate: true,
                      color: isSelected ? tokens.accentGold : tokens.textTertiary,
                      accentColor:
                          isSelected ? tokens.accentChampagne : tokens.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'Home',
                      maxLines: 1,
                      style: GoogleFonts.mukta(
                        color: isSelected ? tokens.textPrimary : tokens.textTertiary,
                        fontSize: 10,
                        fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                        letterSpacing: 0.15,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDockTab({
    required CashIOThemeExtension tokens,
    required Key key,
    required int index,
    required IconData icon,
    required IconData activeIcon,
    required String label,
  }) {
    final isSelected = _currentIndex == index;
    return Expanded(
      child: Semantics(
        label: label,
        button: true,
        selected: isSelected,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: key,
            borderRadius: BorderRadius.circular(18),
            onTap: () => _selectTab(index),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutQuart,
              margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 5),
              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 3),
              decoration: BoxDecoration(
                color: isSelected
                    ? tokens.accentGold.withValues(alpha: 0.10)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedScale(
                    scale: isSelected ? 1.06 : 1.0,
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutQuart,
                    child: Icon(
                      isSelected ? activeIcon : icon,
                      color: isSelected ? tokens.accentChampagne : tokens.textTertiary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(height: 2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      style: GoogleFonts.mukta(
                        color: isSelected ? tokens.textPrimary : tokens.textTertiary,
                        fontSize: 10,
                        fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                        letterSpacing: 0.15,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
