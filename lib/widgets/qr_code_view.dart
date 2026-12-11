import 'package:material_ui/material_ui.dart';
import 'package:qr/qr.dart';

import '../core/utils/clipboard_helper.dart';

class PrismQrCodeView extends StatelessWidget {
  final String data;
  final double size;

  const PrismQrCodeView({
    super.key,
    required this.data,
    this.size = 200,
  });

  @override
  Widget build(BuildContext context) {
    final qrCode = QrCode.fromData(
      data: data,
      errorCorrectLevel: QrErrorCorrectLevel.M,
    );
    final qrImage = QrImage(qrCode);

    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: CustomPaint(
        painter: _QrPainter(qrImage),
      ),
    );
  }
}

class _QrPainter extends CustomPainter {
  final QrImage qrImage;

  const _QrPainter(this.qrImage);

  @override
  void paint(Canvas canvas, Size size) {
    final count = qrImage.moduleCount;
    final moduleSize = size.width / count;
    final paint = Paint()
      ..color = const Color(0xFF0B0E14)
      ..style = PaintingStyle.fill;

    for (var row = 0; row < count; row++) {
      for (var col = 0; col < count; col++) {
        if (qrImage.isDark(row, col)) {
          canvas.drawRect(
            Rect.fromLTWH(
              col * moduleSize,
              row * moduleSize,
              moduleSize + 0.3,
              moduleSize + 0.3,
            ),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _QrPainter oldDelegate) =>
      oldDelegate.qrImage != qrImage;
}

Future<void> showEsimLpaQrDialog(
  BuildContext context, {
  required String title,
  required String lpaString,
}) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('$title · eSIM 二维码'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              '可使用支持 eSIM 的手机在「添加 eSIM -> 扫描二维码」中直接扫码安装。',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 16),
            PrismQrCodeView(data: lpaString, size: 220),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Theme.of(ctx).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(10),
              ),
              child: SelectableText(
                lpaString,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 11.5,
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton.icon(
          onPressed: () {
            ClipboardHelper.copyText(
              ctx,
              label: 'LPA 激活串',
              value: lpaString,
              isSensitive: true,
            );
          },
          icon: const Icon(Icons.copy_rounded, size: 18),
          label: const Text('复制 LPA'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('关闭'),
        ),
      ],
    ),
  );
}
