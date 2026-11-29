import 'dart:math' as math;

import '../models/gift_mountain_models.dart';

/// Master catalog of bundled glTF 2.0 (.glb) 3D assets, customization swatches,
/// Christmas environment themes, non-overlapping 3D placement, and validation.
class GiftMountainCatalog {
  static const List<CharacterAsset> defaultCharacters = <CharacterAsset>[
    CharacterAsset(
      id: 'santa',
      name: 'Cozy Mini-Santa',
      characterType: 'Festive Guardian',
      tagline: 'Chubby pastel-red coat, fluffy beard, and warm holiday hugs',
      glbPath: 'assets/models/characters/santa.glb',
      defaultColorHex: '#F47280',
      previewEmoji: '🎅',
    ),
    CharacterAsset(
      id: 'bean',
      name: 'Winter Bean Buddy',
      characterType: 'Party Bean',
      tagline: 'Playful Fall-Guys style bean buddy with expressive pill eyes',
      glbPath: 'assets/models/characters/human.glb',
      defaultColorHex: '#38BDF8',
      previewEmoji: '🫘',
    ),
    CharacterAsset(
      id: 'elf',
      name: 'Jingle the Elf',
      characterType: 'Christmas Elf',
      tagline: 'Cheerful workshop helper who loves wrapping shiny ribbons',
      glbPath: 'assets/models/characters/elf.glb',
      defaultColorHex: '#299E5C',
      previewEmoji: '🧝',
    ),
    CharacterAsset(
      id: 'snowman',
      name: 'Frosty Puff',
      characterType: 'Snowman',
      tagline: 'Three-scoop snow buddy with a bright carrot nose',
      glbPath: 'assets/models/characters/snowman.glb',
      defaultColorHex: '#F8FAFC',
      previewEmoji: '⛄',
    ),
    CharacterAsset(
      id: 'penguin',
      name: 'Pippin Penguin',
      characterType: 'Penguin',
      tagline: 'Waddling Antarctic explorer ready for festive hugs',
      glbPath: 'assets/models/characters/penguin.glb',
      defaultColorHex: '#334155',
      previewEmoji: '🐧',
    ),
    CharacterAsset(
      id: 'reindeer',
      name: 'Rudolph Jr.',
      characterType: 'Reindeer',
      tagline: 'Glowing-nose trailblazer guiding gifts through snowstorms',
      glbPath: 'assets/models/characters/reindeer.glb',
      defaultColorHex: '#B47644',
      previewEmoji: '🦌',
    ),
    CharacterAsset(
      id: 'bear',
      name: 'Cocoa Bear',
      characterType: 'Polar & Cocoa Bear',
      tagline: 'Cuddly winter bear who sips hot chocolate by the cabin',
      glbPath: 'assets/models/characters/bear.glb',
      defaultColorHex: '#F3ECE1',
      previewEmoji: '🐻‍❄️',
    ),
    CharacterAsset(
      id: 'gingerbread',
      name: 'Gingy Mascot',
      characterType: 'Festive Mascot',
      tagline: 'Sweet spiced cookie pal decorated with icing & gumdrops',
      glbPath: 'assets/models/characters/gingerbread.glb',
      defaultColorHex: '#C57B3E',
      previewEmoji: '🍪',
    ),
  ];

  static const List<AccessoryAsset> outfits = <AccessoryAsset>[
    AccessoryAsset(
      id: 'outfit_sweater',
      name: 'Nordic Knit Sweater',
      slot: AccessorySlot.outfit,
      glbPath: 'assets/models/accessories/outfit_sweater.glb',
      previewEmoji: '🧶',
      accentColorHex: '#D12938',
    ),
    AccessoryAsset(
      id: 'outfit_scarf',
      name: 'Crimson Gold Scarf',
      slot: AccessorySlot.outfit,
      glbPath: 'assets/models/accessories/outfit_scarf.glb',
      previewEmoji: '🧣',
      accentColorHex: '#E11D48',
    ),
    AccessoryAsset(
      id: 'outfit_santa_coat',
      name: 'Velvet Santa Trim',
      slot: AccessorySlot.outfit,
      glbPath: 'assets/models/accessories/outfit_santa_coat.glb',
      previewEmoji: '🧥',
      accentColorHex: '#DC2626',
    ),
    AccessoryAsset(
      id: 'outfit_elf_tunic',
      name: 'Jingle Bell Tunic',
      slot: AccessorySlot.outfit,
      glbPath: 'assets/models/accessories/outfit_elf_tunic.glb',
      previewEmoji: '🔔',
      accentColorHex: '#16A34A',
    ),
    AccessoryAsset(
      id: 'outfit_puffer',
      name: 'Glacier Puffer Vest',
      slot: AccessorySlot.outfit,
      glbPath: 'assets/models/accessories/outfit_puffer.glb',
      previewEmoji: '❄️',
      accentColorHex: '#0284C7',
    ),
  ];

  static const List<AccessoryAsset> accessories = <AccessoryAsset>[
    AccessoryAsset(
      id: 'acc_beanie',
      name: 'Pom-Pom Knit Beanie',
      slot: AccessorySlot.accessory,
      glbPath: 'assets/models/accessories/acc_santa_hat.glb',
      previewEmoji: '🧶',
      accentColorHex: '#7C3AED',
    ),
    AccessoryAsset(
      id: 'acc_santa_hat',
      name: 'Classic Santa Hat',
      slot: AccessorySlot.accessory,
      glbPath: 'assets/models/accessories/acc_santa_hat.glb',
      previewEmoji: '🎅',
      accentColorHex: '#DC2626',
    ),
    AccessoryAsset(
      id: 'acc_elf_hat',
      name: 'Jingle Elf Cap',
      slot: AccessorySlot.accessory,
      glbPath: 'assets/models/accessories/acc_elf_hat.glb',
      previewEmoji: '🎄',
      accentColorHex: '#16A34A',
    ),
    AccessoryAsset(
      id: 'acc_antlers',
      name: 'Reindeer Antlers',
      slot: AccessorySlot.accessory,
      glbPath: 'assets/models/accessories/acc_antlers.glb',
      previewEmoji: '🦌',
      accentColorHex: '#92400E',
    ),
    AccessoryAsset(
      id: 'acc_glasses',
      name: 'Golden Cozy Glasses',
      slot: AccessorySlot.accessory,
      glbPath: 'assets/models/accessories/acc_glasses.glb',
      previewEmoji: '👓',
      accentColorHex: '#EAB308',
    ),
    AccessoryAsset(
      id: 'acc_backpack',
      name: 'Summit Gift Pack',
      slot: AccessorySlot.accessory,
      glbPath: 'assets/models/accessories/acc_backpack.glb',
      previewEmoji: '🎒',
      accentColorHex: '#B91C1C',
    ),
    AccessoryAsset(
      id: 'acc_star_crown',
      name: 'Starlight Crown',
      slot: AccessorySlot.accessory,
      glbPath: 'assets/models/accessories/acc_star_crown.glb',
      previewEmoji: '👑',
      accentColorHex: '#FACC15',
    ),
  ];

  static const List<FacialExpressionOption> facialExpressions =
      <FacialExpressionOption>[
    FacialExpressionOption(
      id: 'cheerful',
      name: 'Cheerful Smile',
      emoji: '😊',
      eyeScaleY: 1.0,
      mouthSmileCurvature: 1.0,
    ),
    FacialExpressionOption(
      id: 'starry_joy',
      name: 'Joyful Beam',
      emoji: '😄',
      eyeScaleY: 0.65,
      mouthSmileCurvature: 1.4,
    ),
    FacialExpressionOption(
      id: 'wonder',
      name: 'Holiday Wonder',
      emoji: '🤩',
      eyeScaleY: 1.25,
      mouthSmileCurvature: 0.8,
    ),
    FacialExpressionOption(
      id: 'cozy_calm',
      name: 'Cozy & Peaceful',
      emoji: '😌',
      eyeScaleY: 0.45,
      mouthSmileCurvature: 0.6,
    ),
  ];

  static const List<String> bodyColorPalette = <String>[
    '#299E5C', // Pine Green
    '#DC2626', // Santa Crimson
    '#2563EB', // Winter Cobalt
    '#9333EA', // Sugarplum Violet
    '#EA580C', // Cinnamon Spice
    '#0D9488', // Aurora Teal
    '#DB2777', // Berry Ribbon
    '#F0F9FF', // Fresh Snow
    '#A86E3F', // Reindeer Chestnut
    '#EAB308', // Starlight Gold
  ];

  static const List<String> giftWrapColors = <String>[
    '#DC2626',
    '#16A34A',
    '#2563EB',
    '#9333EA',
    '#E11D48',
    '#D97706',
    '#0891B2',
    '#4F46E5',
  ];

  static const List<String> messageCategories = <String>[
    'Christmas Greeting',
    'Warm Wish',
    'Appreciation',
    'Favorite Memory',
    'Holiday Joke',
    'Friendship Note',
    'Personal Message',
  ];

  static const List<GiftAsset> defaultGifts = <GiftAsset>[
    GiftAsset(
      id: 'present_classic',
      name: 'Classic Ribbon Box',
      assetType: 'Wrapped Present',
      glbPath: 'assets/models/gifts/present_classic.glb',
      defaultColorHex: '#DC2626',
      rarity: GiftRarity.common,
      previewEmoji: '🎁',
      description: 'Crisp holiday wrapping topped with a satin golden bow.',
    ),
    GiftAsset(
      id: 'present_tall',
      name: 'Royal Gift Tower',
      assetType: 'Stacked Present',
      glbPath: 'assets/models/gifts/present_tall.glb',
      defaultColorHex: '#16A34A',
      rarity: GiftRarity.festive,
      previewEmoji: '🎀',
      description: 'Double-decker stacked gift boxes tied together.',
    ),
    GiftAsset(
      id: 'candy_box',
      name: 'Peppermint Sweet Box',
      assetType: 'Candy Box',
      glbPath: 'assets/models/gifts/candy_box.glb',
      defaultColorHex: '#EC4899',
      rarity: GiftRarity.common,
      previewEmoji: '🍬',
      description: 'Round confection tin frosted with white icing ribbon.',
    ),
    GiftAsset(
      id: 'stocking',
      name: 'Stuffed Fireplace Stocking',
      assetType: 'Christmas Stocking',
      glbPath: 'assets/models/gifts/stocking.glb',
      defaultColorHex: '#DC2626',
      rarity: GiftRarity.common,
      previewEmoji: '🧦',
      description: 'Plush velvet stocking overflowing with tiny surprises.',
    ),
    GiftAsset(
      id: 'snow_globe',
      name: 'Enchanted Snow Globe',
      assetType: 'Snow Globe',
      glbPath: 'assets/models/gifts/snow_globe.glb',
      defaultColorHex: '#0EA5E9',
      rarity: GiftRarity.festive,
      previewEmoji: '🔮',
      description: 'Crystal dome sheltering a miniature pine and snowman.',
    ),
    GiftAsset(
      id: 'ornament',
      name: 'Starlight Bauble',
      assetType: 'Christmas Ornament',
      glbPath: 'assets/models/gifts/ornament.glb',
      defaultColorHex: '#E11D48',
      rarity: GiftRarity.common,
      previewEmoji: '🪩',
      description: 'Shimmering metallic tree bauble with a golden crown.',
    ),
    GiftAsset(
      id: 'teddy_bear',
      name: 'Fireside Teddy Bear',
      assetType: 'Teddy Bear',
      glbPath: 'assets/models/gifts/teddy_bear.glb',
      defaultColorHex: '#B45309',
      rarity: GiftRarity.festive,
      previewEmoji: '🧸',
      description: 'Huggable plush bear holding a festive crimson heart.',
    ),
    GiftAsset(
      id: 'mini_tree',
      name: 'Star-Topped Mini Pine',
      assetType: 'Christmas Tree',
      glbPath: 'assets/models/gifts/mini_tree.glb',
      defaultColorHex: '#15803D',
      rarity: GiftRarity.festive,
      previewEmoji: '🎄',
      description: 'Potted evergreen crowned with a glowing golden star.',
    ),
    GiftAsset(
      id: 'gift_bag',
      name: 'Boutique Holiday Tote',
      assetType: 'Gift Bag',
      glbPath: 'assets/models/gifts/gift_bag.glb',
      defaultColorHex: '#2563EB',
      rarity: GiftRarity.common,
      previewEmoji: '🛍️',
      description: 'Festive gift bag with crisp tissue peaks & braided cord.',
    ),
    GiftAsset(
      id: 'candy_cane_bundle',
      name: 'Ribbon Candy Cane',
      assetType: 'Festive Treat',
      glbPath: 'assets/models/gifts/candy_cane_bundle.glb',
      defaultColorHex: '#EF4444',
      rarity: GiftRarity.common,
      previewEmoji: '🍭',
      description: 'Peppermint striped cane wrapped in a holly-green bow.',
    ),
    GiftAsset(
      id: 'lantern_gift',
      name: 'Solstice Glow Lantern',
      assetType: 'Special Festive Gift',
      glbPath: 'assets/models/gifts/lantern_gift.glb',
      defaultColorHex: '#334155',
      rarity: GiftRarity.special,
      previewEmoji: '🏮',
      description: 'Warm winter lantern casting golden candlelight on snow.',
    ),
    GiftAsset(
      id: 'golden_star_box',
      name: 'Celestial Star Chest',
      assetType: 'Special Festive Gift',
      glbPath: 'assets/models/gifts/golden_star_box.glb',
      defaultColorHex: '#7E22CE',
      rarity: GiftRarity.special,
      previewEmoji: '🌟',
      description: 'Legendary royal treasure chest topped with a 3D North Star.',
    ),
  ];

  static const List<EnvironmentPreset> defaultEnvironments =
      <EnvironmentPreset>[
    EnvironmentPreset(
      id: 'frosty_daylight',
      name: 'Frosty Winter Daylight',
      description: 'Soft powder-blue winter sky, bright snowdrifts, and crisp pastel pines.',
      skyTopHex: '#BFDCEA',
      skyBottomHex: '#EBF5FA',
      snowTintHex: '#FFFFFF',
      pineTintHex: '#4CA778',
      glowColorHex: '#F59E0B',
    ),
    EnvironmentPreset(
      id: 'cozy_meadow',
      name: 'Festive Evergreen Diorama',
      description: 'Warm toy-box studio spotlight over lush forest green & glowing garlands.',
      skyTopHex: '#5B626A',
      skyBottomHex: '#848C94',
      snowTintHex: '#2F5E24',
      pineTintHex: '#65C44F',
      glowColorHex: '#FACC15',
    ),
    EnvironmentPreset(
      id: 'classic_village',
      name: 'Starry Christmas Village',
      description: 'Starry twilight sky, glowing timber cabin, and warm lights.',
      skyTopHex: '#0F253E',
      skyBottomHex: '#244A73',
      snowTintHex: '#F4F9FF',
      pineTintHex: '#227C49',
      glowColorHex: '#FBBF24',
    ),
    EnvironmentPreset(
      id: 'candy_christmas',
      name: 'Sugarplum Pastel Dawn',
      description: 'Soft rose-lavender frost and warm peppermint glow.',
      skyTopHex: '#DECFE8',
      skyBottomHex: '#FDF2F8',
      snowTintHex: '#FFF5F7',
      pineTintHex: '#3B9B6E',
      glowColorHex: '#EC4899',
    ),
    EnvironmentPreset(
      id: 'frozen_christmas',
      name: 'Crystal Glacier Morning',
      description: 'Bright arctic sky with diamond ice reflections.',
      skyTopHex: '#93C5FD',
      skyBottomHex: '#EFF6FF',
      snowTintHex: '#F0F9FF',
      pineTintHex: '#2A8A7E',
      glowColorHex: '#0EA5E9',
    ),
    EnvironmentPreset(
      id: 'magical_christmas',
      name: 'Northern Aurora Night',
      description: 'Enchanted indigo night with emerald aurora and golden stardust.',
      skyTopHex: '#131138',
      skyBottomHex: '#2E1E6B',
      snowTintHex: '#F5F3FF',
      pineTintHex: '#28826B',
      glowColorHex: '#C084FC',
    ),
  ];

  static CharacterAsset characterById(
    String id, [
    List<CharacterAsset> pool = defaultCharacters,
  ]) {
    return pool.firstWhere(
      (c) => c.id == id,
      orElse: () => pool.first,
    );
  }

  static GiftAsset giftById(
    String id, [
    List<GiftAsset> pool = defaultGifts,
  ]) {
    return pool.firstWhere(
      (g) => g.id == id,
      orElse: () => pool.first,
    );
  }

  static EnvironmentPreset environmentById(
    String id, [
    List<EnvironmentPreset> pool = defaultEnvironments,
  ]) {
    return pool.firstWhere(
      (e) => e.id == id,
      orElse: () => pool.first,
    );
  }
}

/// Automatically positions incoming gifts on & around the 3D Gift Mountain
/// without overlapping existing gifts or the owner's character (FR-030, FR-031).
class GiftPlacementPlanner {
  static GiftPosition3D computeNextPosition(List<GiftItem> activeGifts) {
    final occupied = activeGifts
        .where((g) => !g.isArchived)
        .map((g) => g.position)
        .toList();
    const goldenAngle = 2.399963229728653;

    // Character stands around (-1.35, 0.0, 0.95), Santa around (1.45, 0.0, 0.95).
    for (int slot = 0; slot < 160; slot++) {
      final tier = slot ~/ 8;
      final angle = (slot * goldenAngle) - 0.55;
      // Bias slightly toward the front-facing slope of the mountain so gifts shine
      final frontBias = 0.22 * math.cos(angle);
      final baseRadius = math.max(0.42, 1.48 - tier * 0.19);
      final x = math.sin(angle) * baseRadius;
      final z = -0.25 + math.cos(angle) * (baseRadius * 0.86) + frontBias;

      // Mountain elevation curve: higher near (-0.15, -0.35), sloping down to 0
      final dx = x + 0.10;
      final dz = z + 0.30;
      final radial = math.sqrt(dx * dx + dz * dz);
      final slopeHeight = math.max(0.0, (1.58 - radial) * 0.62);
      final y = slopeHeight + (tier >= 4 ? (tier - 3) * 0.14 : 0.0);

      // Avoid owner character zone & Santa host zone
      final distToOwner =
          math.sqrt(math.pow(x - (-1.35), 2) + math.pow(z - 0.95, 2));
      final distToSanta =
          math.sqrt(math.pow(x - 1.45, 2) + math.pow(z - 0.95, 2));
      if (distToOwner < 0.62 || distToSanta < 0.62) {
        continue;
      }

      bool overlaps = false;
      for (final p in occupied) {
        final dist = math.sqrt(
          math.pow(x - p.x, 2) +
              math.pow(y - p.y, 2) +
              math.pow(z - p.z, 2),
        );
        if (dist < 0.43) {
          overlaps = true;
          break;
        }
      }
      if (!overlaps) {
        return GiftPosition3D(
          x: double.parse(x.toStringAsFixed(3)),
          y: double.parse(y.toStringAsFixed(3)),
          z: double.parse(z.toStringAsFixed(3)),
          rotationY: double.parse(((slot * 0.77) % (math.pi * 2)).toStringAsFixed(3)),
          scale: tier == 0 ? 1.05 : 0.95,
        );
      }
    }

    return GiftPosition3D(
      x: 0.0,
      y: 1.45 + occupied.length * 0.04,
      z: -0.25,
      rotationY: 0.4,
      scale: 0.92,
    );
  }
}

/// Validates visitor gift submissions & enforces spam/content rules (FR-027, FR-053..FR-057).
class ModerationValidator {
  static const List<String> _blockedTerms = <String>[
    'hate speech',
    'kill yourself',
    'scam link',
    'free crypto',
    'phishing',
    'abuse',
    'profanity_placeholder',
  ];

  static String? validateGiftSubmission({
    required MountainPrivacySettings privacy,
    required String senderName,
    required bool isAnonymous,
    required String message,
    DateTime? lastSubmissionAt,
  }) {
    if (!privacy.isPublicLinkEnabled) {
      return 'This Gift Mountain is currently paused from receiving new gifts.';
    }
    if (lastSubmissionAt != null &&
        DateTime.now().difference(lastSubmissionAt).inSeconds < 5) {
      return 'Santa\'s sleigh is still delivering your last gift! Please wait a few seconds.';
    }
    if (!privacy.allowAnonymousGifts &&
        (isAnonymous || senderName.trim().isEmpty)) {
      return 'The owner requires a sender name or nickname on gifts.';
    }
    final trimmed = message.trim();
    if (!privacy.allowMessageFreeGifts && trimmed.isEmpty) {
      return 'Please write a festive message to include inside your gift.';
    }
    if (trimmed.length > privacy.maxMessageLength) {
      return 'Message must be ${privacy.maxMessageLength} characters or fewer.';
    }
    final lower = '${senderName.toLowerCase()} ${trimmed.toLowerCase()}';
    for (final blocked in _blockedTerms) {
      if (lower.contains(blocked)) {
        return 'Your message contains restricted terms. Please keep Gift Mountain friendly and festive!';
      }
    }
    return null;
  }

  static String sanitizeSlug(String raw) {
    final cleaned = raw
        .toLowerCase()
        .trim()
        .replaceAll(RegExp(r'[^a-z0-9_-]'), '-')
        .replaceAll(RegExp(r'-+'), '-')
        .replaceAll(RegExp(r'^-|-$'), '');
    return cleaned.isEmpty ? 'my-mountain' : cleaned;
  }
}
