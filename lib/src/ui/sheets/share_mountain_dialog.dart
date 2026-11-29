import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/catalog_data.dart';
import '../../state/app_controller.dart';
import '../festive_theme.dart';

/// Personal Link Sharing, QR Code Generator & Social Preview Card (Section 13).
class ShareMountainDialog extends StatelessWidget {
  const ShareMountainDialog({
    super.key,
    required this.controller,
  });

  final GiftMountainController controller;

  @override
  Widget build(BuildContext context) {
    final mountain = controller.activeMountain;
    if (mountain == null) return const SizedBox.shrink();

    final shareUrl = controller.shareableUrlFor(mountain);
    final charAsset = GiftMountainCatalog.characterById(
      mountain.characterCustomization.characterId,
    );
    final shareText =
        '🎄 Visit ${mountain.title} and leave a 3D Christmas gift with a message for ${mountain.ownerDisplayName}! $shareUrl';

    void copyToClipboard(String label) {
      Clipboard.setData(ClipboardData(text: shareUrl));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$label — link copied: $shareUrl')),
      );
    }

    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  const Icon(
                    Icons.share_rounded,
                    color: FestiveTheme.starlightGold,
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Share Your Gift Mountain',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Social Media Link Preview Card (Section 13.3)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: <Color>[Color(0xFF172554), Color(0xFF0F172A)],
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Colors.white24),
                ),
                child: Row(
                  children: <Widget>[
                    CircleAvatar(
                      radius: 28,
                      backgroundColor:
                          mountain.characterCustomization.bodyColor,
                      child: Text(
                        charAsset.previewEmoji,
                        style: const TextStyle(fontSize: 28),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            mountain.title,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            mountain.welcomeNote,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: FestiveTheme.frostMuted,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'gifting-app-a790f.web.app/mountain/#/m/${mountain.uniqueSlug}',
                            style: const TextStyle(
                              color: FestiveTheme.starlightGold,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // QR Code (FR-052)
              Center(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: QrImageView(
                    data: shareUrl,
                    size: 164,
                    backgroundColor: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: FestiveTheme.midnightBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white24),
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: SelectableText(
                        shareUrl,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () => copyToClipboard('Copied'),
                      icon: const Icon(Icons.copy_rounded, size: 18),
                      label: const Text('Copy'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Share with Friends',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <String>[
                  'Facebook',
                  'Messenger',
                  'Instagram',
                  'TikTok',
                  'WhatsApp',
                  'Telegram',
                ].map((platform) {
                  return ActionChip(
                    avatar: const Icon(Icons.send_rounded, size: 16),
                    label: Text(platform),
                    onPressed: () async {
                      copyToClipboard('Ready for $platform');
                      try {
                        await SharePlus.instance.share(
                          ShareParams(text: shareText),
                        );
                      } catch (_) {}
                    },
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
