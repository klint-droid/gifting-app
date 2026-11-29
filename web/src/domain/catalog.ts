import type {
  AccessoryOption,
  CharacterCustomization,
  CharacterOption,
  CharacterReaction,
  EnvironmentPreset,
  EnvironmentSettings,
  GiftAssetOption,
  GiftCardLayoutOption,
  GiftItem,
  GiftPosition3D,
  OutfitOption,
} from './models'

export const CHARACTERS: readonly CharacterOption[] = [
  { id: 'bean', name: 'Winter Bean', role: 'Party Bean Buddy', emoji: '🫘', defaultColorHex: '#38BDF8' },
  { id: 'santa', name: 'Cozy Santa', role: 'Festive Guardian', emoji: '🎅', defaultColorHex: '#F47280' },
  { id: 'elf', name: 'Jingle Elf', role: 'Workshop Elf', emoji: '🧝', defaultColorHex: '#299E5C' },
  { id: 'snowman', name: 'Frosty Puff', role: 'Snowman Pal', emoji: '⛄', defaultColorHex: '#F8FAFC' },
  { id: 'penguin', name: 'Pippin', role: 'Snow Explorer', emoji: '🐧', defaultColorHex: '#334155' },
  { id: 'reindeer', name: 'Rudolph Jr.', role: 'Trailblazer', emoji: '🦌', defaultColorHex: '#B47644' },
  { id: 'bear', name: 'Cocoa Bear', role: 'Cozy Companion', emoji: '🐻‍❄️', defaultColorHex: '#F3ECE1' },
  { id: 'gingerbread', name: 'Gingy', role: 'Sweet Mascot', emoji: '🍪', defaultColorHex: '#C57B3E' },
]

export const OUTFITS: readonly OutfitOption[] = [
  { id: 'outfit_scarf', name: 'Crimson Scarf', emoji: '🧣' },
  { id: 'outfit_sweater', name: 'Nordic Sweater', emoji: '🧶' },
  { id: 'outfit_santa_coat', name: 'Santa Trim', emoji: '🧥' },
  { id: 'outfit_elf_tunic', name: 'Elf Collar', emoji: '🔔' },
  { id: 'outfit_puffer', name: 'Glacier Puffer', emoji: '❄️' },
]

export const ACCESSORIES: readonly AccessoryOption[] = [
  { id: 'acc_beanie', name: 'Pom-Pom Beanie', emoji: '🧶' },
  { id: 'acc_santa_hat', name: 'Santa Hat', emoji: '🎅' },
  { id: 'acc_elf_hat', name: 'Elf Cap', emoji: '🎄' },
  { id: 'acc_antlers', name: 'Antlers', emoji: '🦌' },
  { id: 'acc_glasses', name: 'Cozy Glasses', emoji: '👓' },
  { id: 'acc_backpack', name: 'Gift Pack', emoji: '🎒' },
  { id: 'acc_star_crown', name: 'Star Crown', emoji: '👑' },
]

export const BODY_COLORS: readonly string[] = [
  '#38BDF8',
  '#F47280',
  '#299E5C',
  '#DC2626',
  '#9333EA',
  '#EA580C',
  '#0D9488',
  '#DB2777',
  '#F0F9FF',
  '#EAB308',
]

export const GIFT_TYPES: readonly GiftAssetOption[] = [
  { id: 'present_classic', name: 'Classic Box', emoji: '🎁', defaultColorHex: '#DC2626' },
  { id: 'present_tall', name: 'Gift Tower', emoji: '🎀', defaultColorHex: '#16A34A' },
  { id: 'candy_box', name: 'Sweet Box', emoji: '🍬', defaultColorHex: '#EC4899' },
  { id: 'snow_globe', name: 'Snow Globe', emoji: '🔮', defaultColorHex: '#0EA5E9' },
  { id: 'teddy_bear', name: 'Teddy Bear', emoji: '🧸', defaultColorHex: '#B45309' },
  { id: 'lantern_gift', name: 'Glow Lantern', emoji: '🏮', defaultColorHex: '#334155' },
  { id: 'golden_star_box', name: 'Star Chest', emoji: '🌟', defaultColorHex: '#7E22CE' },
]

export const GIFT_WRAP_COLORS: readonly string[] = [
  '#DC2626',
  '#16A34A',
  '#2563EB',
  '#9333EA',
  '#E11D48',
  '#D97706',
  '#0891B2',
]

export const CARD_LAYOUTS: readonly GiftCardLayoutOption[] = [
  {
    id: 'classic_crimson',
    name: 'Holly & Crimson',
    emoji: '🎄',
    stamp: 'NORTH POLE POST',
    headline: 'Season’s Greetings',
    swatchHex: '#DC2626',
  },
  {
    id: 'pine_wreath',
    name: 'Evergreen Pine',
    emoji: '🌲',
    stamp: 'WINTER WISHES',
    headline: 'Warm Holiday Cheer',
    swatchHex: '#15803D',
  },
  {
    id: 'starry_midnight',
    name: 'Silent Night',
    emoji: '🌟',
    stamp: 'STARLIGHT EVE',
    headline: 'Merry & Bright',
    swatchHex: '#1E3A5F',
  },
  {
    id: 'candy_cane',
    name: 'Peppermint Joy',
    emoji: '🍬',
    stamp: 'SWEET NOEL',
    headline: 'Joy to Your World',
    swatchHex: '#E11D48',
  },
  {
    id: 'golden_royale',
    name: 'Golden Noel',
    emoji: '✨',
    stamp: 'DEC 25 EDITION',
    headline: 'Golden Tidings',
    swatchHex: '#D97706',
  },
]

export const ENVIRONMENTS: readonly EnvironmentPreset[] = [
  {
    id: 'cozy_meadow',
    name: 'Evergreen Diorama',
    description: 'Lush emerald grass island, candy-cane tree & warm studio glow',
    skyTopHex: '#5B626A',
    skyBottomHex: '#94A0AA',
    snowTintHex: '#2F5E24',
    pineTintHex: '#65C44F',
    glowColorHex: '#FACC15',
  },
  {
    id: 'frosty_daylight',
    name: 'Frosty Daylight',
    description: 'Powder-blue winter sky, bright snowdrifts & crisp pines',
    skyTopHex: '#BFDCEA',
    skyBottomHex: '#EBF5FA',
    snowTintHex: '#FFFFFF',
    pineTintHex: '#4CA778',
    glowColorHex: '#F59E0B',
  },
  {
    id: 'classic_village',
    name: 'Starry Village',
    description: 'Starry twilight sky, glowing cabin & warm golden lights',
    skyTopHex: '#0F253E',
    skyBottomHex: '#244A73',
    snowTintHex: '#F4F9FF',
    pineTintHex: '#227C49',
    glowColorHex: '#FBBF24',
  },
  {
    id: 'candy_christmas',
    name: 'Sugarplum Dawn',
    description: 'Soft rose-lavender frost and warm peppermint glow',
    skyTopHex: '#DECFE8',
    skyBottomHex: '#FDF2F8',
    snowTintHex: '#FFF5F7',
    pineTintHex: '#3B9B6E',
    glowColorHex: '#EC4899',
  },
  {
    id: 'magical_christmas',
    name: 'Aurora Night',
    description: 'Enchanted indigo night with golden stardust',
    skyTopHex: '#131138',
    skyBottomHex: '#2E1E6B',
    snowTintHex: '#F5F3FF',
    pineTintHex: '#28826B',
    glowColorHex: '#C084FC',
  },
]

export const REACTIONS: readonly { id: CharacterReaction; label: string; emoji: string }[] = [
  { id: 'wave', label: 'Wave', emoji: '👋' },
  { id: 'jump', label: 'Jump', emoji: '⭐' },
  { id: 'dance', label: 'Dance', emoji: '💃' },
  { id: 'celebrate', label: 'Celebrate', emoji: '🎉' },
  { id: 'shiver', label: 'Shiver', emoji: '🥶' },
]

export const LANDING_CHARACTER: CharacterCustomization = {
  characterId: 'bean',
  bodyColorHex: '#38BDF8',
  outfitId: 'outfit_scarf',
  accessoryIds: ['acc_beanie'],
  faceId: 'cheerful',
}

export const LANDING_ENVIRONMENT: EnvironmentSettings = {
  environmentId: 'cozy_meadow',
  snowIntensity: 0.72,
  lightingPreset: 'frosty_daylight',
  treeDensity: 4,
  santaHostEnabled: true,
  showCabin: true,
}

export class WorldCatalog {
  static environmentById(id: string): EnvironmentPreset {
    return ENVIRONMENTS.find((e) => e.id === id) ?? ENVIRONMENTS[0]
  }

  static characterById(id: string): CharacterOption {
    return CHARACTERS.find((c) => c.id === id) ?? CHARACTERS[0]
  }

  static giftById(id: string): GiftAssetOption {
    return GIFT_TYPES.find((g) => g.id === id) ?? GIFT_TYPES[0]
  }

  static cardLayoutById(id: string | null | undefined): GiftCardLayoutOption {
    return CARD_LAYOUTS.find((l) => l.id === id) ?? CARD_LAYOUTS[0]
  }
}

export class SlugFormatter {
  static sanitize(raw: string): string {
    const cleaned = raw
      .toLowerCase()
      .trim()
      .replace(/[^a-z0-9_-]/g, '-')
      .replace(/-+/g, '-')
      .replace(/^-|-$/g, '')
    return cleaned || 'my-mountain'
  }

  static routeSlugFromLocation(): string | null {
    const hashMatch = window.location.hash.match(/^#\/m\/([^/?#]+)/)
    if (hashMatch?.[1]) return SlugFormatter.sanitize(decodeURIComponent(hashMatch[1]))
    const pathMatch = window.location.pathname.match(/^\/m\/([^/]+)\/?$/)
    if (pathMatch?.[1]) return SlugFormatter.sanitize(decodeURIComponent(pathMatch[1]))
    return null
  }
}

export class GiftPlacementPlanner {
  static computeNextPosition(existing: readonly GiftItem[]): GiftPosition3D {
    const occupied = existing.filter((g) => !g.isArchived).map((g) => g.position)
    const goldenAngle = 2.399963229728653

    for (let slot = 0; slot < 120; slot += 1) {
      const tier = Math.floor(slot / 8)
      const angle = slot * goldenAngle - 0.55
      const frontBias = 0.22 * Math.cos(angle)
      const baseRadius = Math.max(0.55, 1.55 - tier * 0.18)
      const x = Math.sin(angle) * baseRadius
      const z = -0.25 + Math.cos(angle) * (baseRadius * 0.86) + frontBias
      const radial = Math.hypot(x + 0.1, z + 0.3)
      const y = Math.max(0.05, (1.45 - radial) * 0.45)

      const overlaps = occupied.some((p) => Math.hypot(x - p.x, y - p.y, z - p.z) < 0.48)
      if (!overlaps) {
        return {
          x: Number(x.toFixed(3)),
          y: Number(y.toFixed(3)),
          z: Number(z.toFixed(3)),
          rotationY: Number(((slot * 0.77) % (Math.PI * 2)).toFixed(3)),
          scale: tier === 0 ? 1.05 : 0.95,
        }
      }
    }
    return { x: 0.9, y: 0.12, z: 1.25, rotationY: 0.3, scale: 1 }
  }
}

export class GiftUnlockPolicy {
  static nextChristmasIso(now = new Date()): string {
    const year =
      now.getMonth() === 11 && now.getDate() > 25 ? now.getFullYear() + 1 : now.getFullYear()
    return `${year}-12-25T00:00:00`
  }

  static toDateInputValue(unlockAt: string | null | undefined, now = new Date()): string {
    if (!unlockAt) return GiftUnlockPolicy.nextChristmasIso(now).slice(0, 10)
    const match = unlockAt.match(/^(\d{4}-\d{2}-\d{2})/)
    if (match?.[1]) return match[1]
    const parsed = new Date(unlockAt)
    if (Number.isNaN(parsed.getTime())) return GiftUnlockPolicy.nextChristmasIso(now).slice(0, 10)
    return parsed.toISOString().slice(0, 10)
  }

  static fromDateInputValue(dateStr: string): string | null {
    const trimmed = dateStr.trim()
    if (!trimmed) return null
    return `${trimmed}T00:00:00`
  }

  static isLocked(unlockAt: string | null | undefined, now = new Date()): boolean {
    if (!unlockAt) return false
    const target = new Date(unlockAt)
    if (Number.isNaN(target.getTime())) return false
    return now.getTime() < target.getTime()
  }

  static formatShortDate(unlockAt: string | null | undefined): string {
    if (!unlockAt) return 'Now'
    const target = new Date(unlockAt)
    if (Number.isNaN(target.getTime())) return 'Now'
    return target.toLocaleDateString('en-US', { month: 'short', day: 'numeric' })
  }

  static formatFullDate(unlockAt: string | null | undefined): string {
    if (!unlockAt) return 'Anytime'
    const target = new Date(unlockAt)
    if (Number.isNaN(target.getTime())) return 'Anytime'
    return target.toLocaleDateString('en-US', { month: 'short', day: 'numeric', year: 'numeric' })
  }

  static remainingLabel(unlockAt: string | null | undefined, now = new Date()): string {
    if (!unlockAt) return 'Unlocked now'
    const target = new Date(unlockAt)
    if (Number.isNaN(target.getTime())) return 'Unlocked now'
    const diffMs = target.getTime() - now.getTime()
    if (diffMs <= 0) return 'Unlocked now'
    const days = Math.ceil(diffMs / (1000 * 60 * 60 * 24))
    return days === 1 ? '1 day left' : `${days} days left`
  }
}
