import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../models/gift_mountain_models.dart';
import '../state/app_controller.dart';
import '../three_d/gift_mountain_3d_scene.dart';
import 'festive_theme.dart';
import 'sheets/admin_dashboard_sheet.dart';
import 'sheets/auth_sheet.dart';
import 'sheets/customize_mountain_sheet.dart';
import 'sheets/gift_collection_sheet.dart';
import 'sheets/gift_opening_dialog.dart';
import 'sheets/send_gift_sheet.dart';
import 'sheets/share_mountain_dialog.dart';

class MountainWorldScreen extends StatefulWidget {
  const MountainWorldScreen({
    super.key,
    required this.controller,
    required this.slug,
  });

  final GiftMountainController controller;
  final String slug;

  @override
  State<MountainWorldScreen> createState() => _MountainWorldScreenState();
}

class _MountainWorldScreenState extends State<MountainWorldScreen> {
  bool _launchingMountain = false;
  bool _showCharacterSetup = false;

  @override
  void initState() {
    super.initState();
    if (widget.slug.isNotEmpty && widget.controller.activeSlug != widget.slug) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        widget.controller.openMountainBySlug(widget.slug);
      });
    }
  }

  @override
  void didUpdateWidget(covariant MountainWorldScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.slug != widget.slug &&
        widget.slug.isNotEmpty &&
        widget.controller.activeSlug != widget.slug) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        widget.controller.openMountainBySlug(widget.slug);
      });
    }
  }

  void _openAuthModal({bool signUp = false}) {
    showFestiveModal<void>(
      context: context,
      maxWidth: 480,
      builder: (_) => AuthAccountSheet(
        controller: widget.controller,
        initialSignUp: signUp,
        onMountainActivated: (slug) {
          if (mounted) {
            context.go('/m/$slug');
            setState(() {
              _showCharacterSetup = signUp;
            });
          }
        },
      ),
    );
  }

  Future<void> _launchSignedInUserMountain(AppUser user) async {
    setState(() => _launchingMountain = true);
    try {
      final mtn =
          await widget.controller.repository.ensureOwnerMountain(user);
      widget.controller.setPreviewAsVisitor(false);
      await widget.controller.openMountainBySlug(mtn.uniqueSlug);
      if (mounted) {
        context.go('/m/${mtn.uniqueSlug}');
      }
    } finally {
      if (mounted) setState(() => _launchingMountain = false);
    }
  }

  Future<void> _openVisitAnotherMountainDialog() async {
    List<GiftMountain> mountains = const <GiftMountain>[];
    try {
      mountains = await widget.controller.repository.listPublicMountains();
    } catch (_) {}
    if (!mounted) return;
    final slugCtrl = TextEditingController(text: widget.controller.activeSlug);

    final chosenSlug = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Visit a Gift Mountain'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              TextField(
                controller: slugCtrl,
                textInputAction: TextInputAction.go,
                onSubmitted: (v) => Navigator.of(ctx).pop(v.trim()),
                decoration: const InputDecoration(
                  labelText: 'Friend\'s Handle / Link Slug',
                  prefixText: '/m/',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
              if (mountains.isNotEmpty) ...<Widget>[
                const SizedBox(height: 16),
                const Text(
                  'Recent Public Christmas Worlds',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: FestiveTheme.frostMuted,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: mountains.map((m) {
                    return ActionChip(
                      avatar: const Text('🎄'),
                      label: Text('${m.ownerDisplayName} (/m/${m.uniqueSlug})'),
                      onPressed: () => Navigator.of(ctx).pop(m.uniqueSlug),
                    );
                  }).toList(),
                ),
              ],
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(slugCtrl.text.trim()),
            child: const Text('Visit Mountain'),
          ),
        ],
      ),
    );
    slugCtrl.dispose();

    if (chosenSlug != null && chosenSlug.isNotEmpty && mounted) {
      await widget.controller.openMountainBySlug(chosenSlug);
      if (mounted) {
        context.go('/m/${widget.controller.activeSlug}');
      }
    }
  }

  void _cycleCharacterReaction(GiftMountainController ctrl) {
    const cycle = <CharacterReaction>[
      CharacterReaction.wave,
      CharacterReaction.jump,
      CharacterReaction.dance,
      CharacterReaction.celebrate,
      CharacterReaction.shiver,
    ];
    final next = cycle[
        (cycle.indexOf(ctrl.characterReaction) + 1) % cycle.length];
    ctrl.triggerReaction(next);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final ctrl = widget.controller;
        final mountain = ctrl.activeMountain;
        final user = ctrl.currentUser;
        final isOwner = ctrl.isOwnerOfActiveMountain;
        final isWide = MediaQuery.sizeOf(context).width >= 720;

        if (!ctrl.isLoading &&
            mountain != null &&
            mountain.uniqueSlug != widget.slug &&
            ctrl.activeSlug == mountain.uniqueSlug) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              context.go('/m/${mountain.uniqueSlug}');
            }
          });
        }

        if (ctrl.isLoading) {
          return const Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  CircularProgressIndicator(color: FestiveTheme.starlightGold),
                  SizedBox(height: 16),
                  Text(
                    'Preparing live 3D Gift Mountain...',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        if (_showCharacterSetup && mountain != null) {
          return _CharacterSetupScreen(
            controller: ctrl,
            mountain: mountain,
            gifts: ctrl.visibleGifts,
            onComplete: () => setState(() => _showCharacterSetup = false),
          );
        }

        // LANDING / UNCLAIMED WORLD WITH LIVE 3D DIORAMA & POPUP AUTH OVERLAY
        if (mountain == null) {
          final isDefaultLanding =
              ctrl.activeSlug == null || ctrl.activeSlug == 'welcome';
          return Scaffold(
            body: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                GiftMountain3DScene(
                  glbLoader: ctrl.glbLoader,
                  mountain: ctrl.stageMountain,
                  gifts: const <GiftItem>[],
                  reaction: ctrl.characterReaction,
                  reactionNonce: ctrl.reactionNonce,
                  onCharacterTap: () => _cycleCharacterReaction(ctrl),
                ),
                IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: <Color>[
                          const Color(0xAA0A192F),
                          Colors.transparent,
                          const Color(0xCC0A192F),
                        ],
                      ),
                    ),
                  ),
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xD80A192F),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.18),
                            ),
                          ),
                          child: Row(
                            children: <Widget>[
                              ClipRRect(
                                borderRadius: BorderRadius.circular(11),
                                child: Image.asset(
                                  'assets/app_icon.png',
                                  width: 38,
                                  height: 38,
                                ),
                              ),
                              const SizedBox(width: 10),
                              const Expanded(
                                child: Text(
                                  'Gift Mountain',
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: () => _openAuthModal(signUp: false),
                                child: const Text('Log in'),
                              ),
                              const SizedBox(width: 6),
                              FilledButton(
                                onPressed: () => _openAuthModal(signUp: true),
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size(0, 40),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                  ),
                                ),
                                child: const Text('Get started'),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 520),
                            child: Container(
                              padding: const EdgeInsets.all(22),
                              decoration: BoxDecoration(
                                color: const Color(0xDE112240),
                                borderRadius: BorderRadius.circular(26),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.18),
                                ),
                                boxShadow: <BoxShadow>[
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.40),
                                    blurRadius: 28,
                                    offset: const Offset(0, 12),
                                  ),
                                ],
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Text(
                                    user != null
                                        ? 'Welcome back, ${user.displayName}!'
                                        : (isDefaultLanding
                                            ? 'Your 3D Gift Mountain'
                                            : 'Mountain "/m/${ctrl.activeSlug}" Not Found'),
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 23,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    user != null
                                        ? 'Your saved profile & 3D character are ready.'
                                        : 'Create a live 3D Christmas world with a moving holiday buddy and invite friends to drop real gifts.',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: FestiveTheme.frostMuted,
                                      fontSize: 13.5,
                                      height: 1.45,
                                    ),
                                  ),
                                  const SizedBox(height: 18),
                                  if (user != null) ...<Widget>[
                                    SizedBox(
                                      width: double.infinity,
                                      child: FilledButton.icon(
                                        onPressed: _launchingMountain
                                            ? null
                                            : () => _launchSignedInUserMountain(
                                                  user,
                                                ),
                                        icon: _launchingMountain
                                            ? const SizedBox(
                                                width: 18,
                                                height: 18,
                                                child:
                                                    CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  color: Colors.white,
                                                ),
                                              )
                                            : const Icon(
                                                Icons.landscape_rounded,
                                              ),
                                        label: const Text(
                                          'Open My Gift Mountain',
                                        ),
                                      ),
                                    ),
                                  ] else ...<Widget>[
                                    SizedBox(
                                      width: double.infinity,
                                      child: FilledButton.icon(
                                        onPressed: () =>
                                            _openAuthModal(signUp: true),
                                        icon: const Icon(
                                          Icons.auto_awesome_rounded,
                                        ),
                                        label: const Text(
                                          'Create My 3D Mountain',
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Wrap(
                                      spacing: 10,
                                      runSpacing: 8,
                                      alignment: WrapAlignment.center,
                                      children: <Widget>[
                                        OutlinedButton.icon(
                                          onPressed: () =>
                                              _openAuthModal(signUp: false),
                                          icon: const Icon(Icons.login_rounded),
                                          label: const Text('Log in'),
                                        ),
                                        OutlinedButton.icon(
                                          onPressed:
                                              _openVisitAnotherMountainDialog,
                                          icon:
                                              const Icon(Icons.search_rounded),
                                          label: const Text('Visit a Link'),
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        // ACTIVE 3D GIFT MOUNTAIN WORLD
        return Scaffold(
          body: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              // 1. Full-screen interactive live Three.js 3D World
              GiftMountain3DScene(
                glbLoader: ctrl.glbLoader,
                mountain: mountain,
                gifts: ctrl.visibleGifts,
                reaction: ctrl.characterReaction,
                reactionNonce: ctrl.reactionNonce,
                highlightedGift: ctrl.highlightedGift,
                onGiftTap: (gift) {
                  showDialog<void>(
                    context: context,
                    builder: (_) => GiftOpeningDialog(
                      controller: ctrl,
                      gift: gift,
                    ),
                  );
                },
                onCharacterTap: () => _cycleCharacterReaction(ctrl),
              ),

              // 2. Minimal Floating Top Pills (full-display 3D assets!)
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          // Compact Mountain Title & Gift Count Pill
                          Flexible(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(24),
                              onTap: _openVisitAnotherMountainDialog,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xCC0A192F),
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.22),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    Container(
                                      width: 30,
                                      height: 30,
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          colors: <Color>[
                                            FestiveTheme.cranberry,
                                            Color(0xFFB91C1C),
                                          ],
                                        ),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      alignment: Alignment.center,
                                      child: const Text(
                                        'GM',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 9),
                                    Flexible(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: <Widget>[
                                          Text(
                                            mountain.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          Text(
                                            '${ctrl.visibleGifts.length} gifts • ${ctrl.unopenedCount} new',
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: FestiveTheme.frostMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    const Icon(
                                      Icons.keyboard_arrow_down_rounded,
                                      size: 18,
                                      color: FestiveTheme.starlightGold,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const Spacer(),
                          if (user != null &&
                              (user.userId == mountain.ownerId || user.isAdmin))
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: FilterChip(
                                avatar: Icon(
                                  ctrl.previewAsVisitor
                                      ? Icons.visibility_outlined
                                      : Icons.edit_note_rounded,
                                  size: 16,
                                  color: FestiveTheme.starlightGold,
                                ),
                                label: Text(
                                  ctrl.previewAsVisitor
                                      ? 'Visitor Preview'
                                      : (isWide ? 'Owner View' : 'Owner'),
                                ),
                                selected: ctrl.previewAsVisitor,
                                onSelected: ctrl.setPreviewAsVisitor,
                              ),
                            ),
                          if (user != null && user.isAdmin)
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: Badge(
                                isLabelVisible: ctrl.pendingReportCount > 0,
                                label: Text('${ctrl.pendingReportCount}'),
                                child: IconButton(
                                  tooltip: 'Admin Dashboard',
                                  onPressed: () {
                                    showFestiveModal<void>(
                                      context: context,
                                      maxWidth: 620,
                                      builder: (_) => AdminDashboardSheet(
                                        controller: ctrl,
                                      ),
                                    );
                                  },
                                  icon: const Icon(
                                    Icons.admin_panel_settings_rounded,
                                    color: FestiveTheme.starlightGold,
                                  ),
                                ),
                              ),
                            ),
                          ActionChip(
                            avatar: CircleAvatar(
                              backgroundColor: user != null
                                  ? FestiveTheme.cranberry
                                  : FestiveTheme.cardElevated,
                              child: Icon(
                                user != null
                                    ? Icons.person_rounded
                                    : Icons.login_rounded,
                                size: 15,
                                color: Colors.white,
                              ),
                            ),
                            label: Text(
                              user != null
                                  ? (isWide
                                      ? user.displayName
                                      : user.displayName.characters.first
                                          .toUpperCase())
                                  : 'Log in',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            onPressed: () => _openAuthModal(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            _ReactionChip(
                              label: '👋 Wave',
                              active: ctrl.characterReaction ==
                                  CharacterReaction.wave,
                              onTap: () => ctrl
                                  .triggerReaction(CharacterReaction.wave),
                            ),
                            const SizedBox(width: 6),
                            _ReactionChip(
                              label: '⭐ Jump',
                              active: ctrl.characterReaction ==
                                  CharacterReaction.jump,
                              onTap: () => ctrl
                                  .triggerReaction(CharacterReaction.jump),
                            ),
                            const SizedBox(width: 6),
                            _ReactionChip(
                              label: '💃 Dance',
                              active: ctrl.characterReaction ==
                                  CharacterReaction.dance,
                              onTap: () => ctrl
                                  .triggerReaction(CharacterReaction.dance),
                            ),
                            const SizedBox(width: 6),
                            _ReactionChip(
                              label: '🎉 Celebrate',
                              active: ctrl.characterReaction ==
                                  CharacterReaction.celebrate,
                              onTap: () => ctrl
                                  .triggerReaction(CharacterReaction.celebrate),
                            ),
                            const SizedBox(width: 6),
                            _ReactionChip(
                              label: '🥶 Shiver',
                              active: ctrl.characterReaction ==
                                  CharacterReaction.shiver,
                              onTap: () => ctrl
                                  .triggerReaction(CharacterReaction.shiver),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // 3. macOS-style Floating Bottom Dock (Unified Desktop & Mobile!)
              SafeArea(
                minimum: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xDC0D1F38),
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.24),
                      ),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.40),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: isOwner
                            ? <Widget>[
                                _DockIconTile(
                                  icon: Icons.landscape_rounded,
                                  label: 'Mountain',
                                  gradient: const <Color>[
                                    Color(0xFF0EA5E9),
                                    Color(0xFF0369A1),
                                  ],
                                  selected: true,
                                  onTap: () {},
                                ),
                                const SizedBox(width: 8),
                                _DockIconTile(
                                  icon: Icons.redeem_rounded,
                                  label:
                                      'Open Gifts (${ctrl.visibleGifts.length})',
                                  badgeCount: ctrl.unopenedCount,
                                  gradient: const <Color>[
                                    Color(0xFFF43F5E),
                                    Color(0xFFBE123C),
                                  ],
                                  onTap: () {
                                    showFestiveModal<void>(
                                      context: context,
                                      maxWidth: 560,
                                      builder: (_) => GiftCollectionSheet(
                                        controller: ctrl,
                                      ),
                                    );
                                  },
                                ),
                                const SizedBox(width: 8),
                                _DockIconTile(
                                  icon: Icons.auto_fix_high_rounded,
                                  label: 'Customize',
                                  gradient: const <Color>[
                                    Color(0xFF8B5CF6),
                                    Color(0xFF6D28D9),
                                  ],
                                  onTap: () {
                                    showFestiveModal<void>(
                                      context: context,
                                      maxWidth: 640,
                                      builder: (_) => CustomizeMountainSheet(
                                        controller: ctrl,
                                      ),
                                    );
                                  },
                                ),
                                const SizedBox(width: 8),
                                _DockIconTile(
                                  icon: Icons.qr_code_2_rounded,
                                  label: 'Share',
                                  gradient: const <Color>[
                                    Color(0xFF10B981),
                                    Color(0xFF047857),
                                  ],
                                  onTap: () {
                                    showDialog<void>(
                                      context: context,
                                      builder: (_) => ShareMountainDialog(
                                        controller: ctrl,
                                      ),
                                    );
                                  },
                                ),
                              ]
                            : <Widget>[
                                _DockIconTile(
                                  icon: Icons.card_giftcard_rounded,
                                  label:
                                      'Send Gift to ${mountain.ownerDisplayName}',
                                  gradient: const <Color>[
                                    Color(0xFFF43F5E),
                                    Color(0xFFBE123C),
                                  ],
                                  selected: true,
                                  onTap: () {
                                    showFestiveModal<void>(
                                      context: context,
                                      maxWidth: 580,
                                      builder: (_) =>
                                          SendGiftSheet(controller: ctrl),
                                    );
                                  },
                                ),
                                const SizedBox(width: 8),
                                _DockIconTile(
                                  icon: Icons.inventory_2_outlined,
                                  label: '${ctrl.visibleGifts.length} Gifts',
                                  gradient: const <Color>[
                                    Color(0xFF0EA5E9),
                                    Color(0xFF0369A1),
                                  ],
                                  onTap: () {
                                    showFestiveModal<void>(
                                      context: context,
                                      maxWidth: 560,
                                      builder: (_) => GiftCollectionSheet(
                                        controller: ctrl,
                                      ),
                                    );
                                  },
                                ),
                                if (user == null) ...<Widget>[
                                  const SizedBox(width: 8),
                                  _DockIconTile(
                                    icon: Icons.auto_awesome_rounded,
                                    label: 'Build Mine',
                                    gradient: const <Color>[
                                      Color(0xFF8B5CF6),
                                      Color(0xFF6D28D9),
                                    ],
                                    onTap: () => _openAuthModal(signUp: true),
                                  ),
                                ],
                              ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CharacterSetupScreen extends StatefulWidget {
  const _CharacterSetupScreen({
    required this.controller,
    required this.mountain,
    required this.gifts,
    required this.onComplete,
  });

  final GiftMountainController controller;
  final GiftMountain mountain;
  final List<GiftItem> gifts;
  final VoidCallback onComplete;

  @override
  State<_CharacterSetupScreen> createState() => _CharacterSetupScreenState();
}

class _CharacterSetupScreenState extends State<_CharacterSetupScreen> {
  late String _selectedCharacterId;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _selectedCharacterId =
        widget.mountain.characterCustomization.characterId;
  }

  Future<void> _saveAndContinue(CharacterAsset character) async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final current = widget.controller.activeMountain;
      if (current == null) {
        throw StateError('Your Gift Mountain is still loading. Try again.');
      }
      await widget.controller.saveMountainCustomization(
        current.copyWith(
          characterCustomization: current.characterCustomization.copyWith(
            characterId: character.id,
            bodyColorHex: character.defaultColorHex,
          ),
        ),
      );
      if (mounted) widget.onComplete();
    } catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = error.toString().replaceFirst('Bad state: ', '');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final characters = widget.controller.availableCharacters
        .where((character) => character.isAvailable)
        .toList();
    final selected = characters.firstWhere(
      (character) => character.id == _selectedCharacterId,
      orElse: () => characters.first,
    );
    final previewMountain = widget.mountain.copyWith(
      characterCustomization:
          widget.mountain.characterCustomization.copyWith(
        characterId: selected.id,
        bodyColorHex: selected.defaultColorHex,
      ),
    );

    return Scaffold(
      backgroundColor: const Color(0xFFD8E9EC),
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Row(
                children: <Widget>[
                  const Expanded(
                    child: Text(
                      'ONE-TIME CHARACTER SETUP',
                      style: TextStyle(
                        color: Color(0xFFB17835),
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.3,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _saving ? null : widget.onComplete,
                    child: const Text('Skip'),
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: Column(
                children: <Widget>[
                  Text(
                    'Choose your 3D character',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFF17394C),
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.8,
                    ),
                  ),
                  SizedBox(height: 5),
                  Text(
                    'Saved to your profile — next time you log in you go straight to your mountain.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFF66808B),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 5,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: GiftMountain3DScene(
                  key: ValueKey<String>(selected.id),
                  glbLoader: widget.controller.glbLoader,
                  mountain: previewMountain,
                  gifts: widget.gifts,
                  reaction: CharacterReaction.wave,
                ),
              ),
            ),
            Expanded(
              flex: 4,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: GridView.builder(
                  itemCount: characters.length,
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    childAspectRatio: 0.9,
                  ),
                  itemBuilder: (context, index) {
                    final character = characters[index];
                    final isSelected = character.id == selected.id;
                    return Material(
                      color: isSelected
                          ? const Color(0xFFFFF8E8)
                          : Colors.white.withValues(alpha: 0.76),
                      borderRadius: BorderRadius.circular(15),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(15),
                        onTap: _saving
                            ? null
                            : () => setState(
                                  () => _selectedCharacterId = character.id,
                                ),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(15),
                            border: Border.all(
                              color: isSelected
                                  ? const Color(0xFFE0AD4B)
                                  : Colors.white.withValues(alpha: 0.8),
                              width: isSelected ? 2 : 1,
                            ),
                          ),
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Text(
                                  character.previewEmoji,
                                  style: const TextStyle(fontSize: 28),
                                ),
                                const SizedBox(height: 4),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 3,
                                  ),
                                  child: Text(
                                    character.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Color(0xFF31566A),
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Text(
                  _error!,
                  style: const TextStyle(color: Colors.redAccent, fontSize: 12),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
              child: FilledButton.icon(
                onPressed:
                    _saving ? null : () => _saveAndContinue(selected),
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.arrow_forward_rounded),
                label: Text(
                  _saving ? 'Saving profile...' : 'Save & Continue with ${selected.name}',
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: FestiveTheme.cranberry,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(49),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DockIconTile extends StatelessWidget {
  const _DockIconTile({
    required this.icon,
    required this.label,
    required this.gradient,
    required this.onTap,
    this.badgeCount = 0,
    this.selected = false,
  });

  final IconData icon;
  final String label;
  final List<Color> gradient;
  final VoidCallback onTap;
  final int badgeCount;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Stack(
              clipBehavior: Clip.none,
              children: <Widget>[
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: gradient,
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.25),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Icon(icon, size: 22, color: Colors.white),
                ),
                if (badgeCount > 0)
                  Positioned(
                    top: -4,
                    right: -4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: FestiveTheme.starlightGold,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: FestiveTheme.midnightBg,
                          width: 1.5,
                        ),
                      ),
                      child: Text(
                        '$badgeCount',
                        style: const TextStyle(
                          color: Colors.black,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: selected
                    ? FestiveTheme.starlightGold
                    : FestiveTheme.snowWhite,
              ),
            ),
            const SizedBox(height: 2),
            Container(
              width: 4,
              height: 4,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? FestiveTheme.starlightGold : Colors.transparent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReactionChip extends StatelessWidget {
  const _ReactionChip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active
          ? FestiveTheme.cranberry.withValues(alpha: 0.90)
          : const Color(0xC20D1F38),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 38),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: active
                  ? FestiveTheme.starlightGold
                  : Colors.white.withValues(alpha: 0.22),
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );
  }
}
