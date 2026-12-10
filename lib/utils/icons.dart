import 'package:flutter/material.dart';

/// Icon keys are stored as short strings in the DB so user-created
/// categories and accounts stay portable across app versions.
const Map<String, IconData> kIconMap = {
  'wallet': Icons.account_balance_wallet_outlined,
  'cash': Icons.payments_outlined,
  'bank': Icons.account_balance_outlined,
  'card': Icons.credit_card,
  'savings': Icons.savings_outlined,
  'food': Icons.restaurant_outlined,
  'transport': Icons.directions_bus_outlined,
  'shopping': Icons.shopping_bag_outlined,
  'bills': Icons.receipt_long_outlined,
  'health': Icons.favorite_border,
  'fun': Icons.celebration_outlined,
  'home': Icons.home_outlined,
  'salary': Icons.work_outline,
  'business': Icons.storefront_outlined,
  'gift': Icons.card_giftcard,
  'transfer': Icons.swap_horiz,
  'education': Icons.school_outlined,
  'travel': Icons.flight_outlined,
  'fuel': Icons.local_gas_station_outlined,
  'phone': Icons.smartphone_outlined,
  'coffee': Icons.local_cafe_outlined,
  'gym': Icons.fitness_center,
  'pets': Icons.pets_outlined,
  'category': Icons.label_outline,
};

IconData iconForKey(String key) => kIconMap[key] ?? Icons.label_outline;

List<String> get iconKeys => kIconMap.keys.toList();

Color colorFromHex(String hex) {
  final cleaned = hex.replaceAll('#', '').trim();
  final value = int.tryParse(cleaned, radix: 16) ?? 0x5B8DEF;
  return Color(0xFF000000 | value);
}

String hexFromColor(Color c) {
  final v = c.toARGB32() & 0xFFFFFF;
  return '#${v.toRadixString(16).padLeft(6, '0').toUpperCase()}';
}

const List<String> kCategoryColors = [
  '#F2994A',
  '#2D9CDB',
  '#BB6BD9',
  '#EB5757',
  '#27AE60',
  '#F2C94C',
  '#6FCF97',
  '#56CCF2',
  '#9B51E0',
  '#828282',
];
