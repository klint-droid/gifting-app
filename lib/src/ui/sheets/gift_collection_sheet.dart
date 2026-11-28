import 'package:flutter/material.dart';

import '../../data/catalog_data.dart';
import '../../models/gift_mountain_models.dart';
import '../../state/app_controller.dart';
import '../festive_theme.dart';
import 'gift_opening_dialog.dart';

/// Owner & Visitor Gift Collection Panel.
class GiftCollectionSheet extends StatefulWidget {
  const GiftCollectionSheet({
    super.key,
    required this.controller,
  });

  final GiftMountainController controller;

  @override
  State<GiftCollectionSheet> createState() => _GiftCollectionSheetState();
}

class _GiftCollectionSheetState extends State<GiftCollectionSheet> {
  String _filter = 'all';

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final isOwner = widget.controller.isOwnerOfActiveMountain;
        final List<GiftItem> list;
        if (_filter == 'unopened') {
          list = widget.controller.visibleGifts
              .where((g) => !g.isOpened)
              .toList();
        } else if (_filter == 'archived') {
          list = widget.controller.archivedGifts;
        } else {
          list = widget.controller.visibleGifts;
        }

        return Padding(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  const Icon(
                    Icons.redeem_rounded,
                    color: FestiveTheme.starlightGold,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      isOwner
                          ? 'Received Gifts (${widget.controller.visibleGifts.length})'
                          : 'Gifts on This Mountain (${widget.controller.visibleGifts.length})',
                      style: const TextStyle(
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
              if (isOwner) ...<Widget>[
                const SizedBox(height: 10),
                SegmentedButton<String>(
                  segments: <ButtonSegment<String>>[
                    ButtonSegment<String>(
                      value: 'all',
                      label: Text(
                        'Mountain (${widget.controller.visibleGifts.length})',
                      ),
                    ),
                    ButtonSegment<String>(
                      value: 'unopened',
                      label: Text(
                        'Unopened (${widget.controller.unopenedCount})',
                      ),
                    ),
                    ButtonSegment<String>(
                      value: 'archived',
                      label: Text(
                        'Archived (${widget.controller.archivedGifts.length})',
                      ),
                    ),
                  ],
                  selected: <String>{_filter},
                  onSelectionChanged: (s) => setState(() => _filter = s.first),
                ),
              ],
              const SizedBox(height: 14),
              Flexible(
                child: list.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: 42),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            const Text('🎁', style: TextStyle(fontSize: 42)),
                            const SizedBox(height: 10),
                            Text(
                              _filter == 'archived'
                                  ? 'No archived gifts yet.'
                                  : 'No gifts here yet — share your personal link so friends can send virtual presents!',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: FestiveTheme.frostMuted,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        itemCount: list.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, idx) {
                          final g = list[idx];
                          final asset =
                              GiftMountainCatalog.giftById(g.giftType);
                          return Card(
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              leading: CircleAvatar(
                                radius: 24,
                                backgroundColor: colorFromHex(g.accentColorHex),
                                child: Text(
                                  asset.previewEmoji,
                                  style: const TextStyle(fontSize: 22),
                                ),
                              ),
                              title: Row(
                                children: <Widget>[
                                  Expanded(
                                    child: Text(
                                      'From ${g.displaySender}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  if (!g.isOpened)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: FestiveTheme.starlightGold,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: const Text(
                                        'NEW',
                                        style: TextStyle(
                                          color: Colors.black,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              subtitle: Text(
                                isOwner && g.isOpened
                                    ? g.message
                                    : '${asset.name} • ${g.messageCategory}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: FestiveTheme.frostMuted,
                                ),
                              ),
                              trailing: const Icon(Icons.chevron_right_rounded),
                              onTap: () {
                                showDialog<void>(
                                  context: context,
                                  builder: (_) => GiftOpeningDialog(
                                    controller: widget.controller,
                                    gift: g,
                                  ),
                                );
                              },
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
