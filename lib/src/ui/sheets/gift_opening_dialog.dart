import 'package:flutter/material.dart';

import '../../data/catalog_data.dart';
import '../../models/gift_mountain_models.dart';
import '../../state/app_controller.dart';
import '../../three_d/gift_mountain_3d_scene.dart';
import '../festive_theme.dart';

/// Interactive 3D Gift Opening Animation & Holiday Message Reveal (Section 9.5).
class GiftOpeningDialog extends StatefulWidget {
  const GiftOpeningDialog({
    super.key,
    required this.controller,
    required this.gift,
  });

  final GiftMountainController controller;
  final GiftItem gift;

  @override
  State<GiftOpeningDialog> createState() => _GiftOpeningDialogState();
}

class _GiftOpeningDialogState extends State<GiftOpeningDialog>
    with SingleTickerProviderStateMixin {
  late bool _unwrapped;
  late final AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    // Unopened gifts play the unwrap ceremony first; already opened gifts reveal right away
    _unwrapped = widget.gift.isOpened && widget.controller.isOwnerOfActiveMountain;
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  Future<void> _unwrapNow() async {
    await widget.controller.openGift(widget.gift);
    if (mounted) {
      setState(() => _unwrapped = true);
    }
  }

  Future<void> _promptReport() async {
    final mtn = widget.controller.activeMountain;
    if (mtn == null) return;
    final reasonCtrl =
        TextEditingController(text: 'Inappropriate or spam message');
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Report Gift Message'),
        content: TextField(
          controller: reasonCtrl,
          decoration: const InputDecoration(labelText: 'Reason for reporting'),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Submit Report'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await widget.controller.repository.reportGift(
        mountain: mtn,
        gift: widget.gift,
        reason: reasonCtrl.text,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Gift reported to platform moderators.'),
          ),
        );
        Navigator.of(context).pop();
      }
    }
    reasonCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gift = widget.gift;
    final asset = GiftMountainCatalog.giftById(gift.giftType);
    final isOwner = widget.controller.isOwnerOfActiveMountain;

    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Chip(
                    label: Text('${asset.previewEmoji} ${gift.messageCategory}'),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Close gift view',
                    onPressed: () {
                      widget.controller.setHighlightedGift(null);
                      Navigator.of(context).pop();
                    },
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              ScaleTransition(
                scale: Tween<double>(begin: 0.96, end: 1.05).animate(
                  CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
                ),
                child: GlbSingleAssetPreview(
                  glbLoader: widget.controller.glbLoader,
                  assetPath: gift.giftAssetPath,
                  title: asset.name,
                  tintColor: colorFromHex(gift.accentColorHex),
                  height: 170,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'From ${gift.displaySender}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: FestiveTheme.starlightGold,
                ),
              ),
              const SizedBox(height: 12),
              if (!isOwner) ...<Widget>[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: FestiveTheme.midnightBg,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Column(
                    children: <Widget>[
                      const Icon(
                        Icons.lock_clock_rounded,
                        color: FestiveTheme.starlightGold,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Wrapped exclusively for ${widget.controller.activeMountain?.ownerDisplayName ?? "the Mountain Owner"}!',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Only the Gift Mountain owner can unwrap and read personal messages inside received presents.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: FestiveTheme.frostMuted,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ] else if (!_unwrapped) ...<Widget>[
                const Text(
                  'A festive 3D gift is waiting to be unwrapped!',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: FestiveTheme.frostMuted),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _unwrapNow,
                  icon: const Icon(Icons.auto_awesome_rounded),
                  label: const Text('Unwrap Gift & Reveal Message'),
                ),
              ] else ...<Widget>[
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: <Color>[Color(0xFF1E293B), Color(0xFF172554)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: FestiveTheme.starlightGold.withValues(alpha: 0.55),
                    ),
                  ),
                  child: Text(
                    gift.message.isEmpty
                        ? '(Sent with warm silent Christmas wishes!)'
                        : '“${gift.message}”',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 16,
                      height: 1.45,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: <Widget>[
                    OutlinedButton.icon(
                      onPressed: () async {
                        await widget.controller.repository.toggleGiftArchived(
                          mountainId: gift.mountainId,
                          giftId: gift.giftId,
                          isArchived: !gift.isArchived,
                        );
                        if (context.mounted) Navigator.of(context).pop();
                      },
                      icon: Icon(
                        gift.isArchived
                            ? Icons.unarchive_outlined
                            : Icons.archive_outlined,
                        size: 18,
                      ),
                      label: Text(gift.isArchived ? 'Restore' : 'Archive'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () async {
                        await widget.controller.repository.deleteGift(
                          mountainId: gift.mountainId,
                          giftId: gift.giftId,
                        );
                        widget.controller.setHighlightedGift(null);
                        if (context.mounted) Navigator.of(context).pop();
                      },
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      label: const Text('Remove'),
                    ),
                    TextButton.icon(
                      onPressed: _promptReport,
                      icon: const Icon(Icons.flag_outlined, size: 18),
                      label: const Text('Report'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
