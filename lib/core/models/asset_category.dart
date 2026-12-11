import 'package:material_ui/material_ui.dart';

enum AssetCategory {
  account(
    id: 'account',
    label: '账号与密码',
    shortLabel: '账号',
    icon: Icons.key_rounded,
    accentColor: Color(0xFF6366F1),
  ),
  bankCard(
    id: 'bankCard',
    label: '银行卡',
    shortLabel: '银行卡',
    icon: Icons.credit_card_rounded,
    accentColor: Color(0xFFF59E0B),
  ),
  esim(
    id: 'esim',
    label: '虚拟 eSIM',
    shortLabel: 'eSIM',
    icon: Icons.sim_card_rounded,
    accentColor: Color(0xFF22D3EE),
  ),
  appIdentity(
    id: 'appIdentity',
    label: '应用与服务',
    shortLabel: '应用',
    icon: Icons.apps_rounded,
    accentColor: Color(0xFF10B981),
  ),
  developerKey(
    id: 'developerKey',
    label: '开发密钥与配置',
    shortLabel: '开发密钥',
    icon: Icons.terminal_rounded,
    accentColor: Color(0xFF7C3AED),
  ),
  identityDoc(
    id: 'identityDoc',
    label: '证件与卡证',
    shortLabel: '证件',
    icon: Icons.badge_outlined,
    accentColor: Color(0xFF0EA5E9),
  ),
  certificate(
    id: 'certificate',
    label: '证书与资质',
    shortLabel: '证书',
    icon: Icons.workspace_premium_outlined,
    accentColor: Color(0xFFF97316),
  ),
  custom(
    id: 'custom',
    label: '自定义资产',
    shortLabel: '自定义',
    icon: Icons.inventory_2_rounded,
    accentColor: Color(0xFFF472B6),
  );

  final String id;
  final String label;
  final String shortLabel;
  final IconData icon;
  final Color accentColor;

  const AssetCategory({
    required this.id,
    required this.label,
    required this.shortLabel,
    required this.icon,
    required this.accentColor,
  });

  static AssetCategory fromId(String? id) {
    for (final value in values) {
      if (value.id == id) return value;
    }
    return AssetCategory.custom;
  }
}
