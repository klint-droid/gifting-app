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
  bool _showMobileLanding = true;
  bool _showCharacterSetup = false;

  static final GiftMountain _showcaseMountain = GiftMountain(
    mountainId: 'showcase',
    ownerId: 'showcase',
    ownerDisplayName: 'Gift Mountain',
    uniqueSlug: 'welcome',
    title: 'Gift Mountain',
    welcomeNote: 'A mountain of gifts. A world of memories.',
    environmentSettings: const EnvironmentSettings(
      environmentId: 'classic_village',
      snowIntensity: 0.72,
      treeDensity: 7,
      santaHostEnabled: true,
      showCabin: true,
    ),
    characterCustomization: const CharacterCustomization(
      characterId: 'elf',
      bodyColorHex: '#299E5C',
      outfitId: 'outfit_scarf',
      accessoryIds: <String>['acc_santa_hat'],
    ),
    privacySettings: const MountainPrivacySettings(),
    createdAt: DateTime(2026, 12, 1),
    updatedAt: DateTime(2026, 12, 1),
  );

  static final List<GiftItem> _showcaseGifts = <GiftItem>[
    GiftItem(
      giftId: 'sc_1',
      mountainId: 'showcase',
      senderName: 'Maya',
      isAnonymous: false,
      giftType: 'present_classic',
      giftAssetPath: 'assets/models/gifts/present_classic.glb',
      accentColorHex: '#DC2626',
      messageCategory: 'Christmas Greeting',
      message: 'Merry Christmas!',
      isOpened: false,
      isArchived: false,
      position: const GiftPosition3D(x: -0.52, y: 0.24, z: 0.92, rotationY: 0.4),
      createdAt: DateTime(2026, 12, 1),
    ),
    GiftItem(
      giftId: 'sc_2',
      mountainId: 'showcase',
      senderName: 'Leo',
      isAnonymous: false,
      giftType: 'snow_globe',
      giftAssetPath: 'assets/models/gifts/snow_globe.glb',
      accentColorHex: '#0EA5E9',
      messageCategory: 'Warm Wish',
      message: 'Happy Holidays!',
      isOpened: true,
      isArchived: false,
      position: const GiftPosition3D(x: 0.48, y: 0.22, z: 0.88, rotationY: 1.2),
      createdAt: DateTime(2026, 12, 1),
    ),
    GiftItem(
      giftId: 'sc_3',
      mountainId: 'showcase',
      senderName: 'Sofia',
      isAnonymous: false,
      giftType: 'golden_star_box',
      giftAssetPath: 'assets/models/gifts/golden_star_box.glb',
      accentColorHex: '#7E22CE',
      messageCategory: 'Favorite Memory',
      message: 'Best memories!',
      isOpened: false,
      isArchived: false,
      position: const GiftPosition3D(x: 0.02, y: 0.48, z: 0.52, rotationY: 0.8),
      createdAt: DateTime(2026, 12, 1),
    ),
    GiftItem(
      giftId: 'sc_4',
      mountainId: 'showcase',
      senderName: 'Noah',
      isAnonymous: false,
      giftType: 'teddy_bear',
      giftAssetPath: 'assets/models/gifts/teddy_bear.glb',
      accentColorHex: '#B45309',
      messageCategory: 'Friendship Note',
      message: 'Warm hugs!',
      isOpened: true,
      isArchived: false,
      position: const GiftPosition3D(x: -0.25, y: 0.14, z: 1.32, rotationY: -0.3),
      createdAt: DateTime(2026, 12, 1),
    ),
  ];

  @override
  void initState() {
    super.initState();
    if (widget.controller.activeSlug != widget.slug) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        widget.controller.openMountainBySlug(widget.slug);
      });
    }
  }

  @override
  void didUpdateWidget(covariant MountainWorldScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.slug != widget.slug &&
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
              _showMobileLanding = false;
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
        final isDesktop = MediaQuery.sizeOf(context).width >= 980;

        // Keep the browser URL bar synced when auto-healing/switching to the owner's handle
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
                    'Preparing snowy 3D Gift Mountain...',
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

        if (!isWide &&
            ctrl.currentUser == null &&
            ctrl.activeSlug == 'klint' &&
            _showMobileLanding &&
            !_showCharacterSetup) {
          final showcase = mountain ?? _showcaseMountain;
          return _MobileWelcomeScreen(
            controller: ctrl,
            mountain: showcase,
            gifts: mountain == null ? _showcaseGifts : ctrl.visibleGifts,
            onLogIn: () => _openAuthModal(),
            onGetStarted: () => _openAuthModal(signUp: true),
            onExplore: () => setState(() => _showMobileLanding = false),
          );
        }

        if (_showCharacterSetup && mountain != null) {
          return _MobileCharacterSetupScreen(
            controller: ctrl,
            mountain: mountain,
            gifts: ctrl.visibleGifts,
            onComplete: () => setState(() => _showCharacterSetup = false),
          );
        }

        // WELCOME / UNCLAIMED MOUNTAIN LANDING WITH LIVE 3D CHRISTMAS BACKDROP
        if (mountain == null) {
          final isDefaultLanding = ctrl.activeSlug == 'klint';
          return Scaffold(
            body: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                // Live 3D winter wonderland backdrop so the screen is never a blank void
                IgnorePointer(
                  child: GiftMountain3DScene(
                    glbLoader: ctrl.glbLoader,
                    mountain: _showcaseMountain,
                    gifts: _showcaseGifts,
                    reaction: CharacterReaction.wave,
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      radius: 0.95,
                      colors: <Color>[
                        const Color(0xCC0A192F),
                        const Color(0x990A192F),
                      ],
                    ),
                  ),
                ),
                SafeArea(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 520),
                        child: Container(
                          padding: const EdgeInsets.all(30),
                          decoration: BoxDecoration(
                            color: const Color(0xEB112240),
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.18),
                            ),
                            boxShadow: <BoxShadow>[
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.45),
                                blurRadius: 32,
                                offset: const Offset(0, 14),
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Container(
                                width: 68,
                                height: 68,
                                decoration: BoxDecoration(
                                  color: FestiveTheme.cranberry
                                      .withValues(alpha: 0.22),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: FestiveTheme.starlightGold
                                        .withValues(alpha: 0.65),
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: const Text(
                                  '🎄',
                                  style: TextStyle(fontSize: 34),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                user != null
                                    ? 'Welcome, ${user.displayName}!'
                                    : (isDefaultLanding
                                        ? 'Gift Mountain'
                                        : 'Mountain "/m/${ctrl.activeSlug}" Not Found'),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                user != null
                                    ? (isDefaultLanding
                                        ? 'You are signed in! Launch your personal 3D Christmas world to customize your character and share your link with friends.'
                                        : 'No mountain exists at "/m/${ctrl.activeSlug}" yet. Jump straight to your personal Gift Mountain or search public worlds.')
                                    : (isDefaultLanding
                                        ? 'Create your personalized 3D Christmas world, customize a cute holiday character, and share your link so friends can leave virtual gifts with warm memories!'
                                        : 'Double-check your friend\'s sharing link, or create your own 3D Gift Mountain in seconds.'),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: FestiveTheme.frostMuted,
                                  fontSize: 15,
                                  height: 1.5,
                                ),
                              ),
                              const SizedBox(height: 24),
                              if (user != null) ...<Widget>[
                                SizedBox(
                                  width: double.infinity,
                                  child: FilledButton.icon(
                                    onPressed: _launchingMountain
                                        ? null
                                        : () =>
                                            _launchSignedInUserMountain(user),
                                    icon: _launchingMountain
                                        ? const SizedBox(
                                            width: 18,
                                            height: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : const Icon(Icons.landscape_rounded),
                                    label: Text(
                                      _launchingMountain
                                          ? 'Preparing Your 3D Mountain...'
                                          : 'Open My Gift Mountain',
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 10,
                                  runSpacing: 10,
                                  alignment: WrapAlignment.center,
                                  children: <Widget>[
                                    OutlinedButton.icon(
                                      onPressed:
                                          _openVisitAnotherMountainDialog,
                                      icon: const Icon(Icons.search_rounded),
                                      label: const Text('Explore Mountains'),
                                    ),
                                    OutlinedButton.icon(
                                      onPressed: () => _openAuthModal(),
                                      icon: const Icon(Icons.person_rounded),
                                      label: const Text('Account Settings'),
                                    ),
                                  ],
                                ),
                              ] else ...<Widget>[
                                SizedBox(
                                  width: double.infinity,
                                  child: FilledButton.icon(
                                    onPressed: () =>
                                        _openAuthModal(signUp: true),
                                    icon:
                                        const Icon(Icons.auto_awesome_rounded),
                                    label: const Text(
                                      'Create Your Gift Mountain',
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 10,
                                  runSpacing: 10,
                                  alignment: WrapAlignment.center,
                                  children: <Widget>[
                                    OutlinedButton.icon(
                                      onPressed: () =>
                                          _openAuthModal(signUp: false),
                                      icon: const Icon(Icons.login_rounded),
                                      label: const Text('Sign In'),
                                    ),
                                    OutlinedButton.icon(
                                      onPressed:
                                          _openVisitAnotherMountainDialog,
                                      icon: const Icon(Icons.search_rounded),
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
                  ),
                ),
                if (!isWide)
                  SafeArea(
                    minimum: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Container(
                        constraints: const BoxConstraints(maxWidth: 520),
                        height: 68,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xF20A192F),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.18),
                          ),
                          boxShadow: <BoxShadow>[
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.38),
                              blurRadius: 18,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: <Widget>[
                            _MobileNavItem(
                              icon: Icons.landscape_rounded,
                              label: 'Mountain',
                              selected: true,
                              onTap: () {},
                            ),
                            _MobileNavItem(
                              icon: Icons.redeem_rounded,
                              label: 'Gifts',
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
                            _MobileNavItem(
                              icon: Icons.face_retouching_natural_rounded,
                              label: 'Character',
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
                            _MobileNavItem(
                              icon: Icons.settings_outlined,
                              label: 'Settings',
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
                          ],
                        ),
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
              // 1. Full-screen interactive 3D .glb Christmas World
              GiftMountain3DScene(
                glbLoader: ctrl.glbLoader,
                mountain: mountain,
                gifts: ctrl.visibleGifts,
                reaction: ctrl.characterReaction,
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
                onCharacterTap: () {
                  const cycle = <CharacterReaction>[
                    CharacterReaction.wave,
                    CharacterReaction.jump,
                    CharacterReaction.dance,
                    CharacterReaction.celebrate,
                    CharacterReaction.shiver,
                  ];
                  final next = cycle[
                      (cycle.indexOf(ctrl.characterReaction) + 1) %
                          cycle.length];
                  ctrl.triggerReaction(next);
                },
                onSantaTap: ctrl.cycleSantaDialogue,
              ),

              if (isDesktop)
                SafeArea(
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(18, 92, 0, 0),
                      child: Container(
                        width: 230,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xDB0A192F),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.18),
                          ),
                          boxShadow: <BoxShadow>[
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.30),
                              blurRadius: 18,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            const Text(
                              'GIFT MOUNTAIN',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.4,
                                color: FestiveTheme.starlightGold,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              mountain.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              '${ctrl.visibleGifts.length} gifts received',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${ctrl.unopenedCount} unopened',
                              style: const TextStyle(
                                fontSize: 13,
                                color: FestiveTheme.frostMuted,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: <Widget>[
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                    color: FestiveTheme.pineGreen,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 7),
                                const Text(
                                  'Mountain is ready',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: FestiveTheme.frostMuted,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

              // 2. Centered Top Navigation & Reaction Header
              SafeArea(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1180),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xD80A192F),
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.20),
                              ),
                              boxShadow: <BoxShadow>[
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.28),
                                  blurRadius: 16,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Row(
                              children: <Widget>[
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: <Color>[
                                        FestiveTheme.cranberry,
                                        Color(0xFFB91C1C),
                                      ],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    borderRadius: BorderRadius.circular(13),
                                  ),
                                  alignment: Alignment.center,
                                  child: const Text(
                                    'GM',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(10),
                                    onTap: _openVisitAnotherMountainDialog,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 2,
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: <Widget>[
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: <Widget>[
                                              Flexible(
                                                child: Text(
                                                  mountain.title,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                              const Icon(
                                                Icons
                                                    .keyboard_arrow_down_rounded,
                                                size: 18,
                                                color:
                                                    FestiveTheme.starlightGold,
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                if (isDesktop) ...<Widget>[
                                  _TopNavItem(
                                    label: 'Mountain',
                                    icon: Icons.landscape_rounded,
                                    selected: true,
                                    onTap: () {},
                                  ),
                                  _TopNavItem(
                                    label: 'Gifts',
                                    icon: Icons.redeem_rounded,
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
                                  _TopNavItem(
                                    label: 'Character',
                                    icon: Icons.face_retouching_natural_rounded,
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
                                  _TopNavItem(
                                    label: 'Customize',
                                    icon: Icons.auto_fix_high_rounded,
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
                                ],
                                IconButton(
                                  tooltip: 'Notifications',
                                  onPressed: () {},
                                  icon: const Badge(
                                    isLabelVisible: false,
                                    child: Icon(Icons.notifications_none_rounded),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                if (user != null &&
                                    (user.userId == mountain.ownerId ||
                                        user.isAdmin))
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
                                      isLabelVisible:
                                          ctrl.pendingReportCount > 0,
                                      label: Text('${ctrl.pendingReportCount}'),
                                      child: IconButton(
                                        tooltip: 'Admin Dashboard',
                                        constraints: const BoxConstraints(
                                          minWidth: 44,
                                          minHeight: 44,
                                        ),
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
                                // Clear Account / Sign-In button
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
                                        : 'Sign In',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  onPressed: () => _openAuthModal(),
                                ),
                              ],
                            ),
                          ),

                          // Character Reaction Pills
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
                                  onTap: () => ctrl.triggerReaction(
                                    CharacterReaction.celebrate,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                _ReactionChip(
                                  label: '🥶 Shiver',
                                  active: ctrl.characterReaction ==
                                      CharacterReaction.shiver,
                                  onTap: () => ctrl.triggerReaction(
                                    CharacterReaction.shiver,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // Optional Santa Welcome Bubble
                          if (mountain.environmentSettings.santaHostEnabled &&
                              ctrl.santaBubbleMessage != null) ...<Widget>[
                            const SizedBox(height: 8),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 560),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xDE112240),
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: FestiveTheme.starlightGold
                                        .withValues(alpha: 0.50),
                                  ),
                                ),
                                child: Row(
                                  children: <Widget>[
                                    const Text(
                                      '🎅',
                                      style: TextStyle(fontSize: 24),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: GestureDetector(
                                        onTap: ctrl.cycleSantaDialogue,
                                        child: Text(
                                          ctrl.santaBubbleMessage!,
                                          style: const TextStyle(
                                            fontSize: 13.5,
                                            height: 1.35,
                                          ),
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Dismiss Santa message',
                                      visualDensity: VisualDensity.compact,
                                      onPressed: ctrl.dismissSantaBubble,
                                      icon: const Icon(
                                        Icons.close_rounded,
                                        size: 18,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // 3. Centered Bottom Action Dock
              if (isWide)
                SafeArea(
                  child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 740),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xE00D1F38),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.20),
                          ),
                          boxShadow: <BoxShadow>[
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.35),
                              blurRadius: 20,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: isOwner
                              ? <Widget>[
                                  Badge(
                                    isLabelVisible: ctrl.unopenedCount > 0,
                                    label: Text('${ctrl.unopenedCount} new'),
                                    backgroundColor: FestiveTheme.starlightGold,
                                    textColor: Colors.black,
                                    child: FilledButton.icon(
                                      onPressed: () {
                                        showFestiveModal<void>(
                                          context: context,
                                          maxWidth: 560,
                                          builder: (_) => GiftCollectionSheet(
                                            controller: ctrl,
                                          ),
                                        );
                                      },
                                      icon: const Icon(Icons.redeem_rounded),
                                      label: Text(
                                        'Open Gifts (${ctrl.visibleGifts.length})',
                                      ),
                                    ),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: () {
                                      showFestiveModal<void>(
                                        context: context,
                                        maxWidth: 640,
                                        builder: (_) => CustomizeMountainSheet(
                                          controller: ctrl,
                                        ),
                                      );
                                    },
                                    icon: const Icon(
                                      Icons.auto_fix_high_rounded,
                                    ),
                                    label: const Text('Customize 3D'),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: () {
                                      showDialog<void>(
                                        context: context,
                                        builder: (_) => ShareMountainDialog(
                                          controller: ctrl,
                                        ),
                                      );
                                    },
                                    icon: const Icon(Icons.qr_code_2_rounded),
                                    label: const Text('Share Link'),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: () {
                                      showFestiveModal<void>(
                                        context: context,
                                        maxWidth: 580,
                                        builder: (_) =>
                                            SendGiftSheet(controller: ctrl),
                                      );
                                    },
                                    icon: const Icon(
                                      Icons.card_giftcard_rounded,
                                      color: FestiveTheme.starlightGold,
                                    ),
                                    label: const Text('Send Gift'),
                                  ),
                                ]
                              : <Widget>[
                                  FilledButton.icon(
                                    onPressed: () {
                                      showFestiveModal<void>(
                                        context: context,
                                        maxWidth: 580,
                                        builder: (_) =>
                                            SendGiftSheet(controller: ctrl),
                                      );
                                    },
                                    icon:
                                        const Icon(Icons.card_giftcard_rounded),
                                    label: Text(
                                      'Send Gift to ${mountain.ownerDisplayName}',
                                    ),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: () {
                                      showFestiveModal<void>(
                                        context: context,
                                        maxWidth: 560,
                                        builder: (_) => GiftCollectionSheet(
                                          controller: ctrl,
                                        ),
                                      );
                                    },
                                    icon:
                                        const Icon(Icons.inventory_2_outlined),
                                    label: Text(
                                      '${ctrl.visibleGifts.length} Gifts',
                                    ),
                                  ),
                                  if (user == null)
                                    OutlinedButton.icon(
                                      onPressed: () =>
                                          _openAuthModal(signUp: true),
                                      icon: const Icon(
                                        Icons.auto_awesome_rounded,
                                      ),
                                      label: const Text('Build Mine'),
                                    ),
                                ],
                        ),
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

class _MobileWelcomeScreen extends StatelessWidget {
  const _MobileWelcomeScreen({
    required this.controller,
    required this.mountain,
    required this.gifts,
    required this.onLogIn,
    required this.onGetStarted,
    required this.onExplore,
  });

  final GiftMountainController controller;
  final GiftMountain mountain;
  final List<GiftItem> gifts;
  final VoidCallback onLogIn;
  final VoidCallback onGetStarted;
  final VoidCallback onExplore;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFD8E9EC),
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          GiftMountain3DScene(
            glbLoader: controller.glbLoader,
            mountain: mountain,
            gifts: gifts,
            reaction: CharacterReaction.wave,
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: <double>[0, 0.30, 0.56, 1],
                colors: <Color>[
                  Color(0xEED8E9EC),
                  Color(0xC6D8E9EC),
                  Color(0x66D8E9EC),
                  Color(0xFFD8E9EC),
                ],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(13),
                        child: Image.asset(
                          'assets/app_icon.png',
                          width: 43,
                          height: 43,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'Gift Mountain',
                          style: TextStyle(
                            color: Color(0xFF17394C),
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: onLogIn,
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFF31566A),
                          backgroundColor: Colors.white.withValues(alpha: 0.72),
                          padding: const EdgeInsets.symmetric(horizontal: 15),
                        ),
                        child: const Text('Log in'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),
                  const Text(
                    'A WORLD OF WINTER MAGIC',
                    style: TextStyle(
                      color: Color(0xFFB17835),
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Your Christmas.\nYour character.\nYour Gift Mountain.',
                    style: TextStyle(
                      color: Color(0xFF17394C),
                      fontSize: 34,
                      height: 1.02,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -1.2,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Create a little holiday world, then invite friends to fill it with gifts and warm messages.',
                    style: TextStyle(
                      color: const Color(0xFF31566A).withValues(alpha: 0.84),
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                  const Spacer(),
                  FilledButton.icon(
                    onPressed: onGetStarted,
                    icon: const Icon(Icons.auto_awesome_rounded),
                    label: const Text('Create my Gift Mountain'),
                    style: FilledButton.styleFrom(
                      backgroundColor: FestiveTheme.cranberry,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(52),
                      elevation: 3,
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: onExplore,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF31566A),
                      backgroundColor: Colors.white.withValues(alpha: 0.72),
                      minimumSize: const Size.fromHeight(48),
                      side: BorderSide(
                        color: const Color(0xFF31566A).withValues(alpha: 0.18),
                      ),
                    ),
                    child: const Text('Explore the demo'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MobileCharacterSetupScreen extends StatefulWidget {
  const _MobileCharacterSetupScreen({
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
  State<_MobileCharacterSetupScreen> createState() =>
      _MobileCharacterSetupScreenState();
}

class _MobileCharacterSetupScreenState
    extends State<_MobileCharacterSetupScreen> {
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
          characterCustomization:
              current.characterCustomization.copyWith(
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
                  IconButton(
                    tooltip: 'Back to welcome',
                    onPressed: widget.onComplete,
                    icon: const Icon(
                      Icons.arrow_back_rounded,
                      color: Color(0xFF31566A),
                    ),
                  ),
                  const Expanded(
                    child: Center(
                      child: Text(
                        'STEP 1 OF 3',
                        style: TextStyle(
                          color: Color(0xFFB17835),
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.3,
                        ),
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
                    'Choose your character',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFF17394C),
                      fontSize: 27,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.8,
                    ),
                  ),
                  SizedBox(height: 5),
                  Text(
                    'Pick the holiday friend who will stand beside your mountain.',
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
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
              child: Row(
                children: <Widget>[
                  const Expanded(
                    child: Text(
                      'YOUR CHARACTERS',
                      style: TextStyle(
                        color: Color(0xFFB17835),
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.3,
                      ),
                    ),
                  ),
                  Text(
                    '${characters.length} available',
                    style: const TextStyle(
                      color: Color(0xFF81979F),
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 4,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: GridView.builder(
                  padding: const EdgeInsets.only(top: 5, bottom: 8),
                  itemCount: characters.length,
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    childAspectRatio: 0.88,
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
                          child: Stack(
                            children: <Widget>[
                              if (isSelected)
                                const Positioned(
                                  right: 5,
                                  top: 5,
                                  child: Icon(
                                    Icons.check_circle_rounded,
                                    size: 15,
                                    color: Color(0xFFE0AD4B),
                                  ),
                                ),
                              Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    Text(
                                      character.previewEmoji,
                                      style: const TextStyle(fontSize: 30),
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
                                          fontSize: 9,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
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
                  _saving ? 'Saving your character...' : 'Continue with ${selected.name}',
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

class _TopNavItem extends StatelessWidget {
  const _TopNavItem({
    required this.label,
    required this.icon,
    required this.onTap,
    this.selected = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: TextButton.icon(
        onPressed: onTap,
        style: TextButton.styleFrom(
          foregroundColor: selected
              ? FestiveTheme.starlightGold
              : FestiveTheme.snowWhite,
          backgroundColor: selected
              ? FestiveTheme.cranberry.withValues(alpha: 0.16)
              : Colors.transparent,
          minimumSize: const Size(82, 42),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        icon: Icon(icon, size: 18),
        label: Text(
          label,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class _MobileNavItem extends StatelessWidget {
  const _MobileNavItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final color =
        selected ? FestiveTheme.starlightGold : FestiveTheme.frostMuted;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(icon, size: 21, color: color),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: color,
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
