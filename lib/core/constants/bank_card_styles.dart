import 'package:material_ui/material_ui.dart';

import '../models/vault_item.dart';

class BankCardStylePreset {
  final String key;
  final String label;
  final String badge;
  final List<Color> colors;
  final Color accentColor;

  const BankCardStylePreset({
    required this.key,
    required this.label,
    required this.badge,
    required this.colors,
    required this.accentColor,
  });
}

class BankCardStyles {
  static const BankCardStylePreset defaultDark = BankCardStylePreset(
    key: 'default',
    label: '默认深曜石',
    badge: '',
    colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
    accentColor: Color(0xFF38BDF8),
  );

  static const List<BankCardStylePreset> presets = [
    BankCardStylePreset(
      key: 'cmb_classic',
      label: '招商银行 · 一卡通',
      badge: 'CMB 银联',
      colors: [Color(0xFFC81E2B), Color(0xFF7A0E18)],
      accentColor: Color(0xFFFDE68A),
    ),
    BankCardStylePreset(
      key: 'cmb_sunflower',
      label: '招商银行 · 金葵花',
      badge: '金葵花 VIP',
      colors: [Color(0xFFC89B3C), Color(0xFF6B4812)],
      accentColor: Color(0xFFFEF3C7),
    ),
    BankCardStylePreset(
      key: 'bocom_pacific',
      label: '交通银行 · 太平洋卡',
      badge: 'BoCom 银联',
      colors: [Color(0xFF0E4D92), Color(0xFF0A2458)],
      accentColor: Color(0xFFBAE6FD),
    ),
    BankCardStylePreset(
      key: 'psbc_green',
      label: '邮储银行 · 绿卡通',
      badge: 'PSBC 银联',
      colors: [Color(0xFF047857), Color(0xFF064E3B)],
      accentColor: Color(0xFFA7F3D0),
    ),
    BankCardStylePreset(
      key: 'ccb_dragon',
      label: '建设银行 · 龙卡',
      badge: 'CCB 银联',
      colors: [Color(0xFF1D4ED8), Color(0xFF0F296B)],
      accentColor: Color(0xFFBFDBFE),
    ),
    BankCardStylePreset(
      key: 'abc_golden',
      label: '农业银行 · 金穗卡',
      badge: 'ABC 银联',
      colors: [Color(0xFF0F766E), Color(0xFF134E4A)],
      accentColor: Color(0xFFFDE68A),
    ),
    BankCardStylePreset(
      key: 'icbc_peony',
      label: '工商银行 · 牡丹卡',
      badge: 'ICBC 银联',
      colors: [Color(0xFFB91C1C), Color(0xFF450A0A)],
      accentColor: Color(0xFFFCA5A5),
    ),
    BankCardStylePreset(
      key: 'boc_greatwall',
      label: '中国银行 · 长城卡',
      badge: 'BOC 银联',
      colors: [Color(0xFF9F1239), Color(0xFF3B0718)],
      accentColor: Color(0xFFFBCFE8),
    ),
  ];

  static const List<int> customColorChoices = [
    0xFF2563EB,
    0xFFB91C1C,
    0xFF047857,
    0xFF0E4D92,
    0xFFC89B3C,
    0xFF7C3AED,
    0xFFDB2777,
    0xFF0F172A,
  ];

  static BankCardStylePreset? byKey(String key) {
    if (key.isEmpty) return null;
    for (final p in presets) {
      if (p.key == key) return p;
    }
    return null;
  }

  static BankCardStylePreset resolve(BankCardDetails card) {
    if (card.cardStyleKey == 'custom_color' &&
        card.customCardColorValue != null) {
      final primary = Color(card.customCardColorValue!);
      final secondary = card.customCardSecondaryColorValue != null
          ? Color(card.customCardSecondaryColorValue!)
          : Color.lerp(primary, Colors.black, 0.42)!;
      return BankCardStylePreset(
        key: 'custom_color',
        label: '自定义配色',
        badge: card.network.isEmpty ? 'CUSTOM' : card.network,
        colors: [primary, secondary],
        accentColor: Colors.white,
      );
    }

    final explicit = byKey(card.cardStyleKey);
    if (explicit != null) return explicit;

    final bank = card.bankName.toLowerCase();
    if (bank.contains('金葵花')) return byKey('cmb_sunflower')!;
    if (bank.contains('招商') || bank.contains('招行') || bank.contains('cmb')) {
      return byKey('cmb_classic')!;
    }
    if (bank.contains('交通') || bank.contains('交行') || bank.contains('太平洋')) {
      return byKey('bocom_pacific')!;
    }
    if (bank.contains('邮政') || bank.contains('邮储') || bank.contains('绿卡')) {
      return byKey('psbc_green')!;
    }
    if (bank.contains('建设') || bank.contains('建行') || bank.contains('龙卡')) {
      return byKey('ccb_dragon')!;
    }
    if (bank.contains('农业') || bank.contains('农行') || bank.contains('金穗')) {
      return byKey('abc_golden')!;
    }
    if (bank.contains('工商') || bank.contains('工行') || bank.contains('牡丹')) {
      return byKey('icbc_peony')!;
    }
    if (bank.contains('中国银行') || bank.contains('中行') || bank.contains('长城')) {
      return byKey('boc_greatwall')!;
    }
    return defaultDark;
  }
}
