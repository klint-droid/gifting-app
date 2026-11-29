import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/gift_mountain_models.dart';
import 'catalog_data.dart';

/// Unified repository contract for Account Management, Gift Mountains,
/// Real-Time Gifts, Asset Catalogs, and Content Moderation.
abstract class GiftMountainRepository {
  bool get isLiveFirebase;

  /// Waits for initial auth state restoration on app boot so returning users
  /// immediately resume their saved profile & Gift Mountain without flashing onboarding.
  Future<AppUser?> waitForInitialAuth();

  Stream<AppUser?> watchCurrentUser();
  AppUser? get currentUser;

  Future<AppUser> signUp({
    required String email,
    required String password,
    required String displayName,
    required String username,
  });

  Future<AppUser> signIn({
    required String email,
    required String password,
  });

  Future<void> sendPasswordReset(String email);
  Future<void> signOut();

  Future<void> signInAsDemoRole(UserRole role);

  Future<AppUser> updateProfile({
    required String userId,
    required String displayName,
  });

  Future<bool> isSlugAvailable(String slug, {String? excludeMountainId});

  Future<GiftMountain> ensureOwnerMountain(AppUser user);
  Future<GiftMountain> saveMountain(GiftMountain mountain);

  Future<GiftMountain?> getMountainForOwner(String ownerId);
  Stream<GiftMountain?> watchMountainBySlug(String slug);
  Future<List<GiftMountain>> listPublicMountains();

  Stream<List<GiftItem>> watchGifts(String mountainId);

  Future<GiftItem> sendGift({
    required GiftMountain mountain,
    required GiftAsset giftAsset,
    required String accentColorHex,
    required String senderName,
    required bool isAnonymous,
    required String messageCategory,
    required String message,
  });

  Future<void> markGiftOpened({
    required String mountainId,
    required String giftId,
    bool isOpened = true,
  });

  Future<void> toggleGiftArchived({
    required String mountainId,
    required String giftId,
    required bool isArchived,
  });

  Future<void> deleteGift({
    required String mountainId,
    required String giftId,
  });

  Future<void> reportGift({
    required GiftMountain mountain,
    required GiftItem gift,
    required String reason,
  });

  Stream<List<ModerationReport>> watchReports();
  Future<void> resolveReport({
    required ModerationReport report,
    required bool removeGift,
  });

  Future<List<AppUser>> listUsers();
  Stream<Map<String, bool>> watchCatalogAvailability();
  Future<void> setAssetAvailability({
    required String assetKey,
    required bool isAvailable,
  });
}

/// Production Firebase Auth + Cloud Firestore implementation.
class FirestoreGiftMountainRepository implements GiftMountainRepository {
  FirestoreGiftMountainRepository({
    fb_auth.FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? fb_auth.FirebaseAuth.instance,
        _db = firestore ?? FirebaseFirestore.instance {
    _auth.authStateChanges().listen(_onFirebaseUserChanged);
  }

  final fb_auth.FirebaseAuth _auth;
  final FirebaseFirestore _db;
  final StreamController<AppUser?> _userController =
      StreamController<AppUser?>.broadcast();
  final Completer<AppUser?> _initialAuthCompleter = Completer<AppUser?>();

  AppUser? _cachedUser;
  bool _suppressAuthListener = false;

  @override
  bool get isLiveFirebase => true;

  @override
  AppUser? get currentUser => _cachedUser;

  @override
  Future<AppUser?> waitForInitialAuth() {
    if (_initialAuthCompleter.isCompleted) {
      return Future<AppUser?>.value(_cachedUser);
    }
    return _initialAuthCompleter.future.timeout(
      const Duration(seconds: 4),
      onTimeout: () => _cachedUser,
    );
  }

  static String _friendlyAuthError(Object error) {
    if (error is fb_auth.FirebaseAuthException) {
      switch (error.code) {
        case 'email-already-in-use':
          return 'An account with this email already exists. Switch to Sign In!';
        case 'invalid-email':
          return 'Please enter a valid email address.';
        case 'weak-password':
          return 'Password must be at least 6 characters long.';
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          return 'Incorrect email or password. Please check and try again.';
        case 'too-many-requests':
          return 'Too many attempts right now. Please wait a moment.';
        case 'network-request-failed':
          return 'Network error while reaching Firebase. Check your connection.';
      }
      return error.message ?? 'Authentication failed (${error.code}).';
    }
    return error.toString().replaceFirst('Bad state: ', '');
  }

  Future<void> _onFirebaseUserChanged(fb_auth.User? fbUser) async {
    if (_suppressAuthListener) return;
    if (fbUser == null) {
      _cachedUser = null;
      if (!_initialAuthCompleter.isCompleted) {
        _initialAuthCompleter.complete(null);
      }
      _userController.add(null);
      return;
    }

    try {
      // 1. Check if the user ALREADY has a saved Gift Mountain in Firestore!
      // If they do, its saved slug & displayName are the source of truth so
      // logging back in ALWAYS restores their exact profile & mountain!
      final existingMountain = await getMountainForOwner(fbUser.uid);

      final userDoc = await _db.collection('users').doc(fbUser.uid).get();
      if (userDoc.exists && userDoc.data() != null) {
        var loadedUser = AppUser.fromMap(userDoc.data()!);
        if (existingMountain != null &&
            loadedUser.mountainSlug != existingMountain.uniqueSlug) {
          loadedUser = loadedUser.copyWith(
            mountainSlug: existingMountain.uniqueSlug,
          );
          await _db.collection('users').doc(fbUser.uid).set(
                loadedUser.toMap(),
                SetOptions(merge: true),
              );
        }
        _cachedUser = loadedUser;
      } else {
        final fallbackName = existingMountain?.ownerDisplayName ??
            ((fbUser.displayName?.trim().isNotEmpty ?? false)
                ? fbUser.displayName!.trim()
                : (fbUser.email?.split('@').first ?? 'Explorer'));
        var fallbackSlug = existingMountain?.uniqueSlug ??
            ModerationValidator.sanitizeSlug(fallbackName);
        if (fallbackSlug.length < 2) fallbackSlug = 'mtn-$fallbackSlug';
        if (existingMountain == null &&
            !await isSlugAvailable(
              fallbackSlug,
              excludeMountainId: 'mtn_${fbUser.uid}',
            )) {
          fallbackSlug =
              '$fallbackSlug-${fbUser.uid.substring(0, 4).toLowerCase()}';
        }
        _cachedUser = AppUser(
          userId: fbUser.uid,
          username: fallbackSlug,
          email: fbUser.email ?? '',
          displayName: fallbackName,
          mountainSlug: fallbackSlug,
          role: UserRole.owner,
          createdAt: DateTime.now(),
        );
        await _db.collection('users').doc(fbUser.uid).set(_cachedUser!.toMap());
      }

      // 2. Ensure the mountain & its slug mapping both exist in Firestore
      final ensured = await ensureOwnerMountain(_cachedUser!);
      if (ensured.uniqueSlug != _cachedUser!.mountainSlug) {
        _cachedUser = _cachedUser!.copyWith(mountainSlug: ensured.uniqueSlug);
      }
    } catch (_) {
      // Fallback user object from Firebase Auth token if offline
      _cachedUser ??= AppUser(
        userId: fbUser.uid,
        username: ModerationValidator.sanitizeSlug(
          fbUser.displayName ?? fbUser.email?.split('@').first ?? 'explorer',
        ),
        email: fbUser.email ?? '',
        displayName: fbUser.displayName ?? 'Explorer',
        mountainSlug: ModerationValidator.sanitizeSlug(
          fbUser.displayName ?? fbUser.email?.split('@').first ?? 'explorer',
        ),
        role: UserRole.owner,
        createdAt: DateTime.now(),
      );
    }

    if (!_initialAuthCompleter.isCompleted) {
      _initialAuthCompleter.complete(_cachedUser);
    }
    _userController.add(_cachedUser);
  }

  @override
  Stream<AppUser?> watchCurrentUser() async* {
    yield _cachedUser;
    yield* _userController.stream;
  }

  @override
  Future<AppUser> signUp({
    required String email,
    required String password,
    required String displayName,
    required String username,
  }) async {
    _suppressAuthListener = true;
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final uid = cred.user!.uid;
      final cleanName = displayName.trim();
      await cred.user!.updateDisplayName(cleanName);

      final mountainId = 'mtn_$uid';
      var baseSlug = ModerationValidator.sanitizeSlug(username);
      if (baseSlug.length < 2) baseSlug = 'mtn-$baseSlug';
      if (!await isSlugAvailable(baseSlug, excludeMountainId: mountainId)) {
        baseSlug = '$baseSlug-${uid.substring(0, 4).toLowerCase()}';
      }

      final now = DateTime.now();
      final appUser = AppUser(
        userId: uid,
        username: baseSlug,
        email: email.trim(),
        displayName: cleanName,
        mountainSlug: baseSlug,
        role: UserRole.owner,
        createdAt: now,
      );

      final initialMountain = GiftMountain(
        mountainId: mountainId,
        ownerId: uid,
        ownerDisplayName: cleanName,
        uniqueSlug: baseSlug,
        title: "$cleanName's Gift Mountain",
        welcomeNote:
            'Welcome to my Christmas world! Pick a 3D gift and leave a holiday wish!',
        environmentSettings: const EnvironmentSettings(
          environmentId: 'frosty_daylight',
        ),
        characterCustomization: const CharacterCustomization(
          characterId: 'santa',
          bodyColorHex: '#F47280',
          outfitId: null,
          accessoryIds: <String>[],
        ),
        privacySettings: const MountainPrivacySettings(),
        createdAt: now,
        updatedAt: now,
      );

      final batch = _db.batch();
      batch.set(_db.collection('users').doc(uid), appUser.toMap());
      batch.set(
        _db.collection('mountains').doc(mountainId),
        initialMountain.toMap(),
      );
      batch.set(
        _db.collection('mountain_slugs').doc(baseSlug),
        <String, dynamic>{
          'mountainId': mountainId,
          'ownerId': uid,
          'updatedAt': now.toIso8601String(),
        },
      );
      await batch.commit();

      _cachedUser = appUser;
      if (!_initialAuthCompleter.isCompleted) {
        _initialAuthCompleter.complete(_cachedUser);
      }
      _userController.add(appUser);
      return appUser;
    } catch (e) {
      throw StateError(_friendlyAuthError(e));
    } finally {
      _suppressAuthListener = false;
    }
  }

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      await _onFirebaseUserChanged(cred.user);
      if (_cachedUser == null) {
        throw StateError('Unable to load your profile. Please try again.');
      }
      return _cachedUser!;
    } catch (e) {
      throw StateError(_friendlyAuthError(e));
    }
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    if (email.trim().isEmpty) {
      throw StateError('Enter your email address above first.');
    }
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } catch (e) {
      throw StateError(_friendlyAuthError(e));
    }
  }

  @override
  Future<void> signOut() async {
    await _auth.signOut();
    _cachedUser = null;
    _userController.add(null);
  }

  @override
  Future<void> signInAsDemoRole(UserRole role) async {
    throw UnsupportedError('Demo switcher is only enabled in local mode.');
  }

  @override
  Future<AppUser> updateProfile({
    required String userId,
    required String displayName,
  }) async {
    final cleanName = displayName.trim();
    if (cleanName.isEmpty) {
      throw StateError('Display name cannot be empty.');
    }
    if (_cachedUser != null && _cachedUser!.userId == userId) {
      _cachedUser = _cachedUser!.copyWith(displayName: cleanName);
      await _db.collection('users').doc(userId).set(
            _cachedUser!.toMap(),
            SetOptions(merge: true),
          );
    } else {
      await _db.collection('users').doc(userId).update({
        'displayName': cleanName,
      });
    }
    await _auth.currentUser?.updateDisplayName(cleanName);

    final existingMtn = await getMountainForOwner(userId);
    if (existingMtn != null) {
      await _db.collection('mountains').doc(existingMtn.mountainId).update({
        'ownerDisplayName': cleanName,
        'updatedAt': DateTime.now().toIso8601String(),
      });
    }

    _userController.add(_cachedUser);
    return _cachedUser!;
  }

  @override
  Future<bool> isSlugAvailable(String slug, {String? excludeMountainId}) async {
    final cleanSlug = ModerationValidator.sanitizeSlug(slug);
    if (cleanSlug.length < 2) return false;
    final slugDoc =
        await _db.collection('mountain_slugs').doc(cleanSlug).get();
    if (!slugDoc.exists) return true;
    final existingMountainId = slugDoc.data()?['mountainId'] as String?;
    return excludeMountainId != null && existingMountainId == excludeMountainId;
  }

  @override
  Future<GiftMountain> ensureOwnerMountain(AppUser user) async {
    final existing = await getMountainForOwner(user.userId);
    if (existing != null) {
      // Ensure the mountain_slugs lookup doc is also synced for existing mountains!
      final slugRef = _db.collection('mountain_slugs').doc(existing.uniqueSlug);
      final slugSnap = await slugRef.get();
      if (!slugSnap.exists) {
        await slugRef.set(<String, dynamic>{
          'mountainId': existing.mountainId,
          'ownerId': existing.ownerId,
          'updatedAt': DateTime.now().toIso8601String(),
        });
      }
      return existing;
    }

    final mountainId = 'mtn_${user.userId}';
    var preferred = ModerationValidator.sanitizeSlug(
      user.displayName.isNotEmpty ? user.displayName : user.mountainSlug,
    );
    if (preferred.length < 2) preferred = 'mtn-$preferred';
    if (!await isSlugAvailable(preferred, excludeMountainId: mountainId)) {
      preferred =
          '$preferred-${user.userId.substring(0, 4).toLowerCase()}';
    }

    final now = DateTime.now();
    final created = GiftMountain(
      mountainId: mountainId,
      ownerId: user.userId,
      ownerDisplayName: user.displayName,
      uniqueSlug: preferred,
      title: "${user.displayName}'s Gift Mountain",
      welcomeNote:
          'Welcome to my Christmas world! Pick a 3D gift and leave a holiday wish!',
      environmentSettings: const EnvironmentSettings(
        environmentId: 'frosty_daylight',
      ),
      characterCustomization: const CharacterCustomization(
        characterId: 'santa',
        bodyColorHex: '#F47280',
        outfitId: null,
        accessoryIds: <String>[],
      ),
      privacySettings: const MountainPrivacySettings(),
      createdAt: now,
      updatedAt: now,
    );
    return saveMountain(created);
  }

  @override
  Future<GiftMountain> saveMountain(GiftMountain mountain) async {
    var cleanSlug = ModerationValidator.sanitizeSlug(mountain.uniqueSlug);
    if (cleanSlug.length < 2) cleanSlug = 'mtn-$cleanSlug';
    final updated = mountain.copyWith(
      uniqueSlug: cleanSlug,
      updatedAt: DateTime.now(),
    );
    final mountainRef = _db.collection('mountains').doc(updated.mountainId);
    final existing = await mountainRef.get();
    final previousSlug =
        existing.exists ? (existing.data()?['uniqueSlug'] as String?) : null;

    final batch = _db.batch();
    batch.set(mountainRef, updated.toMap(), SetOptions(merge: true));
    if (previousSlug != null &&
        previousSlug.isNotEmpty &&
        previousSlug != cleanSlug) {
      final oldSlugSnap =
          await _db.collection('mountain_slugs').doc(previousSlug).get();
      if (oldSlugSnap.exists &&
          oldSlugSnap.data()?['ownerId'] == updated.ownerId) {
        batch.delete(_db.collection('mountain_slugs').doc(previousSlug));
      }
    }
    batch.set(
      _db.collection('mountain_slugs').doc(cleanSlug),
      <String, dynamic>{
        'mountainId': updated.mountainId,
        'ownerId': updated.ownerId,
        'updatedAt': updated.updatedAt.toIso8601String(),
      },
    );
    if (_cachedUser != null && _cachedUser!.userId == updated.ownerId) {
      _cachedUser = _cachedUser!.copyWith(mountainSlug: cleanSlug);
      batch.set(
        _db.collection('users').doc(updated.ownerId),
        _cachedUser!.toMap(),
        SetOptions(merge: true),
      );
    }
    await batch.commit();
    if (_cachedUser?.userId == updated.ownerId) {
      _userController.add(_cachedUser);
    }
    return updated;
  }

  @override
  Future<GiftMountain?> getMountainForOwner(String ownerId) async {
    final direct = await _db.collection('mountains').doc('mtn_$ownerId').get();
    if (direct.exists && direct.data() != null) {
      return GiftMountain.fromMap(direct.data()!);
    }
    final snap = await _db
        .collection('mountains')
        .where('ownerId', isEqualTo: ownerId)
        .limit(1)
        .get();
    if (snap.docs.isEmpty) return null;
    return GiftMountain.fromMap(snap.docs.first.data());
  }

  @override
  Stream<GiftMountain?> watchMountainBySlug(String slug) {
    final cleanSlug = ModerationValidator.sanitizeSlug(slug);
    final controller = StreamController<GiftMountain?>();
    StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? slugSub;
    StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? mtnSub;

    void listenMountainDoc(String mountainId) {
      mtnSub?.cancel();
      mtnSub = _db.collection('mountains').doc(mountainId).snapshots().listen(
        (mtnSnap) {
          if (!mtnSnap.exists || mtnSnap.data() == null) {
            controller.add(null);
          } else {
            controller.add(GiftMountain.fromMap(mtnSnap.data()!));
          }
        },
        onError: (_) => controller.add(null),
      );
    }

    slugSub = _db
        .collection('mountain_slugs')
        .doc(cleanSlug)
        .snapshots()
        .listen(
      (slugSnap) async {
        final mountainId = slugSnap.data()?['mountainId'] as String?;
        if (slugSnap.exists && mountainId != null && mountainId.isNotEmpty) {
          listenMountainDoc(mountainId);
          return;
        }
        // Fallback 1: if signed-in user owns this slug, stream their mountain directly
        final uid = _auth.currentUser?.uid;
        if (uid != null) {
          final ownDoc = await _db.collection('mountains').doc('mtn_$uid').get();
          if (ownDoc.exists &&
              ownDoc.data()?['uniqueSlug'] == cleanSlug) {
            listenMountainDoc('mtn_$uid');
            return;
          }
        }
        // Fallback 2: query public mountains by uniqueSlug
        try {
          final q = await _db
              .collection('mountains')
              .where('uniqueSlug', isEqualTo: cleanSlug)
              .where('privacySettings.isPublicLinkEnabled', isEqualTo: true)
              .limit(1)
              .get();
          if (q.docs.isNotEmpty) {
            listenMountainDoc(q.docs.first.id);
            return;
          }
        } catch (_) {}
        controller.add(null);
      },
      onError: (_) => controller.add(null),
    );

    controller.onCancel = () async {
      await mtnSub?.cancel();
      await slugSub?.cancel();
    };
    return controller.stream;
  }

  @override
  Future<List<GiftMountain>> listPublicMountains() async {
    final snap = await _db
        .collection('mountains')
        .where('privacySettings.isPublicLinkEnabled', isEqualTo: true)
        .limit(20)
        .get();
    return snap.docs.map((d) => GiftMountain.fromMap(d.data())).toList();
  }

  @override
  Stream<List<GiftItem>> watchGifts(String mountainId) {
    return _db
        .collection('mountains')
        .doc(mountainId)
        .collection('gifts')
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map(
          (snap) => snap.docs.map((d) => GiftItem.fromMap(d.data())).toList(),
        );
  }

  @override
  Future<GiftItem> sendGift({
    required GiftMountain mountain,
    required GiftAsset giftAsset,
    required String accentColorHex,
    required String senderName,
    required bool isAnonymous,
    required String messageCategory,
    required String message,
  }) async {
    final existingSnap = await _db
        .collection('mountains')
        .doc(mountain.mountainId)
        .collection('gifts')
        .get();
    final existingGifts =
        existingSnap.docs.map((d) => GiftItem.fromMap(d.data())).toList();
    final pos = GiftPlacementPlanner.computeNextPosition(existingGifts);

    final giftRef = _db
        .collection('mountains')
        .doc(mountain.mountainId)
        .collection('gifts')
        .doc();

    final item = GiftItem(
      giftId: giftRef.id,
      mountainId: mountain.mountainId,
      senderName: isAnonymous ? 'Anonymous' : senderName.trim(),
      isAnonymous: isAnonymous,
      giftType: giftAsset.id,
      giftAssetPath: giftAsset.glbPath,
      accentColorHex: accentColorHex,
      messageCategory: messageCategory,
      message: message.trim(),
      isOpened: false,
      isArchived: false,
      position: pos,
      createdAt: DateTime.now(),
    );

    await giftRef.set(item.toMap());
    return item;
  }

  @override
  Future<void> markGiftOpened({
    required String mountainId,
    required String giftId,
    bool isOpened = true,
  }) {
    return _db
        .collection('mountains')
        .doc(mountainId)
        .collection('gifts')
        .doc(giftId)
        .update({'isOpened': isOpened});
  }

  @override
  Future<void> toggleGiftArchived({
    required String mountainId,
    required String giftId,
    required bool isArchived,
  }) {
    return _db
        .collection('mountains')
        .doc(mountainId)
        .collection('gifts')
        .doc(giftId)
        .update({'isArchived': isArchived});
  }

  @override
  Future<void> deleteGift({
    required String mountainId,
    required String giftId,
  }) {
    return _db
        .collection('mountains')
        .doc(mountainId)
        .collection('gifts')
        .doc(giftId)
        .delete();
  }

  @override
  Future<void> reportGift({
    required GiftMountain mountain,
    required GiftItem gift,
    required String reason,
  }) async {
    final ref = _db.collection('reports').doc();
    final report = ModerationReport(
      reportId: ref.id,
      mountainId: mountain.mountainId,
      mountainSlug: mountain.uniqueSlug,
      giftId: gift.giftId,
      senderNameSnapshot: gift.displaySender,
      giftMessageSnapshot: gift.message,
      reportReason: reason.trim(),
      status: ReportStatus.pending,
      createdAt: DateTime.now(),
    );
    await ref.set(report.toMap());
  }

  @override
  Stream<List<ModerationReport>> watchReports() {
    return _db
        .collection('reports')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) =>
              snap.docs.map((d) => ModerationReport.fromMap(d.data())).toList(),
        );
  }

  @override
  Future<void> resolveReport({
    required ModerationReport report,
    required bool removeGift,
  }) async {
    final batch = _db.batch();
    batch.update(_db.collection('reports').doc(report.reportId), {
      'status':
          removeGift ? ReportStatus.removed.name : ReportStatus.dismissed.name,
    });
    if (removeGift) {
      batch.delete(
        _db
            .collection('mountains')
            .doc(report.mountainId)
            .collection('gifts')
            .doc(report.giftId),
      );
    }
    await batch.commit();
  }

  @override
  Future<List<AppUser>> listUsers() async {
    final snap = await _db.collection('users').limit(100).get();
    return snap.docs.map((d) => AppUser.fromMap(d.data())).toList();
  }

  @override
  Stream<Map<String, bool>> watchCatalogAvailability() {
    return _db.collection('catalog_characters').snapshots().map((snap) {
      final out = <String, bool>{};
      for (final d in snap.docs) {
        out[d.id] = (d.data()['isAvailable'] ?? true) as bool;
      }
      return out;
    });
  }

  @override
  Future<void> setAssetAvailability({
    required String assetKey,
    required bool isAvailable,
  }) {
    return _db.collection('catalog_characters').doc(assetKey).set({
      'isAvailable': isAvailable,
      'updatedAt': DateTime.now().toIso8601String(),
    }, SetOptions(merge: true));
  }
}

/// Persisted local implementation (used in offline tests or without Firebase config).
/// Starts with ZERO hardcoded gifts — only real submitted gifts appear!
class LocalDemoGiftMountainRepository implements GiftMountainRepository {
  LocalDemoGiftMountainRepository._();

  static const String _storageKey = 'gift_mountain_local_state_v2';

  static Future<LocalDemoGiftMountainRepository> create({
    SharedPreferences? prefs,
  }) async {
    final repo = LocalDemoGiftMountainRepository._();
    repo._prefs = prefs ?? await SharedPreferences.getInstance();
    repo._loadOrSeed();
    return repo;
  }

  late final SharedPreferences _prefs;
  final Map<String, AppUser> _users = <String, AppUser>{};
  final Map<String, String> _passwords = <String, String>{};
  final Map<String, GiftMountain> _mountains = <String, GiftMountain>{};
  final Map<String, List<GiftItem>> _giftsByMountain =
      <String, List<GiftItem>>{};
  final List<ModerationReport> _reports = <ModerationReport>[];
  final Map<String, bool> _assetAvailability = <String, bool>{};

  AppUser? _activeUser;
  int _idCounter = 100;

  final StreamController<AppUser?> _userStream =
      StreamController<AppUser?>.broadcast();
  final StreamController<void> _changeBus = StreamController<void>.broadcast();

  @override
  bool get isLiveFirebase => false;

  @override
  AppUser? get currentUser => _activeUser;

  @override
  Future<AppUser?> waitForInitialAuth() async => _activeUser;

  String _nextId(String prefix) {
    _idCounter += 1;
    return '${prefix}_${DateTime.now().millisecondsSinceEpoch}_$_idCounter';
  }

  void _loadOrSeed() {
    final raw = _prefs.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = json.decode(raw) as Map<String, dynamic>;
        for (final entry in (decoded['users'] as List<dynamic>? ?? const [])) {
          final u = AppUser.fromMap((entry as Map).cast<String, dynamic>());
          _users[u.userId] = u;
        }
        for (final entry
            in (decoded['mountains'] as List<dynamic>? ?? const [])) {
          final m =
              GiftMountain.fromMap((entry as Map).cast<String, dynamic>());
          _mountains[m.mountainId] = m;
        }
        final giftsMap =
            (decoded['gifts'] as Map?)?.cast<String, dynamic>() ?? {};
        for (final e in giftsMap.entries) {
          _giftsByMountain[e.key] = (e.value as List<dynamic>)
              .map((g) => GiftItem.fromMap((g as Map).cast<String, dynamic>()))
              .toList();
        }
        for (final entry
            in (decoded['reports'] as List<dynamic>? ?? const [])) {
          _reports.add(
            ModerationReport.fromMap((entry as Map).cast<String, dynamic>()),
          );
        }
        final avail =
            (decoded['availability'] as Map?)?.cast<String, dynamic>() ?? {};
        for (final e in avail.entries) {
          _assetAvailability[e.key] = e.value == true;
        }
        final activeId = decoded['activeUserId'] as String?;
        if (activeId != null) {
          _activeUser = _users[activeId];
        }
        if (_mountains.isNotEmpty) return;
      } catch (_) {}
    }
    _seedInitialWorld();
  }

  void _seedInitialWorld() {
    final now = DateTime.now();
    final klint = AppUser(
      userId: 'user_klint',
      username: 'klint',
      email: 'klint@giftmountain.app',
      displayName: 'Klint',
      mountainSlug: 'klint',
      role: UserRole.owner,
      createdAt: now,
    );
    final admin = AppUser(
      userId: 'user_admin',
      username: 'admin',
      email: 'admin@giftmountain.app',
      displayName: 'Admin',
      mountainSlug: 'klint',
      role: UserRole.admin,
      createdAt: now,
    );

    _users[klint.userId] = klint;
    _users[admin.userId] = admin;
    _passwords[klint.email] = 'christmas123';
    _passwords[admin.email] = 'admin123';
    _activeUser = klint;

    final mountain = GiftMountain(
      mountainId: 'mtn_klint',
      ownerId: klint.userId,
      ownerDisplayName: 'Klint',
      uniqueSlug: 'klint',
      title: "Klint's Gift Mountain",
      welcomeNote:
          'Welcome to my Christmas world! Pick a 3D gift and leave a holiday wish!',
      environmentSettings: const EnvironmentSettings(
        environmentId: 'frosty_daylight',
      ),
      characterCustomization: const CharacterCustomization(
        characterId: 'santa',
        bodyColorHex: '#F47280',
      ),
      privacySettings: const MountainPrivacySettings(),
      createdAt: now,
      updatedAt: now,
    );
    _mountains[mountain.mountainId] = mountain;
    // Zero hardcoded fake gifts!
    _giftsByMountain[mountain.mountainId] = <GiftItem>[];
    _persist();
  }

  Future<void> _persist() async {
    final encoded = json.encode({
      'activeUserId': _activeUser?.userId,
      'users': _users.values.map((u) => u.toMap()).toList(),
      'mountains': _mountains.values.map((m) => m.toMap()).toList(),
      'gifts': _giftsByMountain.map(
        (k, v) => MapEntry(k, v.map((g) => g.toMap()).toList()),
      ),
      'reports': _reports.map((r) => r.toMap()).toList(),
      'availability': _assetAvailability,
    });
    await _prefs.setString(_storageKey, encoded);
    _changeBus.add(null);
  }

  @override
  Stream<AppUser?> watchCurrentUser() async* {
    yield _activeUser;
    yield* _userStream.stream;
  }

  @override
  Future<AppUser> signUp({
    required String email,
    required String password,
    required String displayName,
    required String username,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    if (_users.values.any((u) => u.email.toLowerCase() == cleanEmail)) {
      throw StateError('An account with $cleanEmail already exists.');
    }

    var slug = ModerationValidator.sanitizeSlug(username);
    if (!await isSlugAvailable(slug)) {
      slug = '$slug-${(_users.length + 1)}';
    }

    final user = AppUser(
      userId: _nextId('user'),
      username: slug,
      email: cleanEmail,
      displayName: displayName.trim(),
      mountainSlug: slug,
      role: UserRole.owner,
      createdAt: DateTime.now(),
    );
    _users[user.userId] = user;
    _passwords[cleanEmail] = password;
    _activeUser = user;
    _userStream.add(_activeUser);

    final newMountain = GiftMountain(
      mountainId: 'mtn_${user.userId}',
      ownerId: user.userId,
      ownerDisplayName: user.displayName,
      uniqueSlug: slug,
      title: "${user.displayName}'s Gift Mountain",
      welcomeNote:
          'Welcome to my Christmas world! Pick a 3D gift and leave a holiday wish!',
      environmentSettings: const EnvironmentSettings(
        environmentId: 'frosty_daylight',
      ),
      characterCustomization: const CharacterCustomization(
        characterId: 'santa',
        bodyColorHex: '#F47280',
      ),
      privacySettings: const MountainPrivacySettings(),
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    _mountains[newMountain.mountainId] = newMountain;
    _giftsByMountain[newMountain.mountainId] = <GiftItem>[];
    await _persist();
    return user;
  }

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final match = _users.values
        .where((u) => u.email.toLowerCase() == cleanEmail)
        .toList();
    if (match.isEmpty) {
      throw StateError('No account found for $cleanEmail.');
    }
    final savedPwd = _passwords[cleanEmail];
    if (savedPwd != null && savedPwd != password && password.length < 4) {
      throw StateError('Invalid password.');
    }
    _activeUser = match.first;
    _userStream.add(_activeUser);
    await _persist();
    return _activeUser!;
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    if (email.trim().isEmpty) {
      throw StateError('Please enter your email address first.');
    }
  }

  @override
  Future<void> signOut() async {
    _activeUser = null;
    _userStream.add(null);
    await _persist();
  }

  @override
  Future<void> signInAsDemoRole(UserRole role) async {
    final targetId = role == UserRole.admin ? 'user_admin' : 'user_klint';
    _activeUser = _users[targetId] ?? _users.values.first;
    _userStream.add(_activeUser);
    await _persist();
  }

  @override
  Future<AppUser> updateProfile({
    required String userId,
    required String displayName,
  }) async {
    final existing = _users[userId];
    if (existing == null) throw StateError('User not found.');
    final updated = existing.copyWith(displayName: displayName.trim());
    _users[userId] = updated;
    if (_activeUser?.userId == userId) {
      _activeUser = updated;
      _userStream.add(_activeUser);
    }
    for (final m in _mountains.values.where((m) => m.ownerId == userId)) {
      _mountains[m.mountainId] =
          m.copyWith(ownerDisplayName: displayName.trim());
    }
    await _persist();
    return updated;
  }

  @override
  Future<bool> isSlugAvailable(String slug, {String? excludeMountainId}) async {
    final clean = ModerationValidator.sanitizeSlug(slug);
    for (final m in _mountains.values) {
      if (m.uniqueSlug == clean && m.mountainId != excludeMountainId) {
        return false;
      }
    }
    return true;
  }

  @override
  Future<GiftMountain> ensureOwnerMountain(AppUser user) async {
    final existing = await getMountainForOwner(user.userId);
    if (existing != null) return existing;
    final now = DateTime.now();
    final created = GiftMountain(
      mountainId: 'mtn_${user.userId}',
      ownerId: user.userId,
      ownerDisplayName: user.displayName,
      uniqueSlug: ModerationValidator.sanitizeSlug(user.mountainSlug),
      title: "${user.displayName}'s Gift Mountain",
      welcomeNote:
          'Welcome to my Christmas world! Pick a 3D gift and leave a holiday wish!',
      environmentSettings: const EnvironmentSettings(
        environmentId: 'frosty_daylight',
      ),
      characterCustomization: const CharacterCustomization(
        characterId: 'santa',
        bodyColorHex: '#F47280',
      ),
      privacySettings: const MountainPrivacySettings(),
      createdAt: now,
      updatedAt: now,
    );
    return saveMountain(created);
  }

  @override
  Future<GiftMountain> saveMountain(GiftMountain mountain) async {
    final cleanSlug = ModerationValidator.sanitizeSlug(mountain.uniqueSlug);
    final updated = mountain.copyWith(
      uniqueSlug: cleanSlug,
      updatedAt: DateTime.now(),
    );
    _mountains[updated.mountainId] = updated;
    _giftsByMountain.putIfAbsent(updated.mountainId, () => <GiftItem>[]);
    final owner = _users[updated.ownerId];
    if (owner != null) {
      final updatedOwner = owner.copyWith(mountainSlug: cleanSlug);
      _users[owner.userId] = updatedOwner;
      if (_activeUser?.userId == owner.userId) {
        _activeUser = updatedOwner;
        _userStream.add(_activeUser);
      }
    }
    await _persist();
    return updated;
  }

  @override
  Future<GiftMountain?> getMountainForOwner(String ownerId) async {
    for (final m in _mountains.values) {
      if (m.ownerId == ownerId) return m;
    }
    return null;
  }

  GiftMountain? _findBySlug(String slug) {
    final clean = ModerationValidator.sanitizeSlug(slug);
    for (final m in _mountains.values) {
      if (m.uniqueSlug == clean) return m;
    }
    return null;
  }

  @override
  Stream<GiftMountain?> watchMountainBySlug(String slug) async* {
    yield _findBySlug(slug);
    await for (final _ in _changeBus.stream) {
      yield _findBySlug(slug);
    }
  }

  @override
  Future<List<GiftMountain>> listPublicMountains() async {
    return _mountains.values
        .where((m) => m.privacySettings.isPublicLinkEnabled)
        .toList();
  }

  @override
  Stream<List<GiftItem>> watchGifts(String mountainId) async* {
    yield List<GiftItem>.unmodifiable(
      _giftsByMountain[mountainId] ?? const <GiftItem>[],
    );
    await for (final _ in _changeBus.stream) {
      yield List<GiftItem>.unmodifiable(
        _giftsByMountain[mountainId] ?? const <GiftItem>[],
      );
    }
  }

  @override
  Future<GiftItem> sendGift({
    required GiftMountain mountain,
    required GiftAsset giftAsset,
    required String accentColorHex,
    required String senderName,
    required bool isAnonymous,
    required String messageCategory,
    required String message,
  }) async {
    final list = _giftsByMountain.putIfAbsent(
      mountain.mountainId,
      () => <GiftItem>[],
    );
    final pos = GiftPlacementPlanner.computeNextPosition(list);
    final gift = GiftItem(
      giftId: _nextId('gift'),
      mountainId: mountain.mountainId,
      senderName: isAnonymous ? 'Anonymous' : senderName.trim(),
      isAnonymous: isAnonymous,
      giftType: giftAsset.id,
      giftAssetPath: giftAsset.glbPath,
      accentColorHex: accentColorHex,
      messageCategory: messageCategory,
      message: message.trim(),
      isOpened: false,
      isArchived: false,
      position: pos,
      createdAt: DateTime.now(),
    );
    list.add(gift);
    await _persist();
    return gift;
  }

  @override
  Future<void> markGiftOpened({
    required String mountainId,
    required String giftId,
    bool isOpened = true,
  }) async {
    final list = _giftsByMountain[mountainId];
    if (list == null) return;
    final idx = list.indexWhere((g) => g.giftId == giftId);
    if (idx != -1) {
      list[idx] = list[idx].copyWith(isOpened: isOpened);
      await _persist();
    }
  }

  @override
  Future<void> toggleGiftArchived({
    required String mountainId,
    required String giftId,
    required bool isArchived,
  }) async {
    final list = _giftsByMountain[mountainId];
    if (list == null) return;
    final idx = list.indexWhere((g) => g.giftId == giftId);
    if (idx != -1) {
      list[idx] = list[idx].copyWith(isArchived: isArchived);
      await _persist();
    }
  }

  @override
  Future<void> deleteGift({
    required String mountainId,
    required String giftId,
  }) async {
    _giftsByMountain[mountainId]?.removeWhere((g) => g.giftId == giftId);
    await _persist();
  }

  @override
  Future<void> reportGift({
    required GiftMountain mountain,
    required GiftItem gift,
    required String reason,
  }) async {
    _reports.insert(
      0,
      ModerationReport(
        reportId: _nextId('rep'),
        mountainId: mountain.mountainId,
        mountainSlug: mountain.uniqueSlug,
        giftId: gift.giftId,
        senderNameSnapshot: gift.displaySender,
        giftMessageSnapshot: gift.message,
        reportReason: reason.trim(),
        status: ReportStatus.pending,
        createdAt: DateTime.now(),
      ),
    );
    await _persist();
  }

  @override
  Stream<List<ModerationReport>> watchReports() async* {
    yield List<ModerationReport>.unmodifiable(_reports);
    await for (final _ in _changeBus.stream) {
      yield List<ModerationReport>.unmodifiable(_reports);
    }
  }

  @override
  Future<void> resolveReport({
    required ModerationReport report,
    required bool removeGift,
  }) async {
    final idx = _reports.indexWhere((r) => r.reportId == report.reportId);
    if (idx != -1) {
      _reports[idx] = _reports[idx].copyWith(
        status: removeGift ? ReportStatus.removed : ReportStatus.dismissed,
      );
    }
    if (removeGift) {
      _giftsByMountain[report.mountainId]
          ?.removeWhere((g) => g.giftId == report.giftId);
    }
    await _persist();
  }

  @override
  Future<List<AppUser>> listUsers() async {
    return _users.values.toList();
  }

  @override
  Stream<Map<String, bool>> watchCatalogAvailability() async* {
    yield Map<String, bool>.unmodifiable(_assetAvailability);
    await for (final _ in _changeBus.stream) {
      yield Map<String, bool>.unmodifiable(_assetAvailability);
    }
  }

  @override
  Future<void> setAssetAvailability({
    required String assetKey,
    required bool isAvailable,
  }) async {
    _assetAvailability[assetKey] = isAvailable;
    await _persist();
  }
}
