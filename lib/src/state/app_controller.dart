import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/catalog_data.dart';
import '../data/gift_mountain_repository.dart';
import '../models/gift_mountain_models.dart';
import '../three_d/glb_loader.dart';

/// Central reactive controller managing user session, active Gift Mountain
/// stream, real-time gifts, character reactions, visitor preview mode, and
/// admin asset/moderation state.
class GiftMountainController extends ChangeNotifier {
  GiftMountainController({
    required this.repository,
    required this.glbLoader,
    String initialSlug = 'klint',
  }) : _activeSlug = initialSlug {
    _init();
  }

  final GiftMountainRepository repository;
  final GlbLoader glbLoader;

  AppUser? _currentUser;
  GiftMountain? _activeMountain;
  List<GiftItem> _gifts = const <GiftItem>[];
  List<ModerationReport> _reports = const <ModerationReport>[];
  Map<String, bool> _assetAvailability = const <String, bool>{};

  String _activeSlug;
  bool _previewAsVisitor = false;
  bool _isLoading = true;
  CharacterReaction _characterReaction = CharacterReaction.idle;
  GiftItem? _highlightedGift;
  DateTime? _lastGiftSentAt;
  String? _santaBubbleMessage;

  StreamSubscription<AppUser?>? _userSub;
  StreamSubscription<GiftMountain?>? _mountainSub;
  StreamSubscription<List<GiftItem>>? _giftsSub;
  StreamSubscription<List<ModerationReport>>? _reportsSub;
  StreamSubscription<Map<String, bool>>? _availSub;
  Timer? _reactionResetTimer;

  AppUser? get currentUser => _currentUser;
  GiftMountain? get activeMountain => _activeMountain;
  List<GiftItem> get allGifts => _gifts;
  List<GiftItem> get visibleGifts =>
      _gifts.where((g) => !g.isArchived).toList();
  List<GiftItem> get archivedGifts =>
      _gifts.where((g) => g.isArchived).toList();
  int get unopenedCount =>
      visibleGifts.where((g) => !g.isOpened).length;

  List<ModerationReport> get reports => _reports;
  int get pendingReportCount =>
      _reports.where((r) => r.status == ReportStatus.pending).length;

  String get activeSlug => _activeSlug;
  bool get isLoading => _isLoading;
  bool get previewAsVisitor => _previewAsVisitor;
  CharacterReaction get characterReaction => _characterReaction;
  GiftItem? get highlightedGift => _highlightedGift;
  String? get santaBubbleMessage => _santaBubbleMessage;

  /// True when the signed-in user owns the currently viewed mountain and hasn't
  /// toggled "Visitor Preview" mode.
  bool get isOwnerOfActiveMountain {
    if (_previewAsVisitor) return false;
    if (_currentUser == null || _activeMountain == null) return false;
    return _currentUser!.userId == _activeMountain!.ownerId ||
        _currentUser!.isAdmin;
  }

  List<CharacterAsset> get availableCharacters =>
      GiftMountainCatalog.defaultCharacters
          .map(
            (c) => c.copyWith(
              isAvailable: _assetAvailability['char:${c.id}'] ?? c.isAvailable,
            ),
          )
          .toList();

  List<GiftAsset> get availableGifts => GiftMountainCatalog.defaultGifts
      .map(
        (g) => g.copyWith(
          isAvailable: _assetAvailability['gift:${g.id}'] ?? g.isAvailable,
        ),
      )
      .toList();

  List<EnvironmentPreset> get availableEnvironments =>
      GiftMountainCatalog.defaultEnvironments
          .map(
            (e) => e.copyWith(
              isAvailable: _assetAvailability['env:${e.id}'] ?? e.isAvailable,
            ),
          )
          .toList();

  Future<void> _init() async {
    // Preload core environment & character .glb models in parallel
    unawaited(_preloadEssentialGlbs());

    _userSub = repository.watchCurrentUser().listen(
      (user) {
        final previousUserId = _currentUser?.userId;
        _currentUser = user;

        // Only admins may subscribe to the platform moderation queue
        _reportsSub?.cancel();
        if (user != null && user.isAdmin) {
          _reportsSub = repository.watchReports().listen(
            (list) {
              _reports = list;
              notifyListeners();
            },
            onError: (_) {},
          );
        } else {
          _reports = const <ModerationReport>[];
        }

        // When a user signs in (or restores session) and no mountain is loaded yet,
        // automatically open their personal Gift Mountain!
        if (user != null &&
            user.mountainSlug.isNotEmpty &&
            (_activeMountain == null || previousUserId != user.userId) &&
            (_activeMountain == null || _activeSlug == 'klint')) {
          unawaited(openMountainBySlug(user.mountainSlug));
        }

        notifyListeners();
      },
      onError: (_) {},
    );

    _availSub = repository.watchCatalogAvailability().listen(
      (map) {
        _assetAvailability = map;
        notifyListeners();
      },
      onError: (_) {},
    );

    await openMountainBySlug(_activeSlug);
  }

  Future<void> _preloadEssentialGlbs() async {
    final paths = <String>[
      'assets/models/environment/mountain_base.glb',
      'assets/models/environment/pine_tree.glb',
      'assets/models/environment/cozy_cabin.glb',
      'assets/models/environment/candy_cane_prop.glb',
      ...GiftMountainCatalog.defaultCharacters.map((c) => c.glbPath),
      ...GiftMountainCatalog.outfits.map((o) => o.glbPath),
      ...GiftMountainCatalog.accessories.map((a) => a.glbPath),
      ...GiftMountainCatalog.defaultGifts.map((g) => g.glbPath),
    ];
    try {
      await glbLoader.preloadAll(paths);
      notifyListeners();
    } catch (_) {
      // Individual widgets also load on demand if any asset wasn't preloaded
    }
  }

  Future<void> openMountainBySlug(String slug) async {
    final cleanSlug = ModerationValidator.sanitizeSlug(slug);
    _activeSlug = cleanSlug;
    _isLoading = true;
    _highlightedGift = null;
    notifyListeners();

    await _mountainSub?.cancel();
    await _giftsSub?.cancel();

    _mountainSub = repository.watchMountainBySlug(cleanSlug).listen(
      (mtn) {
        final previousId = _activeMountain?.mountainId;
        _activeMountain = mtn;
        _isLoading = false;

        if (mtn != null && _santaBubbleMessage == null) {
          _santaBubbleMessage =
              'Ho ho ho! Welcome to ${mtn.ownerDisplayName}\'s Gift Mountain! '
              'Tap a present or leave something special under the tree!';
        }

        if (mtn != null && mtn.mountainId != previousId) {
          _giftsSub?.cancel();
          _giftsSub = repository.watchGifts(mtn.mountainId).listen(
            (giftList) {
              final hadFewer =
                  _gifts.isNotEmpty && giftList.length > _gifts.length;
              _gifts = giftList;
              if (hadFewer) {
                triggerReaction(CharacterReaction.celebrate);
              }
              notifyListeners();
            },
            onError: (_) {},
          );
        } else if (mtn == null) {
          _gifts = const <GiftItem>[];
        }
        notifyListeners();
      },
      onError: (_) {
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  void setPreviewAsVisitor(bool value) {
    _previewAsVisitor = value;
    if (value && _activeMountain != null) {
      _santaBubbleMessage =
          'Ho ho ho! Viewing ${_activeMountain!.ownerDisplayName}\'s mountain '
          'just like a visiting friend — no login required to send a gift!';
      triggerReaction(CharacterReaction.wave);
    } else {
      _santaBubbleMessage = null;
    }
    notifyListeners();
  }

  void dismissSantaBubble() {
    _santaBubbleMessage = null;
    notifyListeners();
  }

  void cycleSantaDialogue() {
    if (_activeMountain == null) return;
    final name = _activeMountain!.ownerDisplayName;
    final count = visibleGifts.length;
    final lines = <String>[
      'Ho ho ho! Welcome to $name\'s Gift Mountain! Look at all $count wonderful presents!',
      'Every gift holds a warm holiday message, memory, or joke for $name!',
      'Tip: Drag to orbit around the 3D snowy mountain, pinch or scroll to zoom!',
      'Would you like to wrap a special 3D Christmas gift for $name today?',
    ];
    final idx = lines.indexOf(_santaBubbleMessage ?? '');
    _santaBubbleMessage = lines[(idx + 1) % lines.length];
    notifyListeners();
  }

  void triggerReaction(
    CharacterReaction reaction, {
    Duration duration = const Duration(milliseconds: 2800),
  }) {
    _reactionResetTimer?.cancel();
    _characterReaction = reaction;
    notifyListeners();
    if (reaction != CharacterReaction.idle) {
      _reactionResetTimer = Timer(duration, () {
        _characterReaction = CharacterReaction.idle;
        notifyListeners();
      });
    }
  }

  void setHighlightedGift(GiftItem? gift) {
    _highlightedGift = gift;
    if (gift != null) {
      triggerReaction(CharacterReaction.openGift);
    }
    notifyListeners();
  }

  Future<String?> submitVisitorGift({
    required GiftAsset giftAsset,
    required String accentColorHex,
    required String senderName,
    required bool isAnonymous,
    required String messageCategory,
    required String message,
  }) async {
    final mtn = _activeMountain;
    if (mtn == null) return 'Gift Mountain not found.';

    final validationError = ModerationValidator.validateGiftSubmission(
      privacy: mtn.privacySettings,
      senderName: senderName,
      isAnonymous: isAnonymous,
      message: message,
      lastSubmissionAt: _lastGiftSentAt,
    );
    if (validationError != null) {
      return validationError;
    }

    final created = await repository.sendGift(
      mountain: mtn,
      giftAsset: giftAsset,
      accentColorHex: accentColorHex,
      senderName: senderName,
      isAnonymous: isAnonymous,
      messageCategory: messageCategory,
      message: message,
    );
    _lastGiftSentAt = DateTime.now();
    _highlightedGift = created;
    _santaBubbleMessage =
        'Ho ho ho! Special delivery from ${created.displaySender}! '
        'Watch ${mtn.ownerDisplayName}\'s Gift Mountain grow!';
    triggerReaction(
      CharacterReaction.celebrate,
      duration: const Duration(seconds: 4),
    );
    notifyListeners();
    return null;
  }

  Future<void> openGift(GiftItem gift) async {
    _highlightedGift = gift;
    triggerReaction(CharacterReaction.openGift);
    notifyListeners();
    if (!gift.isOpened && isOwnerOfActiveMountain) {
      await repository.markGiftOpened(
        mountainId: gift.mountainId,
        giftId: gift.giftId,
      );
    }
  }

  Future<void> saveMountainCustomization(GiftMountain updated) async {
    final saved = await repository.saveMountain(updated);
    _activeMountain = saved;
    if (saved.uniqueSlug != _activeSlug) {
      await openMountainBySlug(saved.uniqueSlug);
    }
    triggerReaction(CharacterReaction.jump);
    notifyListeners();
  }

  String shareableUrlFor(GiftMountain mountain) {
    final base = Uri.base;
    if (kIsWeb && (base.scheme == 'http' || base.scheme == 'https')) {
      return '${base.origin}/mountain/#/m/${mountain.uniqueSlug}';
    }
    return 'https://gifting-app-a790f.web.app/mountain/#/m/${mountain.uniqueSlug}';
  }

  @override
  void dispose() {
    _reactionResetTimer?.cancel();
    _userSub?.cancel();
    _mountainSub?.cancel();
    _giftsSub?.cancel();
    _reportsSub?.cancel();
    _availSub?.cancel();
    super.dispose();
  }
}
