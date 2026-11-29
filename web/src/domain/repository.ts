import type { AppUser, GiftItem, GiftMountain } from './models'

export interface LoadedSession {
  readonly user: AppUser
  readonly mountain: GiftMountain
  readonly needsCharacterSetup: boolean
}

export type UnsubscribeFn = () => void

export class EmailAlreadyRegisteredError extends Error {
  readonly email: string

  constructor(email: string) {
    super(`An account with "${email}" already exists. Please log in instead.`)
    this.name = 'EmailAlreadyRegisteredError'
    this.email = email
  }
}

/**
 * Dependency Inversion boundary for account, mountain, and gift persistence.
 */
export interface IMountainWorldRepository {
  observeAuthSession(onSession: (session: LoadedSession | null) => void): UnsubscribeFn
  isEmailRegistered(email: string): Promise<boolean>
  signUp(params: { displayName: string; email: string; password: string }): Promise<LoadedSession>
  signIn(params: { email: string; password: string }): Promise<LoadedSession>
  sendPasswordReset(email: string): Promise<void>
  signOut(): Promise<void>

  markSetupCompleted(userId: string): void
  saveMountain(mountain: GiftMountain, user?: AppUser): Promise<GiftMountain>
  subscribeMountainBySlug(slug: string, onMountain: (mountain: GiftMountain | null) => void): UnsubscribeFn
  subscribeGifts(mountainId: string, onGifts: (gifts: GiftItem[]) => void): UnsubscribeFn

  sendGift(params: {
    mountain: GiftMountain
    existingGifts: readonly GiftItem[]
    giftType: string
    accentColorHex: string
    cardLayoutId?: string
    senderName: string
    isAnonymous: boolean
    message: string
  }): Promise<GiftItem>
  markGiftOpened(mountainId: string, giftId: string): Promise<void>
  toggleGiftArchived(mountainId: string, giftId: string, isArchived: boolean): Promise<void>
  deleteGift(mountainId: string, giftId: string): Promise<void>
}
