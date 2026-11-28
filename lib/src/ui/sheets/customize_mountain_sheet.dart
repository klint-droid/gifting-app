import 'package:flutter/material.dart';

import '../../data/catalog_data.dart';
import '../../models/gift_mountain_models.dart';
import '../../state/app_controller.dart';
import '../../three_d/gift_mountain_3d_scene.dart';
import '../festive_theme.dart';

/// Full Character, Outfit, Accessory, Environment, and Privacy Customizer
/// with real-time `.glb` 3D character preview.
class CustomizeMountainSheet extends StatefulWidget {
  const CustomizeMountainSheet({
    super.key,
    required this.controller,
  });

  final GiftMountainController controller;

  @override
  State<CustomizeMountainSheet> createState() => _CustomizeMountainSheetState();
}

class _CustomizeMountainSheetState extends State<CustomizeMountainSheet>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  late CharacterCustomization _cust;
  late EnvironmentSettings _env;
  late MountainPrivacySettings _privacy;
  late final TextEditingController _titleCtrl;
  late final TextEditingController _slugCtrl;
  late final TextEditingController _welcomeCtrl;

  bool _webGlPreview = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this);
    final m = widget.controller.activeMountain!;
    _cust = m.characterCustomization;
    _env = m.environmentSettings;
    _privacy = m.privacySettings;
    _titleCtrl = TextEditingController(text: m.title);
    _slugCtrl = TextEditingController(text: m.uniqueSlug);
    _welcomeCtrl = TextEditingController(text: m.welcomeNote);
  }

  @override
  void dispose() {
    _tabs.dispose();
    _titleCtrl.dispose();
    _slugCtrl.dispose();
    _welcomeCtrl.dispose();
    super.dispose();
  }

  List<String> get _equippedGlbPaths {
    final paths = <String>[];
    if (_cust.outfitId != null) {
      final outfit = GiftMountainCatalog.outfits
          .where((o) => o.id == _cust.outfitId)
          .firstOrNull;
      if (outfit != null) paths.add(outfit.glbPath);
    }
    for (final id in _cust.accessoryIds) {
      final acc = GiftMountainCatalog.accessories
          .where((a) => a.id == id)
          .firstOrNull;
      if (acc != null) paths.add(acc.glbPath);
    }
    return paths;
  }

  Future<void> _save() async {
    final current = widget.controller.activeMountain;
    if (current == null) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final cleanSlug = ModerationValidator.sanitizeSlug(_slugCtrl.text);
      if (cleanSlug.length < 2) {
        setState(() {
          _saving = false;
          _error = 'Sharing link handle must be at least 2 characters.';
        });
        return;
      }
      final slugOk = await widget.controller.repository.isSlugAvailable(
        cleanSlug,
        excludeMountainId: current.mountainId,
      );
      if (!slugOk) {
        setState(() {
          _saving = false;
          _error = 'The sharing link "/m/$cleanSlug" is already taken.';
        });
        return;
      }

      final updated = current.copyWith(
        title: _titleCtrl.text.trim().isEmpty
            ? "${current.ownerDisplayName}'s Gift Mountain"
            : _titleCtrl.text.trim(),
        uniqueSlug: cleanSlug,
        welcomeNote: _welcomeCtrl.text.trim(),
        characterCustomization: _cust,
        environmentSettings: _env,
        privacySettings: _privacy,
      );

      await widget.controller.saveMountainCustomization(updated);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = e.toString().replaceFirst('Bad state: ', '');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final characters = widget.controller.availableCharacters
        .where((c) => c.isAvailable)
        .toList();
    final environments = widget.controller.availableEnvironments
        .where((e) => e.isAvailable)
        .toList();
    final activeChar = GiftMountainCatalog.characterById(_cust.characterId);

    return Padding(
      padding: EdgeInsets.only(
        left: 22,
        right: 22,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 18,
      ),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(
                Icons.auto_fix_high_rounded,
                color: FestiveTheme.starlightGold,
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Customize Character & Christmas World',
                  style: TextStyle(
                    fontSize: 19,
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
          const SizedBox(height: 8),
          Card(
            child: Stack(
              children: <Widget>[
                GlbSingleAssetPreview(
                  glbLoader: widget.controller.glbLoader,
                  assetPath: activeChar.glbPath,
                  title: activeChar.name,
                  tintColor: colorFromHex(_cust.bodyColorHex),
                  extraGlbPaths: _equippedGlbPaths,
                  preferNativeModelViewer: _webGlPreview,
                  height: 165,
                ),
                Positioned(
                  left: 12,
                  top: 10,
                  child: Chip(
                    label: Text(
                      '${activeChar.previewEmoji} ${activeChar.name}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                Positioned(
                  right: 8,
                  top: 8,
                  child: TextButton.icon(
                    onPressed: () =>
                        setState(() => _webGlPreview = !_webGlPreview),
                    icon: const Icon(Icons.threed_rotation, size: 18),
                    label: Text(
                      _webGlPreview ? 'Composite 3D' : 'Inspect 3D',
                    ),
                  ),
                ),
              ],
            ),
          ),
          TabBar(
            controller: _tabs,
            isScrollable: true,
            tabs: const <Tab>[
              Tab(text: 'Character'),
              Tab(text: 'Outfits & Hats'),
              Tab(text: '3D World'),
              Tab(text: 'Link & Privacy'),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: <Widget>[
                // TAB 1: Character & Body Color
                ListView(
                  children: <Widget>[
                    const Text(
                      'Select 3D Character',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithMaxCrossAxisExtent(
                        maxCrossAxisExtent: 175,
                        mainAxisExtent: 88,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                      ),
                      itemCount: characters.length,
                      itemBuilder: (context, idx) {
                        final c = characters[idx];
                        final selected = c.id == _cust.characterId;
                        return InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () {
                            setState(() {
                              _cust = _cust.copyWith(
                                characterId: c.id,
                                bodyColorHex: c.defaultColorHex,
                              );
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: selected
                                  ? FestiveTheme.cranberry
                                      .withValues(alpha: 0.28)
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
                                  c.previewEmoji,
                                  style: const TextStyle(fontSize: 24),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  c.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Character Body Color',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: GiftMountainCatalog.bodyColorPalette.map((hex) {
                        final sel = hex.toUpperCase() ==
                            _cust.bodyColorHex.toUpperCase();
                        return InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => setState(
                            () => _cust = _cust.copyWith(bodyColorHex: hex),
                          ),
                          child: Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: colorFromHex(hex),
                              border: Border.all(
                                color: sel
                                    ? FestiveTheme.starlightGold
                                    : Colors.white30,
                                width: sel ? 3 : 1.2,
                              ),
                            ),
                            child: sel
                                ? const Icon(
                                    Icons.check,
                                    color: Colors.white,
                                    size: 20,
                                  )
                                : null,
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),

                // TAB 2: Outfits, Accessories, Facial Expression
                ListView(
                  children: <Widget>[
                    const Text(
                      'Festive Outfit',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: <Widget>[
                        ChoiceChip(
                          label: const Text('None'),
                          selected: _cust.outfitId == null,
                          onSelected: (_) => setState(
                            () => _cust = _cust.copyWith(clearOutfit: true),
                          ),
                        ),
                        ...GiftMountainCatalog.outfits.map((outfit) {
                          return ChoiceChip(
                            label: Text('${outfit.previewEmoji} ${outfit.name}'),
                            selected: _cust.outfitId == outfit.id,
                            onSelected: (_) => setState(
                              () =>
                                  _cust = _cust.copyWith(outfitId: outfit.id),
                            ),
                          );
                        }),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Hats & Accessories',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: GiftMountainCatalog.accessories.map((acc) {
                        final equipped = _cust.accessoryIds.contains(acc.id);
                        return FilterChip(
                          label: Text('${acc.previewEmoji} ${acc.name}'),
                          selected: equipped,
                          onSelected: (val) {
                            final next = List<String>.from(_cust.accessoryIds);
                            if (val) {
                              if (acc.id.contains('hat') ||
                                  acc.id.contains('crown')) {
                                next.removeWhere(
                                  (id) =>
                                      id.contains('hat') ||
                                      id.contains('crown'),
                                );
                              }
                              next.add(acc.id);
                            } else {
                              next.remove(acc.id);
                            }
                            setState(
                              () => _cust = _cust.copyWith(accessoryIds: next),
                            );
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Facial Expression',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children:
                          GiftMountainCatalog.facialExpressions.map((face) {
                        return ChoiceChip(
                          label: Text('${face.emoji} ${face.name}'),
                          selected: _cust.faceId == face.id,
                          onSelected: (_) => setState(
                            () => _cust = _cust.copyWith(faceId: face.id),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),

                // TAB 3: Christmas Environment Customization
                ListView(
                  children: <Widget>[
                    const Text(
                      'Christmas World Theme',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...environments.map((preset) {
                      final sel = _env.environmentId == preset.id;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Card(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(
                              color: sel
                                  ? FestiveTheme.starlightGold
                                  : Colors.white12,
                              width: sel ? 2 : 1,
                            ),
                          ),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor:
                                  colorFromHex(preset.skyBottomHex),
                              child: Icon(
                                Icons.park_rounded,
                                color: colorFromHex(preset.glowColorHex),
                              ),
                            ),
                            title: Text(
                              preset.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(preset.description),
                            trailing: sel
                                ? const Icon(
                                    Icons.check_circle,
                                    color: FestiveTheme.starlightGold,
                                  )
                                : null,
                            onTap: () => setState(
                              () => _env =
                                  _env.copyWith(environmentId: preset.id),
                            ),
                          ),
                        ),
                      );
                    }),
                    const SizedBox(height: 12),
                    Text(
                      'Snowfall Intensity: ${(_env.snowIntensity * 100).round()}%',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Slider(
                      value: _env.snowIntensity,
                      min: 0.0,
                      max: 1.0,
                      onChanged: (v) => setState(
                        () => _env = _env.copyWith(snowIntensity: v),
                      ),
                    ),
                    Text(
                      'Christmas Pine Trees: ${_env.treeDensity}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Slider(
                      value: _env.treeDensity.toDouble(),
                      min: 2,
                      max: 10,
                      divisions: 8,
                      onChanged: (v) => setState(
                        () => _env = _env.copyWith(treeDensity: v.round()),
                      ),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Santa Interactive Host'),
                      subtitle: const Text(
                        'Santa welcomes visitors beside your mountain',
                      ),
                      value: _env.santaHostEnabled,
                      onChanged: (v) => setState(
                        () => _env = _env.copyWith(santaHostEnabled: v),
                      ),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Cozy Snowy Village Cabin'),
                      value: _env.showCabin,
                      onChanged: (v) => setState(
                        () => _env = _env.copyWith(showCabin: v),
                      ),
                    ),
                  ],
                ),

                // TAB 4: Personal Sharing Slug & Privacy Controls
                ListView(
                  children: <Widget>[
                    TextField(
                      controller: _titleCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Gift Mountain Title',
                        prefixIcon: Icon(Icons.landscape_rounded),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _slugCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Personal Sharing Handle',
                        prefixText: '/m/',
                        prefixIcon: Icon(Icons.link_rounded),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _welcomeCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Visitor Welcome Message',
                      ),
                    ),
                    const SizedBox(height: 12),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Enable Public Sharing Link'),
                      subtitle: const Text(
                        'Visitors can open your mountain and send virtual gifts',
                      ),
                      value: _privacy.isPublicLinkEnabled,
                      onChanged: (v) => setState(
                        () => _privacy =
                            _privacy.copyWith(isPublicLinkEnabled: v),
                      ),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Allow Anonymous Gifts'),
                      subtitle: const Text(
                        'Visitors can send presents as Secret Santa',
                      ),
                      value: _privacy.allowAnonymousGifts,
                      onChanged: (v) => setState(
                        () => _privacy =
                            _privacy.copyWith(allowAnonymousGifts: v),
                      ),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Allow Gifts Without Text Messages'),
                      value: _privacy.allowMessageFreeGifts,
                      onChanged: (v) => setState(
                        () => _privacy =
                            _privacy.copyWith(allowMessageFreeGifts: v),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (_error != null) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              _error!,
              style: const TextStyle(color: Color(0xFFFCA5A5)),
            ),
          ],
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.save_rounded),
              label: Text(
                _saving ? 'Saving Customizations...' : 'Save Character & World',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
