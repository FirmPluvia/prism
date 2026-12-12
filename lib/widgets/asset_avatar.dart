import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../core/constants/preset_icons.dart';
import '../core/models/asset_category.dart';
import '../core/models/vault_item.dart';
import '../core/storage/vault_storage.dart';
import 'cartoon_theme_decor.dart';

class AssetAvatar extends StatelessWidget {
  static final Map<String, Uint8List> _decodedCache = <String, Uint8List>{};

  final AssetCategory category;
  final String? customIconBase64;
  final String? presetIconKey;
  final int? presetIconColorValue;
  final double size;
  final double borderRadius;

  AssetAvatar({
    super.key,
    required VaultItem item,
    this.size = 40,
    this.borderRadius = 12,
  })  : category = item.category,
        customIconBase64 = item.customIconBase64,
        presetIconKey = item.presetIconKey,
        presetIconColorValue = item.presetIconColorValue;

  const AssetAvatar.raw({
    super.key,
    required this.category,
    this.customIconBase64,
    this.presetIconKey,
    this.presetIconColorValue,
    this.size = 40,
    this.borderRadius = 12,
  });

  Uint8List? _decode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    final cached = _decodedCache[raw];
    if (cached != null) return cached;
    try {
      final bytes = base64Decode(raw);
      if (_decodedCache.length > 150) {
        _decodedCache.clear();
      }
      _decodedCache[raw] = bytes;
      return bytes;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _decode(customIconBase64);
    final scheme = Theme.of(context).colorScheme;

    if (bytes != null && bytes.isNotEmpty) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(borderRadius),
          border: Border.all(
            color: scheme.outline.withValues(alpha: 0.9),
            width: 1,
          ),
          color: Colors.white,
        ),
        clipBehavior: Clip.antiAlias,
        child: Image.memory(
          bytes,
          width: size,
          height: size,
          fit: BoxFit.cover,
          gaplessPlayback: true,
        ),
      );
    }

    final cartoonMascot = switch (presetIconKey) {
      'cartoon_cloud' => ThemePresetPreference.cinnamoroll,
      'cartoon_strawberry' => ThemePresetPreference.strawberrySouffle,
      'cartoon_kuromi' => ThemePresetPreference.blackberryKuromi,
      'cartoon_pudding' => ThemePresetPreference.caramelPudding,
      _ => null,
    };
    if (cartoonMascot != null) {
      return CartoonMascotBadge(preset: cartoonMascot, size: size);
    }

    final preset = PresetIcons.byKey(presetIconKey);
    final iconTint = presetIconColorValue != null
        ? Color(presetIconColorValue!)
        : category.accentColor;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: iconTint.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      child: Icon(
        preset?.icon ?? category.icon,
        color: iconTint,
        size: size * 0.52,
      ),
    );
  }
}
