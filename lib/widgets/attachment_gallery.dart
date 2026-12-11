import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../core/models/vault_item.dart';
import '../core/state/vault_controller.dart';

class EncryptedAttachmentThumb extends StatefulWidget {
  final VaultController controller;
  final AssetAttachment attachment;
  final double size;
  final bool masked;
  final VoidCallback? onDelete;

  const EncryptedAttachmentThumb({
    super.key,
    required this.controller,
    required this.attachment,
    this.size = 92,
    this.masked = false,
    this.onDelete,
  });

  @override
  State<EncryptedAttachmentThumb> createState() =>
      _EncryptedAttachmentThumbState();
}

class _EncryptedAttachmentThumbState extends State<EncryptedAttachmentThumb> {
  late Future<Uint8List?> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.controller.loadAttachmentBytes(widget.attachment.id);
  }

  @override
  void didUpdateWidget(covariant EncryptedAttachmentThumb oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.attachment.id != widget.attachment.id) {
      _future = widget.controller.loadAttachmentBytes(widget.attachment.id);
    }
  }

  void _openPreview(Uint8List bytes) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            InteractiveViewer(
              minScale: 0.5,
              maxScale: 4.0,
              child: Center(
                child: Image.memory(bytes, fit: BoxFit.contain),
              ),
            ),
            Positioned(
              top: 10,
              right: 10,
              child: IconButton.filled(
                style: IconButton.styleFrom(
                  backgroundColor: Colors.black54,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => Navigator.of(ctx).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ),
            Positioned(
              left: 14,
              bottom: 14,
              right: 14,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  widget.attachment.fileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 12.5),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return FutureBuilder<Uint8List?>(
      future: _future,
      builder: (context, snapshot) {
        final bytes = snapshot.data;
        return Stack(
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: (bytes != null && !widget.masked)
                  ? () => _openPreview(bytes)
                  : null,
              child: Container(
                width: widget.size,
                height: widget.size,
                decoration: ShapeDecoration(
                  color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
                  shape: RoundedSuperellipseBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(color: scheme.outline),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: widget.masked
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.visibility_off_outlined,
                            size: 24,
                            color: scheme.onSurfaceVariant,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '已遮罩',
                            style: TextStyle(
                              fontSize: 11,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      )
                    : (bytes != null
                        ? Image.memory(
                            bytes,
                            fit: BoxFit.cover,
                            width: widget.size,
                            height: widget.size,
                          )
                        : Center(
                            child: snapshot.connectionState ==
                                    ConnectionState.waiting
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2),
                                  )
                                : Icon(
                                    Icons.broken_image_outlined,
                                    color: scheme.onSurfaceVariant,
                                  ),
                          )),
              ),
            ),
            if (widget.onDelete != null)
              Positioned(
                top: 4,
                right: 4,
                child: GestureDetector(
                  onTap: widget.onDelete,
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: const BoxDecoration(
                      color: Colors.black54,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.close_rounded,
                      size: 15,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
