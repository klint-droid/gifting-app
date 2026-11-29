import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/catalog_data.dart';
import '../data/gift_mountain_repository.dart';
import '../models/gift_mountain_models.dart';
import '../three_d/glb_loader.dart';

/// Central reactive controller managing user session, saved Gift Mountain
/// restoration, real-time gifts, autonomous/triggered character reactions,
/// and landing vs personal-mountain modes.
class GiftMountainController extends ChangeNotifier {
  GiftMountainController({
    required this.repository,
    required this.glbLoader,
    String? initialSlug,
  }) : _activeSlug = initialSlug {
    _init();
  }

  final GiftMountainRepository repository;
  final GlbLoader glbLoader;

  static final GiftMountain _landingStageMountain = GiftMountain(
    mountainId: 'landing_stage',
    ownerId: 'landing_stage',
    ownerDisplayName: 'Gift Mountain',
    uniqueSlug: 'welcome',
    title: 'Gift Mountain',
    welcomeNote:
        'Create your 3D Christmas world and collect virtual presents filled with messages from friends!',
    environmentSettings: const EnvironmentSettings(
      environmentId: 'frosty_daylight',
      snowIntensity: 0.72,
      treeDensity: 5,
      santaHostEnabled: true,
      showCabin: true,
    ),
    characterCustomization: const CharacterCustomization(
      characterId: 'santa',
      bodyColorHex: '#F47280',
    ),
    privacySettings: const MountainPrivacySettings(),
    createdAt: DateTime(2026, 12, 1),
    updatedAt: DateTime(2026, 12, 1),
  );

  AppUser? _currentUser;
  GiftMountain? _activeMountain;
  List<GiftItem> _gifts = const <GiftItem>[];
  List<ModerationReport> _reports = const <ModerationReport>[];
  Map<String, bool> _assetAvailability = const <String, bool>{};

  String? _activeSlug;
  bool _previewAsVisitor = false;
  bool _isLoading = true;
  CharacterReaction _characterReaction = CharacterReaction.idle;
  int _reactionNonce = 0;
  GiftItem? _highlightedGift;
  DateTime? _lastGiftSentAt;

  StreamSubscription<AppUser?>? _userSub;
  StreamSubscription<GiftMountain?>? _mountainSub;
  StreamSubscription<List<GiftItem>>? _giftsSub;
  StreamSubscription<List<ModerationReport>>? _reportsSub;
  StreamSubscription<Map<String, bool>>? _availSub;
  Timer? _reactionResetTimer;

  AppUser? get currentUser => _currentUser;
  GiftMountain? get activeMountain => _activeMountain;

  /// Always returns a valid 3D mountain model to render on screen (either the
  /// active user/friend mountain or the live 3D landing world with 0 gifts).
  GiftMountain get stageMountain => _activeMountain ?? _landingStageMountain;

  bool get isLandingMode => _activeMountain == null;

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

  String? get activeSlug => _activeSlug;
  bool get isLoading => _isLoading;
  bool get previewAsVisitor => _previewAsVisitor;
  CharacterReaction get characterReaction => _characterReaction;
  int get reactionNonce => _reactionNonce;
  GiftItem? get highlightedGift => _highlightedGift;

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
    unawaited(_preloadEssentialGlbs());

    _availSub = repository.watchCatalogAvailability().listen(
      (map) {
        _assetAvailability = map;
        notifyListeners();
      },
      onError: (_) {},
    );

    // Wait for Firebase Auth session restoration FIRST so returning signed-in
    // users immediately land on their saved Gift Mountain!
    final restoredUser = await repository.waitForInitialAuth();
    _currentUser = restoredUser;

    _userSub = repository.watchCurrentUser().listen(
      (user) {
        final previousUserId = _currentUser?.userId;
        _currentUser = user;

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

        // If user just signed in (or session restored on landing) and no friend
        // mountain is currently open, jump straight to their saved mountain!
        if (user != null &&
            user.mountainSlug.isNotEmpty &&
            (_activeMountain == null || previousUserId != user.userId)) {
          unawaited(openMountainBySlug(user.mountainSlug));
        } else if (user == null && previousUserId != null) {
          // Signed out: return cleanly to live 3D landing overlay mode
          enterLandingMode();
        }

        notifyListeners();
      },
      onError: (_) {},
    );

    if (_activeSlug != null && _activeSlug!.isNotEmpty) {
      await openMountainBySlug(_activeSlug!);
    } else if (restoredUser != null && restoredUser.mountainSlug.isNotEmpty) {
      await openMountainBySlug(restoredUser.mountainSlug);
    } else {
      _isLoading = false;
      notifyListeners();
    }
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
    } catch (_) {}
  }

  void enterLandingMode() {
    _mountainSub?.cancel();
    _giftsSub?.cancel();
    _activeSlug = null;
    _activeMountain = null;
    _gifts = const <GiftItem>[];
    _highlightedGift = null;
    _previewAsVisitor = false;
    _isLoading = false;
    notifyListeners();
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

        if (mtn != null && mtn.mountainId != previousId) {
          _giftsSub?.cancel();
          _giftsSub = repository.watchGifts(mtn.mountainId).listen(
            (giftList) {
              final hadMore = giftList.length > _gifts.length;
              _gifts = giftList;
              if (hadMore && _gifts.isNotEmpty) {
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
    if (value) {
      triggerReaction(CharacterReaction.wave);
    }
    notifyListeners();
  }

  void triggerReaction(
    CharacterReaction reaction, {
    Duration duration = const Duration(milliseconds: 3200),
  }) {
    _reactionResetTimer?.cancel();
    _characterReaction = reaction;
    _reactionNonce += 1;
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
    if (mtn == null) return 'Please open a Gift Mountain first.';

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
    triggerReaction(CharacterReaction.celebrate);
    notifyListeners();
  }

  String shareableUrlFor(GiftMountain mountain) {
    final base = Uri.base;
    if (kIsWeb && (base.scheme == 'http' || base.scheme == 'https')) {
      return '${base.origin}/#/m/${mountain.uniqueSlug}';
    }
    return 'https://gifting-app-a790f.web.app/#/m/${mountain.uniqueSlug}';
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
