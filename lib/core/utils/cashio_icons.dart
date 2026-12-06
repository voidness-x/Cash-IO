import 'package:flutter/material.dart';

/// Tree-shake-safe registry of Material Icons used across Wallets, Monthly Budgets,
/// Recurring Schedules, and Wish-List Savings Goals so SQLite `icon_code` restores
/// exact icons cleanly across restarts without dynamic `IconData(...)` construction.
class CashIOIcons {
  CashIOIcons._();

  static const List<IconData> walletIcons = [
    Icons.account_balance_wallet_outlined,
    Icons.account_balance_outlined,
    Icons.credit_card_outlined,
    Icons.savings_outlined,
    Icons.attach_money_rounded,
    Icons.shopping_bag_outlined,
    Icons.directions_car_outlined,
    Icons.home_outlined,
    Icons.payments_outlined,
    Icons.business_center_outlined,
  ];

  static const List<IconData> budgetIcons = [
    Icons.folder_outlined,
    Icons.shopping_cart_outlined,
    Icons.restaurant_outlined,
    Icons.directions_bus_outlined,
    Icons.bolt_outlined,
    Icons.home_outlined,
    Icons.local_hospital_outlined,
    Icons.movie_outlined,
    Icons.shopping_bag_outlined,
    Icons.laptop_mac_rounded,
    Icons.school_outlined,
    Icons.fitness_center_outlined,
  ];

  static const List<IconData> wishListIcons = [
    Icons.savings_outlined,
    Icons.laptop_mac_rounded,
    Icons.smartphone_rounded,
    Icons.headphones_rounded,
    Icons.directions_car_outlined,
    Icons.flight_takeoff_outlined,
    Icons.card_giftcard_rounded,
    Icons.sports_esports_outlined,
    Icons.home_outlined,
    Icons.shield_outlined,
    Icons.school_outlined,
    Icons.favorite_outline,
    Icons.watch_outlined,
    Icons.camera_alt_outlined,
  ];

  static const List<IconData> recurringIcons = [
    Icons.repeat_rounded,
    Icons.receipt_long,
    Icons.work_outline_rounded,
    Icons.payments_outlined,
    Icons.subscriptions_outlined,
    Icons.wifi_rounded,
    Icons.home_outlined,
    Icons.fitness_center_outlined,
    Icons.trending_up_rounded,
    Icons.account_balance_outlined,
  ];

  static final Map<int, IconData> _byCodePoint = <int, IconData>{
    for (final icon in [
      ...walletIcons,
      ...budgetIcons,
      ...wishListIcons,
      ...recurringIcons,
      Icons.military_tech_outlined,
      Icons.local_grocery_store_outlined,
      Icons.receipt_long_outlined,
      Icons.swap_horiz_rounded,
      Icons.category_outlined,
    ])
      icon.codePoint: icon,
  };

  static IconData fromCodePoint(
    int? codePoint, {
    IconData fallback = Icons.account_balance_wallet_outlined,
  }) {
    if (codePoint == null) return fallback;
    return _byCodePoint[codePoint] ?? fallback;
  }
}
