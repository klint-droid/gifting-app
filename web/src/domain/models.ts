export type CharacterReaction =
  | 'idle'
  | 'wave'
  | 'jump'
  | 'dance'
  | 'celebrate'
  | 'openGift'
  | 'shiver'

export interface CharacterOption {
  readonly id: string
  readonly name: string
  readonly role: string
  readonly emoji: string
  readonly defaultColorHex: string
}

export interface OutfitOption {
  readonly id: string
  readonly name: string
  readonly emoji: string
}

export interface AccessoryOption {
  readonly id: string
  readonly name: string
  readonly emoji: string
}

export interface EnvironmentPreset {
  readonly id: string
  readonly name: string
  readonly description: string
  readonly skyTopHex: string
  readonly skyBottomHex: string
  readonly snowTintHex: string
  readonly pineTintHex: string
  readonly glowColorHex: string
}

export interface GiftAssetOption {
  readonly id: string
  readonly name: string
  readonly emoji: string
  readonly defaultColorHex: string
}

export interface GiftCardLayoutOption {
  readonly id: string
  readonly name: string
  readonly emoji: string
  readonly stamp: string
  readonly headline: string
  readonly swatchHex: string
}

export interface CharacterCustomization {
  readonly characterId: string
  readonly bodyColorHex: string
  readonly outfitId: string | null
  readonly accessoryIds: readonly string[]
  readonly faceId: string
}

export interface EnvironmentSettings {
  readonly environmentId: string
  readonly snowIntensity: number
  readonly lightingPreset: string
  readonly treeDensity: number
  readonly santaHostEnabled: boolean
  readonly showCabin: boolean
}

export interface MountainPrivacySettings {
  readonly isPublicLinkEnabled: boolean
  readonly allowAnonymousGifts: boolean
  readonly allowMessageFreeGifts: boolean
  readonly maxMessageLength: number
  readonly giftUnlockAt?: string | null
  readonly emailNotificationsEnabled?: boolean
}

export interface GiftPosition3D {
  readonly x: number
  readonly y: number
  readonly z: number
  readonly rotationY: number
  readonly scale: number
}

export interface GiftItem {
  readonly giftId: string
  readonly mountainId: string
  readonly senderName: string
  readonly isAnonymous: boolean
  readonly giftType: string
  readonly giftAssetPath: string
  readonly accentColorHex: string
  readonly messageCategory: string
  readonly message: string
  readonly isOpened: boolean
  readonly isArchived: boolean
  readonly position: GiftPosition3D
  readonly createdAt: string
}

export interface GiftMountain {
  readonly mountainId: string
  readonly ownerId: string
  readonly ownerDisplayName: string
  readonly uniqueSlug: string
  readonly title: string
  readonly welcomeNote: string
  readonly environmentSettings: EnvironmentSettings
  readonly characterCustomization: CharacterCustomization
  readonly privacySettings: MountainPrivacySettings
  readonly createdAt: string
  readonly updatedAt: string
}

export interface AppUser {
  readonly userId: string
  readonly username: string
  readonly email: string
  readonly displayName: string
  readonly mountainSlug: string
  readonly role: 'owner' | 'admin'
  readonly createdAt: string
}
