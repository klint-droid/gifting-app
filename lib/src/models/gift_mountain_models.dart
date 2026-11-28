import 'package:flutter/material.dart';

enum UserRole { owner, admin }

enum CharacterReaction {
  idle,
  wave,
  jump,
  dance,
  celebrate,
  openGift,
  surprised,
  shiver,
}

enum GiftRarity { common, festive, special }

enum ReportStatus { pending, dismissed, removed }

Color colorFromHex(String hex, {Color fallback = const Color(0xFFD92B3A)}) {
  final cleaned = hex.replaceAll('#', '').trim();
  if (cleaned.length == 6) {
    final parsed = int.tryParse('FF$cleaned', radix: 16);
    if (parsed != null) return Color(parsed);
  } else if (cleaned.length == 8) {
    final parsed = int.tryParse(cleaned, radix: 16);
    if (parsed != null) return Color(parsed);
  }
  return fallback;
}

String colorToHex(Color color) {
  final r = (color.r * 255.0).round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
  final g = (color.g * 255.0).round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
  final b = (color.b * 255.0).round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
  return '#${r.toUpperCase()}${g.toUpperCase()}${b.toUpperCase()}';
}

DateTime _parseDateTime(Object? raw) {
  if (raw is DateTime) return raw;
  if (raw is String) return DateTime.tryParse(raw) ?? DateTime.now();
  if (raw is int) return DateTime.fromMillisecondsSinceEpoch(raw);
  // Firestore Timestamp duck-typing via dynamic to avoid hard coupling in pure models
  if (raw != null) {
    try {
      final dynamic dyn = raw;
      final Object? dt = dyn.toDate();
      if (dt is DateTime) return dt;
    } catch (_) {}
  }
  return DateTime.now();
}

class AppUser {
  const AppUser({
    required this.userId,
    required this.username,
    required this.email,
    required this.displayName,
    required this.mountainSlug,
    required this.role,
    required this.createdAt,
  });

  final String userId;
  final String username;
  final String email;
  final String displayName;
  final String mountainSlug;
  final UserRole role;
  final DateTime createdAt;

  bool get isAdmin => role == UserRole.admin;

  AppUser copyWith({
    String? username,
    String? email,
    String? displayName,
    String? mountainSlug,
    UserRole? role,
  }) {
    return AppUser(
      userId: userId,
      username: username ?? this.username,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      mountainSlug: mountainSlug ?? this.mountainSlug,
      role: role ?? this.role,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'userId': userId,
        'username': username,
        'email': email,
        'displayName': displayName,
        'mountainSlug': mountainSlug,
        'role': role.name,
        'createdAt': createdAt.toIso8601String(),
      };

  factory AppUser.fromMap(Map<String, dynamic> map) {
    return AppUser(
      userId: (map['userId'] ?? '') as String,
      username: (map['username'] ?? '') as String,
      email: (map['email'] ?? '') as String,
      displayName: (map['displayName'] ?? 'Explorer') as String,
      mountainSlug: (map['mountainSlug'] ?? '') as String,
      role: map['role'] == 'admin' ? UserRole.admin : UserRole.owner,
      createdAt: _parseDateTime(map['createdAt']),
    );
  }
}

class CharacterAsset {
  const CharacterAsset({
    required this.id,
    required this.name,
    required this.characterType,
    required this.tagline,
    required this.glbPath,
    required this.defaultColorHex,
    required this.previewEmoji,
    this.isAvailable = true,
  });

  final String id;
  final String name;
  final String characterType;
  final String tagline;
  final String glbPath;
  final String defaultColorHex;
  final String previewEmoji;
  final bool isAvailable;

  CharacterAsset copyWith({bool? isAvailable}) => CharacterAsset(
        id: id,
        name: name,
        characterType: characterType,
        tagline: tagline,
        glbPath: glbPath,
        defaultColorHex: defaultColorHex,
        previewEmoji: previewEmoji,
        isAvailable: isAvailable ?? this.isAvailable,
      );
}

enum AccessorySlot { outfit, accessory }

class AccessoryAsset {
  const AccessoryAsset({
    required this.id,
    required this.name,
    required this.slot,
    required this.glbPath,
    required this.previewEmoji,
    required this.accentColorHex,
    this.isAvailable = true,
  });

  final String id;
  final String name;
  final AccessorySlot slot;
  final String glbPath;
  final String previewEmoji;
  final String accentColorHex;
  final bool isAvailable;
}

class FacialExpressionOption {
  const FacialExpressionOption({
    required this.id,
    required this.name,
    required this.emoji,
    required this.eyeScaleY,
    required this.mouthSmileCurvature,
  });

  final String id;
  final String name;
  final String emoji;
  final double eyeScaleY;
  final double mouthSmileCurvature;
}

class CharacterCustomization {
  const CharacterCustomization({
    required this.characterId,
    required this.bodyColorHex,
    this.outfitId,
    this.accessoryIds = const <String>[],
    this.faceId = 'cheerful',
  });

  final String characterId;
  final String bodyColorHex;
  final String? outfitId;
  final List<String> accessoryIds;
  final String faceId;

  Color get bodyColor => colorFromHex(bodyColorHex);

  CharacterCustomization copyWith({
    String? characterId,
    String? bodyColorHex,
    String? outfitId,
    bool clearOutfit = false,
    List<String>? accessoryIds,
    String? faceId,
  }) {
    return CharacterCustomization(
      characterId: characterId ?? this.characterId,
      bodyColorHex: bodyColorHex ?? this.bodyColorHex,
      outfitId: clearOutfit ? null : (outfitId ?? this.outfitId),
      accessoryIds: accessoryIds ?? this.accessoryIds,
      faceId: faceId ?? this.faceId,
    );
  }

  Map<String, dynamic> toMap() => {
        'characterId': characterId,
        'bodyColorHex': bodyColorHex,
        'outfitId': outfitId,
        'accessoryIds': accessoryIds,
        'faceId': faceId,
      };

  factory CharacterCustomization.fromMap(Map<String, dynamic>? map) {
    if (map == null) {
      return const CharacterCustomization(
        characterId: 'elf',
        bodyColorHex: '#299E5C',
        outfitId: 'outfit_scarf',
        accessoryIds: <String>['acc_santa_hat'],
      );
    }
    return CharacterCustomization(
      characterId: (map['characterId'] ?? 'elf') as String,
      bodyColorHex: (map['bodyColorHex'] ?? '#299E5C') as String,
      outfitId: map['outfitId'] as String?,
      accessoryIds: (map['accessoryIds'] as List<dynamic>? ?? const <dynamic>[])
          .map((e) => e.toString())
          .toList(),
      faceId: (map['faceId'] ?? 'cheerful') as String,
    );
  }
}

class EnvironmentPreset {
  const EnvironmentPreset({
    required this.id,
    required this.name,
    required this.description,
    required this.skyTopHex,
    required this.skyBottomHex,
    required this.snowTintHex,
    required this.pineTintHex,
    required this.glowColorHex,
    this.isAvailable = true,
  });

  final String id;
  final String name;
  final String description;
  final String skyTopHex;
  final String skyBottomHex;
  final String snowTintHex;
  final String pineTintHex;
  final String glowColorHex;
  final bool isAvailable;

  EnvironmentPreset copyWith({bool? isAvailable}) => EnvironmentPreset(
        id: id,
        name: name,
        description: description,
        skyTopHex: skyTopHex,
        skyBottomHex: skyBottomHex,
        snowTintHex: snowTintHex,
        pineTintHex: pineTintHex,
        glowColorHex: glowColorHex,
        isAvailable: isAvailable ?? this.isAvailable,
      );
}

class EnvironmentSettings {
  const EnvironmentSettings({
    this.environmentId = 'classic_village',
    this.snowIntensity = 0.65,
    this.lightingPreset = 'cozy_twilight',
    this.treeDensity = 6,
    this.santaHostEnabled = true,
    this.showCabin = true,
  });

  final String environmentId;
  final double snowIntensity;
  final String lightingPreset;
  final int treeDensity;
  final bool santaHostEnabled;
  final bool showCabin;

  EnvironmentSettings copyWith({
    String? environmentId,
    double? snowIntensity,
    String? lightingPreset,
    int? treeDensity,
    bool? santaHostEnabled,
    bool? showCabin,
  }) {
    return EnvironmentSettings(
      environmentId: environmentId ?? this.environmentId,
      snowIntensity: snowIntensity ?? this.snowIntensity,
      lightingPreset: lightingPreset ?? this.lightingPreset,
      treeDensity: treeDensity ?? this.treeDensity,
      santaHostEnabled: santaHostEnabled ?? this.santaHostEnabled,
      showCabin: showCabin ?? this.showCabin,
    );
  }

  Map<String, dynamic> toMap() => {
        'environmentId': environmentId,
        'snowIntensity': snowIntensity,
        'lightingPreset': lightingPreset,
        'treeDensity': treeDensity,
        'santaHostEnabled': santaHostEnabled,
        'showCabin': showCabin,
      };

  factory EnvironmentSettings.fromMap(Map<String, dynamic>? map) {
    if (map == null) return const EnvironmentSettings();
    return EnvironmentSettings(
      environmentId: (map['environmentId'] ?? 'classic_village') as String,
      snowIntensity: ((map['snowIntensity'] ?? 0.65) as num).toDouble(),
      lightingPreset: (map['lightingPreset'] ?? 'cozy_twilight') as String,
      treeDensity: ((map['treeDensity'] ?? 6) as num).toInt().clamp(2, 10),
      santaHostEnabled: (map['santaHostEnabled'] ?? true) as bool,
      showCabin: (map['showCabin'] ?? true) as bool,
    );
  }
}

class MountainPrivacySettings {
  const MountainPrivacySettings({
    this.isPublicLinkEnabled = true,
    this.allowAnonymousGifts = true,
    this.allowMessageFreeGifts = false,
    this.maxMessageLength = 320,
  });

  final bool isPublicLinkEnabled;
  final bool allowAnonymousGifts;
  final bool allowMessageFreeGifts;
  final int maxMessageLength;

  MountainPrivacySettings copyWith({
    bool? isPublicLinkEnabled,
    bool? allowAnonymousGifts,
    bool? allowMessageFreeGifts,
    int? maxMessageLength,
  }) {
    return MountainPrivacySettings(
      isPublicLinkEnabled: isPublicLinkEnabled ?? this.isPublicLinkEnabled,
      allowAnonymousGifts: allowAnonymousGifts ?? this.allowAnonymousGifts,
      allowMessageFreeGifts:
          allowMessageFreeGifts ?? this.allowMessageFreeGifts,
      maxMessageLength: maxMessageLength ?? this.maxMessageLength,
    );
  }

  Map<String, dynamic> toMap() => {
        'isPublicLinkEnabled': isPublicLinkEnabled,
        'allowAnonymousGifts': allowAnonymousGifts,
        'allowMessageFreeGifts': allowMessageFreeGifts,
        'maxMessageLength': maxMessageLength,
      };

  factory MountainPrivacySettings.fromMap(Map<String, dynamic>? map) {
    if (map == null) return const MountainPrivacySettings();
    return MountainPrivacySettings(
      isPublicLinkEnabled: (map['isPublicLinkEnabled'] ?? true) as bool,
      allowAnonymousGifts: (map['allowAnonymousGifts'] ?? true) as bool,
      allowMessageFreeGifts: (map['allowMessageFreeGifts'] ?? false) as bool,
      maxMessageLength: ((map['maxMessageLength'] ?? 320) as num).toInt(),
    );
  }
}

class GiftAsset {
  const GiftAsset({
    required this.id,
    required this.name,
    required this.assetType,
    required this.glbPath,
    required this.defaultColorHex,
    required this.rarity,
    required this.previewEmoji,
    required this.description,
    this.isAvailable = true,
  });

  final String id;
  final String name;
  final String assetType;
  final String glbPath;
  final String defaultColorHex;
  final GiftRarity rarity;
  final String previewEmoji;
  final String description;
  final bool isAvailable;

  GiftAsset copyWith({bool? isAvailable}) => GiftAsset(
        id: id,
        name: name,
        assetType: assetType,
        glbPath: glbPath,
        defaultColorHex: defaultColorHex,
        rarity: rarity,
        previewEmoji: previewEmoji,
        description: description,
        isAvailable: isAvailable ?? this.isAvailable,
      );
}

class GiftPosition3D {
  const GiftPosition3D({
    required this.x,
    required this.y,
    required this.z,
    this.rotationY = 0.0,
    this.scale = 1.0,
  });

  final double x;
  final double y;
  final double z;
  final double rotationY;
  final double scale;

  Map<String, dynamic> toMap() => {
        'x': x,
        'y': y,
        'z': z,
        'rotationY': rotationY,
        'scale': scale,
      };

  factory GiftPosition3D.fromMap(Map<String, dynamic>? map) {
    if (map == null) {
      return const GiftPosition3D(x: 0.0, y: 0.15, z: 0.8);
    }
    return GiftPosition3D(
      x: ((map['x'] ?? 0.0) as num).toDouble(),
      y: ((map['y'] ?? 0.15) as num).toDouble(),
      z: ((map['z'] ?? 0.8) as num).toDouble(),
      rotationY: ((map['rotationY'] ?? 0.0) as num).toDouble(),
      scale: ((map['scale'] ?? 1.0) as num).toDouble(),
    );
  }
}

class GiftItem {
  const GiftItem({
    required this.giftId,
    required this.mountainId,
    required this.senderName,
    required this.isAnonymous,
    required this.giftType,
    required this.giftAssetPath,
    required this.accentColorHex,
    required this.messageCategory,
    required this.message,
    required this.isOpened,
    required this.isArchived,
    required this.position,
    required this.createdAt,
  });

  final String giftId;
  final String mountainId;
  final String senderName;
  final bool isAnonymous;
  final String giftType;
  final String giftAssetPath;
  final String accentColorHex;
  final String messageCategory;
  final String message;
  final bool isOpened;
  final bool isArchived;
  final GiftPosition3D position;
  final DateTime createdAt;

  String get displaySender =>
      isAnonymous || senderName.trim().isEmpty ? 'Secret Santa' : senderName;

  GiftItem copyWith({
    bool? isOpened,
    bool? isArchived,
  }) {
    return GiftItem(
      giftId: giftId,
      mountainId: mountainId,
      senderName: senderName,
      isAnonymous: isAnonymous,
      giftType: giftType,
      giftAssetPath: giftAssetPath,
      accentColorHex: accentColorHex,
      messageCategory: messageCategory,
      message: message,
      isOpened: isOpened ?? this.isOpened,
      isArchived: isArchived ?? this.isArchived,
      position: position,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'giftId': giftId,
        'mountainId': mountainId,
        'senderName': senderName,
        'isAnonymous': isAnonymous,
        'giftType': giftType,
        'giftAssetPath': giftAssetPath,
        'accentColorHex': accentColorHex,
        'messageCategory': messageCategory,
        'message': message,
        'isOpened': isOpened,
        'isArchived': isArchived,
        'position': position.toMap(),
        'createdAt': createdAt.toIso8601String(),
      };

  factory GiftItem.fromMap(Map<String, dynamic> map) {
    return GiftItem(
      giftId: (map['giftId'] ?? '') as String,
      mountainId: (map['mountainId'] ?? '') as String,
      senderName: (map['senderName'] ?? 'Friend') as String,
      isAnonymous: (map['isAnonymous'] ?? false) as bool,
      giftType: (map['giftType'] ?? 'present_classic') as String,
      giftAssetPath: (map['giftAssetPath'] ??
              'assets/models/gifts/present_classic.glb')
          as String,
      accentColorHex: (map['accentColorHex'] ?? '#DC2626') as String,
      messageCategory: (map['messageCategory'] ?? 'Christmas Greeting') as String,
      message: (map['message'] ?? '') as String,
      isOpened: (map['isOpened'] ?? false) as bool,
      isArchived: (map['isArchived'] ?? false) as bool,
      position: GiftPosition3D.fromMap(
        (map['position'] as Map?)?.cast<String, dynamic>(),
      ),
      createdAt: _parseDateTime(map['createdAt']),
    );
  }
}

class GiftMountain {
  const GiftMountain({
    required this.mountainId,
    required this.ownerId,
    required this.ownerDisplayName,
    required this.uniqueSlug,
    required this.title,
    required this.welcomeNote,
    required this.environmentSettings,
    required this.characterCustomization,
    required this.privacySettings,
    required this.createdAt,
    required this.updatedAt,
  });

  final String mountainId;
  final String ownerId;
  final String ownerDisplayName;
  final String uniqueSlug;
  final String title;
  final String welcomeNote;
  final EnvironmentSettings environmentSettings;
  final CharacterCustomization characterCustomization;
  final MountainPrivacySettings privacySettings;
  final DateTime createdAt;
  final DateTime updatedAt;

  GiftMountain copyWith({
    String? ownerDisplayName,
    String? uniqueSlug,
    String? title,
    String? welcomeNote,
    EnvironmentSettings? environmentSettings,
    CharacterCustomization? characterCustomization,
    MountainPrivacySettings? privacySettings,
    DateTime? updatedAt,
  }) {
    return GiftMountain(
      mountainId: mountainId,
      ownerId: ownerId,
      ownerDisplayName: ownerDisplayName ?? this.ownerDisplayName,
      uniqueSlug: uniqueSlug ?? this.uniqueSlug,
      title: title ?? this.title,
      welcomeNote: welcomeNote ?? this.welcomeNote,
      environmentSettings: environmentSettings ?? this.environmentSettings,
      characterCustomization:
          characterCustomization ?? this.characterCustomization,
      privacySettings: privacySettings ?? this.privacySettings,
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
        'mountainId': mountainId,
        'ownerId': ownerId,
        'ownerDisplayName': ownerDisplayName,
        'uniqueSlug': uniqueSlug,
        'title': title,
        'welcomeNote': welcomeNote,
        'environmentId': environmentSettings.environmentId,
        'environmentSettings': environmentSettings.toMap(),
        'characterCustomization': characterCustomization.toMap(),
        'privacySettings': privacySettings.toMap(),
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory GiftMountain.fromMap(Map<String, dynamic> map) {
    return GiftMountain(
      mountainId: (map['mountainId'] ?? '') as String,
      ownerId: (map['ownerId'] ?? '') as String,
      ownerDisplayName: (map['ownerDisplayName'] ?? 'Friend') as String,
      uniqueSlug: (map['uniqueSlug'] ?? 'klint') as String,
      title: (map['title'] ?? "Klint's Gift Mountain") as String,
      welcomeNote: (map['welcomeNote'] ??
              'Leave a Christmas gift & warm memory under the snowy peak!')
          as String,
      environmentSettings: EnvironmentSettings.fromMap(
        (map['environmentSettings'] as Map?)?.cast<String, dynamic>(),
      ),
      characterCustomization: CharacterCustomization.fromMap(
        (map['characterCustomization'] as Map?)?.cast<String, dynamic>(),
      ),
      privacySettings: MountainPrivacySettings.fromMap(
        (map['privacySettings'] as Map?)?.cast<String, dynamic>(),
      ),
      createdAt: _parseDateTime(map['createdAt']),
      updatedAt: _parseDateTime(map['updatedAt']),
    );
  }
}

class ModerationReport {
  const ModerationReport({
    required this.reportId,
    required this.mountainId,
    required this.mountainSlug,
    required this.giftId,
    required this.senderNameSnapshot,
    required this.giftMessageSnapshot,
    required this.reportReason,
    required this.status,
    required this.createdAt,
  });

  final String reportId;
  final String mountainId;
  final String mountainSlug;
  final String giftId;
  final String senderNameSnapshot;
  final String giftMessageSnapshot;
  final String reportReason;
  final ReportStatus status;
  final DateTime createdAt;

  ModerationReport copyWith({ReportStatus? status}) => ModerationReport(
        reportId: reportId,
        mountainId: mountainId,
        mountainSlug: mountainSlug,
        giftId: giftId,
        senderNameSnapshot: senderNameSnapshot,
        giftMessageSnapshot: giftMessageSnapshot,
        reportReason: reportReason,
        status: status ?? this.status,
        createdAt: createdAt,
      );

  Map<String, dynamic> toMap() => {
        'reportId': reportId,
        'mountainId': mountainId,
        'mountainSlug': mountainSlug,
        'giftId': giftId,
        'senderNameSnapshot': senderNameSnapshot,
        'giftMessageSnapshot': giftMessageSnapshot,
        'reportReason': reportReason,
        'status': status.name,
        'createdAt': createdAt.toIso8601String(),
      };

  factory ModerationReport.fromMap(Map<String, dynamic> map) {
    final statusRaw = (map['status'] ?? 'pending') as String;
    final parsedStatus = ReportStatus.values.firstWhere(
      (e) => e.name == statusRaw,
      orElse: () => ReportStatus.pending,
    );
    return ModerationReport(
      reportId: (map['reportId'] ?? '') as String,
      mountainId: (map['mountainId'] ?? '') as String,
      mountainSlug: (map['mountainSlug'] ?? '') as String,
      giftId: (map['giftId'] ?? '') as String,
      senderNameSnapshot: (map['senderNameSnapshot'] ?? 'Visitor') as String,
      giftMessageSnapshot: (map['giftMessageSnapshot'] ?? '') as String,
      reportReason: (map['reportReason'] ?? 'Inappropriate content') as String,
      status: parsedStatus,
      createdAt: _parseDateTime(map['createdAt']),
    );
  }
}
