import 'package:material_ui/material_ui.dart';

class PresetIconOption {
  final String key;
  final String label;
  final IconData icon;

  const PresetIconOption({
    required this.key,
    required this.label,
    required this.icon,
  });
}

class PresetIcons {
  static const List<PresetIconOption> all = [
    PresetIconOption(key: 'mail', label: '邮箱', icon: Icons.mail_outline_rounded),
    PresetIconOption(key: 'cloud', label: '云服务', icon: Icons.cloud_outlined),
    PresetIconOption(key: 'bank', label: '银行', icon: Icons.account_balance_rounded),
    PresetIconOption(key: 'card', label: '卡片', icon: Icons.credit_card_rounded),
    PresetIconOption(key: 'sim', label: 'SIM卡', icon: Icons.sim_card_outlined),
    PresetIconOption(key: 'phone', label: '电话', icon: Icons.phone_iphone_rounded),
    PresetIconOption(key: 'code', label: '开发', icon: Icons.code_rounded),
    PresetIconOption(key: 'terminal', label: '终端', icon: Icons.terminal_rounded),
    PresetIconOption(key: 'server', label: '服务器', icon: Icons.dns_outlined),
    PresetIconOption(key: 'wallet', label: '钱包', icon: Icons.account_balance_wallet_outlined),
    PresetIconOption(key: 'shield', label: '安全', icon: Icons.shield_outlined),
    PresetIconOption(key: 'key', label: '密钥', icon: Icons.vpn_key_outlined),
    PresetIconOption(key: 'shop', label: '购物', icon: Icons.shopping_bag_outlined),
    PresetIconOption(key: 'music', label: '音乐', icon: Icons.music_note_rounded),
    PresetIconOption(key: 'video', label: '影视', icon: Icons.play_circle_outline_rounded),
    PresetIconOption(key: 'chat', label: '社交', icon: Icons.forum_outlined),
    PresetIconOption(key: 'flight', label: '出行', icon: Icons.flight_takeoff_rounded),
    PresetIconOption(key: 'doc', label: '文档', icon: Icons.description_outlined),
    PresetIconOption(key: 'game', label: '游戏', icon: Icons.sports_esports_outlined),
    PresetIconOption(key: 'ai', label: '智能', icon: Icons.auto_awesome_outlined),
    PresetIconOption(key: 'globe', label: '网站', icon: Icons.language_rounded),
    PresetIconOption(key: 'work', label: '办公', icon: Icons.work_outline_rounded),
    PresetIconOption(key: 'home', label: '家庭', icon: Icons.home_outlined),
    PresetIconOption(key: 'star', label: '常用', icon: Icons.star_outline_rounded),
    PresetIconOption(key: 'heart', label: '喜爱', icon: Icons.favorite_border_rounded),
    PresetIconOption(key: 'cake', label: '甜品', icon: Icons.cake_outlined),
    PresetIconOption(key: 'pets', label: '萌宠', icon: Icons.pets_rounded),
    PresetIconOption(key: 'coffee', label: '奶茶', icon: Icons.local_cafe_outlined),
    PresetIconOption(key: 'flower', label: '花朵', icon: Icons.local_florist_outlined),
    PresetIconOption(key: 'moon', label: '月亮', icon: Icons.nightlight_round),
    PresetIconOption(key: 'sun', label: '晴天', icon: Icons.wb_sunny_outlined),
    PresetIconOption(key: 'smile', label: '心情', icon: Icons.sentiment_satisfied_alt_rounded),
    PresetIconOption(key: 'gift', label: '礼物', icon: Icons.card_giftcard_rounded),
    PresetIconOption(key: 'icecream', label: '雪糕', icon: Icons.icecream_outlined),
    PresetIconOption(key: 'palette', label: '手账', icon: Icons.palette_outlined),
    PresetIconOption(key: 'camera', label: '拍照', icon: Icons.camera_alt_outlined),
    PresetIconOption(key: 'cartoon_cloud', label: '云朵萌宠', icon: Icons.cloud_rounded),
    PresetIconOption(key: 'cartoon_strawberry', label: '草莓萌宠', icon: Icons.favorite_rounded),
    PresetIconOption(key: 'cartoon_kuromi', label: '黑莓萌宠', icon: Icons.auto_awesome_rounded),
    PresetIconOption(key: 'cartoon_pudding', label: '布丁萌宠', icon: Icons.star_rounded),
    PresetIconOption(key: 'cookie', label: '小曲奇', icon: Icons.cookie_outlined),
    PresetIconOption(key: 'crown', label: '小皇冠', icon: Icons.workspace_premium_outlined),
    PresetIconOption(key: 'rainbow', label: '彩虹', icon: Icons.looks_rounded),
    PresetIconOption(key: 'magic', label: '魔法棒', icon: Icons.auto_fix_high_rounded),
  ];

  static PresetIconOption? byKey(String? key) {
    if (key == null || key.isEmpty) return null;
    for (final item in all) {
      if (item.key == key) return item;
    }
    return null;
  }
}
