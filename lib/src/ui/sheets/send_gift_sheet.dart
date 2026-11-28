import 'package:flutter/material.dart';

import '../../data/catalog_data.dart';
import '../../models/gift_mountain_models.dart';
import '../../state/app_controller.dart';
import '../../three_d/gift_mountain_3d_scene.dart';
import '../festive_theme.dart';

/// Visitor-friendly 3D Gift Selection & Holiday Message Composer.
/// Works seamlessly inside both centered desktop dialogs and mobile bottom sheets.
class SendGiftSheet extends StatefulWidget {
  const SendGiftSheet({
    super.key,
    required this.controller,
  });

  final GiftMountainController controller;

  @override
  State<SendGiftSheet> createState() => _SendGiftSheetState();
}

class _SendGiftSheetState extends State<SendGiftSheet> {
  late GiftAsset _selectedGift;
  late String _selectedColorHex;
  String _selectedCategory = GiftMountainCatalog.messageCategories.first;
  bool _isAnonymous = false;
  bool _useNativeWebGlViewer = false;
  bool _submitting = false;
  bool _sentConfirmation = false;
  String? _errorText;

  final _senderCtrl = TextEditingController();
  final _messageCtrl = TextEditingController();

  static const List<String> _quickPrompts = <String>[
    'Wishing you the coziest Christmas and a joyful New Year!',
    'Thank you for being an amazing friend this year!',
    'Still laughing about our favorite memory together!',
  ];

  @override
  void initState() {
    super.initState();
    final gifts = widget.controller.availableGifts
        .where((g) => g.isAvailable)
        .toList();
    _selectedGift =
        gifts.isNotEmpty ? gifts.first : GiftMountainCatalog.defaultGifts.first;
    _selectedColorHex = _selectedGift.defaultColorHex;
  }

  @override
  void dispose() {
    _senderCtrl.dispose();
    _messageCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _submitting = true;
      _errorText = null;
    });
    final err = await widget.controller.submitVisitorGift(
      giftAsset: _selectedGift,
      accentColorHex: _selectedColorHex,
      senderName: _senderCtrl.text,
      isAnonymous: _isAnonymous,
      messageCategory: _selectedCategory,
      message: _messageCtrl.text,
    );
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _submitting = false;
        _errorText = err;
      });
      return;
    }
    setState(() {
      _submitting = false;
      _sentConfirmation = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final mountain = widget.controller.activeMountain;
    if (mountain == null) return const SizedBox.shrink();

    if (_sentConfirmation) {
      return Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(
              Icons.celebration_rounded,
              size: 58,
              color: FestiveTheme.starlightGold,
            ),
            const SizedBox(height: 12),
            Text(
              'Gift Placed on ${mountain.ownerDisplayName}\'s Mountain!',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Your ${_selectedGift.name} is now nestled in the 3D snow waiting for ${mountain.ownerDisplayName} to unwrap!',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: FestiveTheme.frostMuted,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 22),
            FilledButton.icon(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.landscape_rounded),
              label: const Text('See It on the Mountain'),
            ),
          ],
        ),
      );
    }

    final availableGifts = widget.controller.availableGifts
        .where((g) => g.isAvailable)
        .toList();
    final maxChars = mountain.privacySettings.maxMessageLength;

    return Padding(
      padding: EdgeInsets.only(
        left: 22,
        right: 22,
        top: 18,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(
                Icons.card_giftcard_rounded,
                color: FestiveTheme.starlightGold,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Send a 3D Gift to ${mountain.ownerDisplayName}',
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Text(
                      'No account required — pick a present and write a holiday note',
                      style: TextStyle(
                        color: FestiveTheme.frostMuted,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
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
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: <Widget>[
                Card(
                  child: Stack(
                    children: <Widget>[
                      GlbSingleAssetPreview(
                        glbLoader: widget.controller.glbLoader,
                        assetPath: _selectedGift.glbPath,
                        title: _selectedGift.name,
                        tintColor: colorFromHex(_selectedColorHex),
                        preferNativeModelViewer: _useNativeWebGlViewer,
                        height: 170,
                      ),
                      Positioned(
                        left: 12,
                        top: 10,
                        child: Chip(
                          label: Text(
                            '${_selectedGift.previewEmoji} ${_selectedGift.name}',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                      Positioned(
                        right: 10,
                        top: 8,
                        child: TextButton.icon(
                          onPressed: () {
                            setState(
                              () => _useNativeWebGlViewer =
                                  !_useNativeWebGlViewer,
                            );
                          },
                          icon: const Icon(Icons.view_in_ar_rounded, size: 18),
                          label: Text(
                            _useNativeWebGlViewer ? 'Tint View' : '3D Viewer',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  '1. Choose a Virtual 3D Gift',
                  style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 104,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: availableGifts.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (context, index) {
                      final gift = availableGifts[index];
                      final selected = gift.id == _selectedGift.id;
                      return InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () {
                          setState(() {
                            _selectedGift = gift;
                            _selectedColorHex = gift.defaultColorHex;
                          });
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: 118,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: selected
                                ? FestiveTheme.cranberry.withValues(alpha: 0.28)
                                : FestiveTheme.cardElevated,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: selected
                                  ? FestiveTheme.starlightGold
                                  : Colors.white12,
                              width: selected ? 2 : 1,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              Text(
                                gift.previewEmoji,
                                style: const TextStyle(fontSize: 26),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                gift.name,
                                maxLines: 2,
                                textAlign: TextAlign.center,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Gift Wrap Color',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: GiftMountainCatalog.giftWrapColors.map((hex) {
                    final isSelected =
                        hex.toUpperCase() == _selectedColorHex.toUpperCase();
                    return Semantics(
                      button: true,
                      label: 'Select gift color $hex',
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => setState(() => _selectedColorHex = hex),
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: colorFromHex(hex),
                            border: Border.all(
                              color: isSelected
                                  ? FestiveTheme.starlightGold
                                  : Colors.white30,
                              width: isSelected ? 3 : 1.2,
                            ),
                          ),
                          child: isSelected
                              ? const Icon(
                                  Icons.check,
                                  color: Colors.white,
                                  size: 20,
                                )
                              : null,
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                const Text(
                  '2. Write Your Christmas Message',
                  style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: GiftMountainCatalog.messageCategories.map((cat) {
                    return ChoiceChip(
                      label: Text(cat),
                      selected: _selectedCategory == cat,
                      onSelected: (_) =>
                          setState(() => _selectedCategory = cat),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _messageCtrl,
                  maxLines: 3,
                  maxLength: maxChars,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: 'Holiday greeting, memory, appreciation, or joke',
                    hintText:
                        'Write something warm for ${mountain.ownerDisplayName}...',
                  ),
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _quickPrompts.map((prompt) {
                    return ActionChip(
                      label: Text(
                        prompt,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12),
                      ),
                      onPressed: () {
                        setState(() => _messageCtrl.text = prompt);
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                const Text(
                  '3. Sender Name',
                  style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                if (mountain.privacySettings.allowAnonymousGifts)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Send Anonymously ("Secret Santa")'),
                    subtitle: const Text(
                      'Hide your name on the gift tag',
                      style: TextStyle(color: FestiveTheme.frostMuted),
                    ),
                    value: _isAnonymous,
                    onChanged: (v) => setState(() => _isAnonymous = v),
                  ),
                if (!_isAnonymous)
                  TextField(
                    controller: _senderCtrl,
                    decoration: const InputDecoration(
                      labelText: 'From (Your Name or Nickname)',
                      hintText: 'e.g. Maya',
                      prefixIcon: Icon(Icons.edit_outlined),
                    ),
                  ),
                if (_errorText != null) ...<Widget>[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0x33EF4444),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.redAccent),
                    ),
                    child: Text(
                      _errorText!,
                      style: const TextStyle(color: Color(0xFFFECACA)),
                    ),
                  ),
                ],
                const SizedBox(height: 8),
              ],
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _submitting ? null : _submit,
            icon: _submitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.send_rounded),
            label: Text(
              _submitting
                  ? 'Placing Gift in Snow...'
                  : 'Place Gift on ${mountain.ownerDisplayName}\'s Mountain',
            ),
          ),
        ],
      ),
    );
  }
}
