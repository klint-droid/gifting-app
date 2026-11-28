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

  /// Quick demo switcher (available in local/demo mode for testing Owner vs Admin).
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

  // Admin operations (FR-058..FR-065)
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
  AppUser? _cachedUser;
  bool _suppressAuthListener = false;

  @override
  bool get isLiveFirebase => true;

  @override
  AppUser? get currentUser => _cachedUser;

  static String _friendlyAuthError(Object error) {
    if (error is fb_auth.FirebaseAuthException) {
      switch (error.code) {
        case 'email-already-in-use':
          return 'An account with this email already exists. Switch to Sign In instead!';
        case 'invalid-email':
          return 'Please enter a valid email address.';
        case 'weak-password':
          return 'Password must be at least 6 characters long.';
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          return 'Incorrect email or password. Please double-check and try again.';
        case 'too-many-requests':
          return 'Too many attempts right now. Please wait a moment and try again.';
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
      _userController.add(null);
      return;
    }
    try {
      final doc = await _db.collection('users').doc(fbUser.uid).get();
      if (doc.exists && doc.data() != null) {
        _cachedUser = AppUser.fromMap(doc.data()!);
      } else {
        final fallbackName = (fbUser.displayName?.trim().isNotEmpty ?? false)
            ? fbUser.displayName!.trim()
            : (fbUser.email?.split('@').first ?? 'Explorer');
        var fallbackSlug = ModerationValidator.sanitizeSlug(fallbackName);
        if (fallbackSlug.length < 2) fallbackSlug = 'mountain-$fallbackSlug';
        if (!await isSlugAvailable(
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
      // Self-heal: guarantee the signed-in owner always has their Gift Mountain provisioned
      final ensuredMountain = await ensureOwnerMountain(_cachedUser!);
      if (ensuredMountain.uniqueSlug != _cachedUser!.mountainSlug) {
        _cachedUser =
            _cachedUser!.copyWith(mountainSlug: ensuredMountain.uniqueSlug);
      }
      _userController.add(_cachedUser);
    } catch (_) {
      _userController.add(_cachedUser);
    }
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
            'Welcome to my snowy Christmas mountain! Pick a 3D gift and leave a warm holiday message!',
        environmentSettings: const EnvironmentSettings(),
        characterCustomization: const CharacterCustomization(
          characterId: 'elf',
          bodyColorHex: '#299E5C',
          outfitId: 'outfit_scarf',
          accessoryIds: <String>['acc_santa_hat'],
        ),
        privacySettings: const MountainPrivacySettings(),
        createdAt: now,
        updatedAt: now,
      );

      // Provision user + personal mountain + unique slug atomically in one batch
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
      throw StateError('Enter your email address above first, then click Reset Password.');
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
    throw UnsupportedError('Demo switcher is only enabled in local demo mode.');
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
    await _db.collection('users').doc(userId).update({
      'displayName': cleanName,
    });
    await _auth.currentUser?.updateDisplayName(cleanName);

    final mtnRef = _db.collection('mountains').doc('mtn_$userId');
    final mtnSnap = await mtnRef.get();
    if (mtnSnap.exists) {
      await mtnRef.update({
        'ownerDisplayName': cleanName,
        'updatedAt': DateTime.now().toIso8601String(),
      });
    }

    if (_cachedUser != null && _cachedUser!.userId == userId) {
      _cachedUser = _cachedUser!.copyWith(displayName: cleanName);
      _userController.add(_cachedUser);
    }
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
    if (existing != null) return existing;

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
          'Welcome to my snowy Christmas mountain! Pick a 3D gift and leave a warm holiday message!',
      environmentSettings: const EnvironmentSettings(),
      characterCustomization: const CharacterCustomization(
        characterId: 'elf',
        bodyColorHex: '#299E5C',
        outfitId: 'outfit_scarf',
        accessoryIds: <String>['acc_santa_hat'],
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
    if (previousSlug != null && previousSlug != cleanSlug) {
      batch.delete(_db.collection('mountain_slugs').doc(previousSlug));
    }
    batch.set(
      _db.collection('mountain_slugs').doc(cleanSlug),
      <String, dynamic>{
        'mountainId': updated.mountainId,
        'ownerId': updated.ownerId,
        'updatedAt': updated.updatedAt.toIso8601String(),
      },
    );
    batch.set(
      _db.collection('users').doc(updated.ownerId),
      <String, dynamic>{'mountainSlug': cleanSlug},
      SetOptions(merge: true),
    );
    await batch.commit();
    if (_cachedUser?.userId == updated.ownerId) {
      _cachedUser = _cachedUser!.copyWith(mountainSlug: cleanSlug);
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

    slugSub = _db
        .collection('mountain_slugs')
        .doc(cleanSlug)
        .snapshots()
        .listen(
      (slugSnap) {
        mtnSub?.cancel();
        final mountainId = slugSnap.data()?['mountainId'] as String?;
        if (!slugSnap.exists || mountainId == null || mountainId.isEmpty) {
          controller.add(null);
          return;
        }
        mtnSub = _db
            .collection('mountains')
            .doc(mountainId)
            .snapshots()
            .listen(
          (mtnSnap) {
            if (!mtnSnap.exists || mtnSnap.data() == null) {
              controller.add(null);
            } else {
              controller.add(GiftMountain.fromMap(mtnSnap.data()!));
            }
          },
          onError: (_) => controller.add(null),
        );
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

/// Persisted reactive local/demo implementation matching Firestore semantics
/// so the app runs out-of-the-box before `flutterfire configure` is run.
class LocalDemoGiftMountainRepository implements GiftMountainRepository {
  LocalDemoGiftMountainRepository._();

  static const String _storageKey = 'gift_mountain_demo_state_v1';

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
      } catch (_) {
        // Fall through to clean seed
      }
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
      createdAt: now.subtract(const Duration(days: 5)),
    );
    final admin = AppUser(
      userId: 'user_admin',
      username: 'northpole-admin',
      email: 'admin@giftmountain.app',
      displayName: 'North Pole Admin',
      mountainSlug: 'klint',
      role: UserRole.admin,
      createdAt: now.subtract(const Duration(days: 10)),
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
          'Ho ho ho! Leave a virtual present with your favorite memory, joke, or Christmas wish!',
      environmentSettings: const EnvironmentSettings(
        environmentId: 'classic_village',
        snowIntensity: 0.70,
        lightingPreset: 'cozy_twilight',
        treeDensity: 7,
        santaHostEnabled: true,
        showCabin: true,
      ),
      characterCustomization: const CharacterCustomization(
        characterId: 'elf',
        bodyColorHex: '#299E5C',
        outfitId: 'outfit_scarf',
        accessoryIds: <String>['acc_santa_hat', 'acc_glasses'],
        faceId: 'cheerful',
      ),
      privacySettings: const MountainPrivacySettings(
        isPublicLinkEnabled: true,
        allowAnonymousGifts: true,
        allowMessageFreeGifts: false,
        maxMessageLength: 320,
      ),
      createdAt: now.subtract(const Duration(days: 5)),
      updatedAt: now,
    );
    _mountains[mountain.mountainId] = mountain;

    final seedSpecs = <Map<String, Object>>[
      {
        'sender': 'Maya',
        'anon': false,
        'type': 'present_classic',
        'color': '#DC2626',
        'cat': 'Appreciation',
        'msg':
            'Thank you for always bringing energy and kindness to every late-night project sprint this year! Merry Christmas!',
        'opened': true,
      },
      {
        'sender': 'Leo',
        'anon': false,
        'type': 'snow_globe',
        'color': '#0EA5E9',
        'cat': 'Favorite Memory',
        'msg':
            'Remember when we got caught in the sudden downpour grabbing ramen after finals? Still my favorite laugh of the year!',
        'opened': false,
      },
      {
        'sender': 'Anonymous',
        'anon': true,
        'type': 'golden_star_box',
        'color': '#7E22CE',
        'cat': 'Warm Wish',
        'msg':
            'Wishing you big adventures, cozy mornings, and a mountain of joy in the coming New Year!',
        'opened': false,
      },
      {
        'sender': 'Sofia',
        'anon': false,
        'type': 'teddy_bear',
        'color': '#B45309',
        'cat': 'Friendship Note',
        'msg':
            'Sending a warm holiday bear hug from across the miles! Let\'s catch up over hot cocoa soon.',
        'opened': false,
      },
      {
        'sender': 'Noah',
        'anon': false,
        'type': 'candy_box',
        'color': '#EC4899',
        'cat': 'Holiday Joke',
        'msg':
            'What do snowmen eat for breakfast? Frosted Flakes! Hope your holidays are extra sweet!',
        'opened': true,
      },
      {
        'sender': 'Hannah',
        'anon': false,
        'type': 'lantern_gift',
        'color': '#334155',
        'cat': 'Christmas Greeting',
        'msg':
            'May your home be warm, your cocoa marshmallow-topped, and your holidays bright!',
        'opened': false,
      },
    ];

    final seededGifts = <GiftItem>[];
    for (int i = 0; i < seedSpecs.length; i++) {
      final spec = seedSpecs[i];
      final typeId = spec['type']! as String;
      final asset = GiftMountainCatalog.giftById(typeId);
      final pos = GiftPlacementPlanner.computeNextPosition(seededGifts);
      seededGifts.add(
        GiftItem(
          giftId: 'gift_seed_$i',
          mountainId: mountain.mountainId,
          senderName: spec['sender']! as String,
          isAnonymous: spec['anon']! as bool,
          giftType: asset.id,
          giftAssetPath: asset.glbPath,
          accentColorHex: spec['color']! as String,
          messageCategory: spec['cat']! as String,
          message: spec['msg']! as String,
          isOpened: spec['opened']! as bool,
          isArchived: false,
          position: pos,
          createdAt: now.subtract(Duration(hours: (seedSpecs.length - i) * 5)),
        ),
      );
    }
    _giftsByMountain[mountain.mountainId] = seededGifts;

    _reports.add(
      ModerationReport(
        reportId: 'rep_demo_1',
        mountainId: mountain.mountainId,
        mountainSlug: mountain.uniqueSlug,
        giftId: seededGifts.last.giftId,
        senderNameSnapshot: 'Sample Flagged Note',
        giftMessageSnapshot: 'Sample report item for reviewing admin tools.',
        reportReason: 'Spam check verification',
        status: ReportStatus.pending,
        createdAt: now.subtract(const Duration(hours: 2)),
      ),
    );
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
    final existing = _users.values.where(
      (u) => u.email.toLowerCase() == cleanEmail,
    );
    if (existing.isNotEmpty) {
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
      mountainId: _nextId('mtn'),
      ownerId: user.userId,
      ownerDisplayName: user.displayName,
      uniqueSlug: slug,
      title: "${user.displayName}'s Gift Mountain",
      welcomeNote:
          'Welcome to my Christmas world! Pick a 3D gift and leave a holiday note!',
      environmentSettings: const EnvironmentSettings(),
      characterCustomization: const CharacterCustomization(
        characterId: 'elf',
        bodyColorHex: '#299E5C',
        outfitId: 'outfit_sweater',
        accessoryIds: <String>['acc_santa_hat'],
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
      throw StateError(
        'No account found for $cleanEmail. Try klint@giftmountain.app or create a new account!',
      );
    }
    final savedPwd = _passwords[cleanEmail];
    if (savedPwd != null && savedPwd != password && password.isNotEmpty) {
      // Allow demo sign-in if password matches or user enters demo credentials
      if (password.length < 4) {
        throw StateError('Invalid password.');
      }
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
      mountainId: _nextId('mtn'),
      ownerId: user.userId,
      ownerDisplayName: user.displayName,
      uniqueSlug: ModerationValidator.sanitizeSlug(user.mountainSlug),
      title: "${user.displayName}'s Gift Mountain",
      welcomeNote:
          'Welcome to my Christmas world! Pick a 3D gift and leave a holiday note!',
      environmentSettings: const EnvironmentSettings(),
      characterCustomization: const CharacterCustomization(
        characterId: 'elf',
        bodyColorHex: '#299E5C',
        outfitId: 'outfit_scarf',
        accessoryIds: <String>['acc_santa_hat'],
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
