import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

class ClipboardHelper {
  static Timer? _clearTimer;
  static String? _lastSensitiveCopied;

  static Future<void> copyText(
    BuildContext context, {
    required String label,
    required String value,
    bool isSensitive = false,
    bool autoClear = true,
    Duration clearAfter = const Duration(seconds: 30),
  }) async {
    if (value.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: value));

    _clearTimer?.cancel();
    if (isSensitive && autoClear) {
      _lastSensitiveCopied = value;
      _clearTimer = Timer(clearAfter, () async {
        try {
          final current = await Clipboard.getData(Clipboard.kTextPlain);
          if (current?.text == _lastSensitiveCopied) {
            await Clipboard.setData(const ClipboardData(text: ''));
          }
        } catch (_) {
          // Ignore platform clipboard restrictions in background.
        }
      });
    } else {
      _lastSensitiveCopied = null;
    }

    if (!context.mounted) return;
    final suffix = (isSensitive && autoClear) ? '（30秒后自动清空）' : '';
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('已复制$label$suffix'),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  static void disposeTimer() {
    _clearTimer?.cancel();
    _clearTimer = null;
    _lastSensitiveCopied = null;
  }
}
