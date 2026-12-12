import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class QrDecodeService {
  static const MethodChannel _channel =
      MethodChannel('starx.app.prism/qr_scanner');

  const QrDecodeService();

  static const QrDecodeService instance = QrDecodeService();

  bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<String?> decodeImageBytes(Uint8List bytes) async {
    if (!isSupported || bytes.isEmpty) return null;
    try {
      final result = await _channel.invokeMethod<String>(
        'decodeQrBytes',
        <String, dynamic>{'bytes': bytes},
      );
      final trimmed = result?.trim();
      return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
    } catch (_) {
      return null;
    }
  }

  Future<String?> captureAndDecodeQr() async {
    if (!isSupported) return null;
    try {
      final result = await _channel.invokeMethod<String>('captureQr');
      final trimmed = result?.trim();
      return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
    } catch (_) {
      return null;
    }
  }

  Future<String?> pickImageAndDecodeQr() async {
    if (!isSupported) return null;
    final picked = await FilePicker.pickFile(
      dialogTitle: '选择包含二维码的图片',
      type: FileType.image,
    );
    if (picked == null) return null;
    final bytes = await picked.readAsBytes();
    if (bytes.isEmpty) return null;
    return decodeImageBytes(bytes);
  }
}
