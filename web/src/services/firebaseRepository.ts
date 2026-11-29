import { initializeApp } from 'firebase/app'
import {
  browserLocalPersistence,
  createUserWithEmailAndPassword,
  fetchSignInMethodsForEmail,
  getAuth,
  onAuthStateChanged,
  sendPasswordResetEmail,
  setPersistence,
  signInWithEmailAndPassword,
  signOut as fbSignOut,
  updateProfile as fbUpdateProfile,
  type Auth,
  type User as FirebaseUser,
} from 'firebase/auth'
import {
  collection,
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  getFirestore,
  limit,
  onSnapshot,
  orderBy,
  query,
  setDoc,
  updateDoc,
  where,
  writeBatch,
  type Firestore,
} from 'firebase/firestore'
import { GiftPlacementPlanner, SlugFormatter } from '../domain/catalog'
import type { AppUser, GiftItem, GiftMountain } from '../domain/models'
import {
  EmailAlreadyRegisteredError,
  type IMountainWorldRepository,
  type LoadedSession,
  type UnsubscribeFn,
} from '../domain/repository'
import { freeEmailNotifier } from './emailNotifier'

const firebaseConfig = {
  apiKey: 'AIzaSyByNtfgZEv3tacpEfNsJdA_zRXv4hEl1Ow',
  authDomain: 'gifting-app-a790f.firebaseapp.com',
  projectId: 'gifting-app-a790f',
  storageBucket: 'gifting-app-a790f.firebasestorage.app',
  messagingSenderId: '234360714102',
  appId: '1:234360714102:web:c25671cf9d8124d8444057',
}

const SETUP_DONE_PREFIX = 'gm_setup_done_'

export class FirebaseMountainRepository implements IMountainWorldRepository {
  private readonly auth: Auth
  private readonly db: Firestore

  constructor() {
    const app = initializeApp(firebaseConfig)
    this.auth = getAuth(app)
    this.db = getFirestore(app)
    void setPersistence(this.auth, browserLocalPersistence).catch(() => {})
  }

  markSetupCompleted(userId: string): void {
    try {
      window.localStorage.setItem(`${SETUP_DONE_PREFIX}${userId}`, '1')
    } catch {
      // Ignore storage quota errors
    }
  }

  private isSetupCompleted(userId: string): boolean {
    try {
      return window.localStorage.getItem(`${SETUP_DONE_PREFIX}${userId}`) === '1'
    } catch {
      return false
    }
  }

  observeAuthSession(onSession: (session: LoadedSession | null) => void): UnsubscribeFn {
    return onAuthStateChanged(this.auth, async (fbUser) => {
      if (!fbUser) {
        onSession(null)
        return
      }
      try {
        onSession(await this.hydrateSession(fbUser, false))
      } catch {
        onSession(null)
      }
    })
  }

  async isEmailRegistered(email: string): Promise<boolean> {
    const cleanEmail = email.trim().toLowerCase()
    if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(cleanEmail)) return false
    try {
      const methods = await fetchSignInMethodsForEmail(this.auth, cleanEmail)
      return methods.length > 0
    } catch {
      return false
    }
  }

  async signUp(params: { displayName: string; email: string; password: string }): Promise<LoadedSession> {
    const cleanEmail = params.email.trim().toLowerCase()
    if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(cleanEmail)) {
      throw new Error('Please enter a valid email address.')
    }

    if (await this.isEmailRegistered(cleanEmail)) {
      throw new EmailAlreadyRegisteredError(cleanEmail)
    }

    try {
      const cred = await createUserWithEmailAndPassword(this.auth, cleanEmail, params.password)
      const cleanName = params.displayName.trim() || 'Explorer'
      await fbUpdateProfile(cred.user, { displayName: cleanName })

      const uid = cred.user.uid
      const mountainId = `mtn_${uid}`
      const slug = await this.allocateUniqueSlug(cleanName, mountainId, uid)
      const now = new Date().toISOString()

      const appUser: AppUser = {
        userId: uid,
        username: slug,
        email: cleanEmail,
        displayName: cleanName,
        mountainSlug: slug,
        role: 'owner',
        createdAt: now,
      }
      const mountain = this.createDefaultMountain(uid, cleanName, slug, now)

      const batch = writeBatch(this.db)
      batch.set(doc(this.db, 'users', uid), appUser)
      batch.set(doc(this.db, 'mountains', mountainId), {
        ...mountain,
        environmentId: mountain.environmentSettings.environmentId,
      })
      batch.set(doc(this.db, 'mountain_slugs', slug), {
        mountainId,
        ownerId: uid,
        updatedAt: now,
      })
      await batch.commit()

      freeEmailNotifier.syncOwnerSubscription({
        mountainId,
        ownerName: cleanName,
        email: cleanEmail,
        enabled: true,
      })

      return { user: appUser, mountain, needsCharacterSetup: true }
    } catch (err) {
      const code = (err as { code?: string })?.code ?? ''
      if (code === 'auth/email-already-in-use') {
        throw new EmailAlreadyRegisteredError(cleanEmail)
      }
      throw new Error(this.friendlyAuthError(err))
    }
  }

  async signIn(params: { email: string; password: string }): Promise<LoadedSession> {
    try {
      const cred = await signInWithEmailAndPassword(this.auth, params.email.trim().toLowerCase(), params.password)
      return await this.hydrateSession(cred.user, false)
    } catch (err) {
      throw new Error(this.friendlyAuthError(err))
    }
  }

  async sendPasswordReset(email: string): Promise<void> {
    const cleanEmail = email.trim().toLowerCase()
    if (!cleanEmail) throw new Error('Enter your email address first.')
    try {
      await sendPasswordResetEmail(this.auth, cleanEmail)
    } catch (err) {
      throw new Error(this.friendlyAuthError(err))
    }
  }

  async signOut(): Promise<void> {
    await fbSignOut(this.auth)
  }

  async saveMountain(mountain: GiftMountain, user?: AppUser): Promise<GiftMountain> {
    let cleanSlug = SlugFormatter.sanitize(mountain.uniqueSlug)
    if (cleanSlug.length < 2) cleanSlug = `mtn-${cleanSlug}`

    const available = await this.isSlugAvailable(cleanSlug, mountain.mountainId)
    if (!available) {
      throw new Error(`The link handle "/m/${cleanSlug}" is already taken.`)
    }

    const prevSnap = await getDoc(doc(this.db, 'mountains', mountain.mountainId))
    const prevSlug = prevSnap.exists() ? (prevSnap.data()?.uniqueSlug as string | undefined) : undefined

    const updated: GiftMountain = {
      ...mountain,
      uniqueSlug: cleanSlug,
      updatedAt: new Date().toISOString(),
    }

    const batch = writeBatch(this.db)
    batch.set(
      doc(this.db, 'mountains', updated.mountainId),
      { ...updated, environmentId: updated.environmentSettings.environmentId },
      { merge: true },
    )

    if (prevSlug && prevSlug !== cleanSlug) {
      const oldSlugSnap = await getDoc(doc(this.db, 'mountain_slugs', prevSlug))
      if (oldSlugSnap.exists() && oldSlugSnap.data()?.ownerId === updated.ownerId) {
        batch.delete(doc(this.db, 'mountain_slugs', prevSlug))
      }
    }

    batch.set(doc(this.db, 'mountain_slugs', cleanSlug), {
      mountainId: updated.mountainId,
      ownerId: updated.ownerId,
      updatedAt: updated.updatedAt,
    })

    if (user) {
      batch.set(
        doc(this.db, 'users', user.userId),
        { ...user, displayName: updated.ownerDisplayName, mountainSlug: cleanSlug },
        { merge: true },
      )
    }

    await batch.commit()
    this.markSetupCompleted(updated.ownerId)
    if (user?.email) {
      freeEmailNotifier.syncOwnerSubscription({
        mountainId: updated.mountainId,
        ownerName: updated.ownerDisplayName,
        email: user.email,
        enabled: updated.privacySettings.emailNotificationsEnabled !== false,
      })
    }
    return updated
  }

  subscribeMountainBySlug(slug: string, onMountain: (mountain: GiftMountain | null) => void): UnsubscribeFn {
    const clean = SlugFormatter.sanitize(slug)
    let unsubMountain: UnsubscribeFn | null = null

    const unsubSlug = onSnapshot(
      doc(this.db, 'mountain_slugs', clean),
      async (slugSnap) => {
        if (unsubMountain) {
          unsubMountain()
          unsubMountain = null
        }
        const mountainId = slugSnap.data()?.mountainId as string | undefined
        if (slugSnap.exists() && mountainId) {
          unsubMountain = onSnapshot(
            doc(this.db, 'mountains', mountainId),
            (mtnSnap) => onMountain(mtnSnap.exists() ? this.normalizeMountain(mtnSnap.data()) : null),
            () => onMountain(null),
          )
          return
        }

        try {
          const q = query(
            collection(this.db, 'mountains'),
            where('uniqueSlug', '==', clean),
            where('privacySettings.isPublicLinkEnabled', '==', true),
            limit(1),
          )
          const snap = await getDocs(q)
          if (!snap.empty) {
            onMountain(this.normalizeMountain(snap.docs[0].data()))
            return
          }
        } catch {
          // Ignore fallback query error
        }
        onMountain(null)
      },
      () => onMountain(null),
    )

    return () => {
      unsubSlug()
      if (unsubMountain) unsubMountain()
    }
  }

  subscribeGifts(mountainId: string, onGifts: (gifts: GiftItem[]) => void): UnsubscribeFn {
    const q = query(collection(this.db, 'mountains', mountainId, 'gifts'), orderBy('createdAt', 'asc'))
    return onSnapshot(q, (snap) => {
      onGifts(snap.docs.map((d) => this.normalizeGift(d.id, mountainId, d.data())))
    })
  }

  async sendGift(params: {
    mountain: GiftMountain
    existingGifts: readonly GiftItem[]
    giftType: string
    accentColorHex: string
    cardLayoutId?: string
    senderName: string
    isAnonymous: boolean
    message: string
  }): Promise<GiftItem> {
    const ref = doc(collection(this.db, 'mountains', params.mountain.mountainId, 'gifts'))
    const item: GiftItem = {
      giftId: ref.id,
      mountainId: params.mountain.mountainId,
      senderName: params.isAnonymous ? 'Anonymous' : params.senderName.trim() || 'Friend',
      isAnonymous: params.isAnonymous,
      giftType: params.giftType,
      giftAssetPath: `assets/models/gifts/${params.giftType}.glb`,
      accentColorHex: params.accentColorHex,
      messageCategory: params.cardLayoutId?.trim() || 'classic_crimson',
      message: params.message.trim(),
      isOpened: false,
      isArchived: false,
      position: GiftPlacementPlanner.computeNextPosition(params.existingGifts),
      createdAt: new Date().toISOString(),
    }
    await setDoc(ref, item)
    freeEmailNotifier.notifyGiftSent({ mountain: params.mountain, gift: item })
    return item
  }

  async markGiftOpened(mountainId: string, giftId: string): Promise<void> {
    await updateDoc(doc(this.db, 'mountains', mountainId, 'gifts', giftId), { isOpened: true })
  }

  async toggleGiftArchived(mountainId: string, giftId: string, isArchived: boolean): Promise<void> {
    await updateDoc(doc(this.db, 'mountains', mountainId, 'gifts', giftId), { isArchived })
  }

  async deleteGift(mountainId: string, giftId: string): Promise<void> {
    await deleteDoc(doc(this.db, 'mountains', mountainId, 'gifts', giftId))
  }

  private async isSlugAvailable(slug: string, excludeMountainId?: string): Promise<boolean> {
    const clean = SlugFormatter.sanitize(slug)
    if (clean.length < 2) return false
    const snap = await getDoc(doc(this.db, 'mountain_slugs', clean))
    if (!snap.exists()) return true
    const existingId = snap.data()?.mountainId as string | undefined
    return Boolean(excludeMountainId && existingId === excludeMountainId)
  }

  private async allocateUniqueSlug(preferred: string, mountainId: string, uid: string): Promise<string> {
    let slug = SlugFormatter.sanitize(preferred)
    if (slug.length < 2) slug = `mtn-${slug}`
    if (!(await this.isSlugAvailable(slug, mountainId))) {
      slug = `${slug}-${uid.slice(0, 4).toLowerCase()}`
    }
    return slug
  }

  private async findOwnerMountain(uid: string): Promise<GiftMountain | null> {
    const directSnap = await getDoc(doc(this.db, 'mountains', `mtn_${uid}`))
    if (directSnap.exists()) return this.normalizeMountain(directSnap.data())
    const q = query(collection(this.db, 'mountains'), where('ownerId', '==', uid), limit(1))
    const listSnap = await getDocs(q)
    return listSnap.empty ? null : this.normalizeMountain(listSnap.docs[0].data())
  }

  private async hydrateSession(fbUser: FirebaseUser, isNewSignUp: boolean): Promise<LoadedSession> {
    const existingMountain = await this.findOwnerMountain(fbUser.uid)
    const userSnap = await getDoc(doc(this.db, 'users', fbUser.uid))

    let appUser: AppUser
    if (userSnap.exists()) {
      const u = userSnap.data()
      appUser = {
        userId: fbUser.uid,
        username: String(u.username ?? ''),
        email: String(u.email ?? fbUser.email ?? ''),
        displayName: String(u.displayName ?? fbUser.displayName ?? 'Explorer'),
        mountainSlug: existingMountain?.uniqueSlug ?? String(u.mountainSlug ?? ''),
        role: u.role === 'admin' ? 'admin' : 'owner',
        createdAt: String(u.createdAt ?? new Date().toISOString()),
      }
    } else {
      const fallbackName =
        existingMountain?.ownerDisplayName ||
        fbUser.displayName?.trim() ||
        fbUser.email?.split('@')[0] ||
        'Explorer'
      const slug =
        existingMountain?.uniqueSlug ||
        (await this.allocateUniqueSlug(fallbackName, `mtn_${fbUser.uid}`, fbUser.uid))
      appUser = {
        userId: fbUser.uid,
        username: slug,
        email: fbUser.email ?? '',
        displayName: fallbackName,
        mountainSlug: slug,
        role: 'owner',
        createdAt: new Date().toISOString(),
      }
      await setDoc(doc(this.db, 'users', fbUser.uid), appUser)
    }

    if (existingMountain) {
      this.markSetupCompleted(fbUser.uid)
      if (appUser.email) {
        freeEmailNotifier.syncOwnerSubscription({
          mountainId: existingMountain.mountainId,
          ownerName: existingMountain.ownerDisplayName,
          email: appUser.email,
          enabled: existingMountain.privacySettings.emailNotificationsEnabled !== false,
        })
      }
      return { user: appUser, mountain: existingMountain, needsCharacterSetup: false }
    }

    const now = new Date().toISOString()
    const slug = await this.allocateUniqueSlug(
      appUser.mountainSlug || appUser.displayName,
      `mtn_${fbUser.uid}`,
      fbUser.uid,
    )
    const createdMountain = this.createDefaultMountain(fbUser.uid, appUser.displayName, slug, now)
    await this.saveMountain(createdMountain, appUser)

    const needsSetup = isNewSignUp && !this.isSetupCompleted(fbUser.uid)
    if (!needsSetup) this.markSetupCompleted(fbUser.uid)

    return {
      user: { ...appUser, mountainSlug: slug },
      mountain: createdMountain,
      needsCharacterSetup: needsSetup,
    }
  }

  private createDefaultMountain(uid: string, displayName: string, slug: string, now: string): GiftMountain {
    return {
      mountainId: `mtn_${uid}`,
      ownerId: uid,
      ownerDisplayName: displayName,
      uniqueSlug: slug,
      title: `${displayName}'s Gift Mountain`,
      welcomeNote: 'Welcome to my Christmas world! Pick a 3D gift and leave a holiday wish!',
      environmentSettings: {
        environmentId: 'cozy_meadow',
        snowIntensity: 0.72,
        lightingPreset: 'frosty_daylight',
        treeDensity: 5,
        santaHostEnabled: true,
        showCabin: true,
      },
      characterCustomization: {
        characterId: 'bean',
        bodyColorHex: '#38BDF8',
        outfitId: 'outfit_scarf',
        accessoryIds: ['acc_beanie'],
        faceId: 'cheerful',
      },
      privacySettings: {
        isPublicLinkEnabled: true,
        allowAnonymousGifts: true,
        allowMessageFreeGifts: false,
        maxMessageLength: 320,
        giftUnlockAt: null,
        emailNotificationsEnabled: true,
      },
      createdAt: now,
      updatedAt: now,
    }
  }

  private normalizeMountain(raw: Record<string, unknown>): GiftMountain {
    const env = (raw.environmentSettings as Record<string, unknown>) ?? {}
    const cust = (raw.characterCustomization as Record<string, unknown>) ?? {}
    const priv = (raw.privacySettings as Record<string, unknown>) ?? {}

    return {
      mountainId: String(raw.mountainId ?? ''),
      ownerId: String(raw.ownerId ?? ''),
      ownerDisplayName: String(raw.ownerDisplayName ?? 'Explorer'),
      uniqueSlug: String(raw.uniqueSlug ?? 'my-mountain'),
      title: String(raw.title ?? 'Gift Mountain'),
      welcomeNote: String(
        raw.welcomeNote ?? 'Welcome to my Christmas world! Pick a 3D gift and leave a holiday wish!',
      ),
      environmentSettings: {
        environmentId: String(env.environmentId ?? 'cozy_meadow'),
        snowIntensity: Number(env.snowIntensity ?? 0.7),
        lightingPreset: String(env.lightingPreset ?? 'frosty_daylight'),
        treeDensity: Number(env.treeDensity ?? 5),
        santaHostEnabled: env.santaHostEnabled !== false,
        showCabin: env.showCabin !== false,
      },
      characterCustomization: {
        characterId: String(cust.characterId ?? 'bean'),
        bodyColorHex: String(cust.bodyColorHex ?? '#38BDF8'),
        outfitId: (cust.outfitId as string | null) ?? null,
        accessoryIds: Array.isArray(cust.accessoryIds) ? cust.accessoryIds.map(String) : ['acc_beanie'],
        faceId: String(cust.faceId ?? 'cheerful'),
      },
      privacySettings: {
        isPublicLinkEnabled: priv.isPublicLinkEnabled !== false,
        allowAnonymousGifts: priv.allowAnonymousGifts !== false,
        allowMessageFreeGifts: Boolean(priv.allowMessageFreeGifts ?? false),
        maxMessageLength: Number(priv.maxMessageLength ?? 320),
        giftUnlockAt:
          typeof priv.giftUnlockAt === 'string' && priv.giftUnlockAt.trim()
            ? priv.giftUnlockAt
            : null,
        emailNotificationsEnabled: priv.emailNotificationsEnabled !== false,
      },
      createdAt: String(raw.createdAt ?? new Date().toISOString()),
      updatedAt: String(raw.updatedAt ?? new Date().toISOString()),
    }
  }

  private normalizeGift(id: string, mountainId: string, data: Record<string, unknown>): GiftItem {
    return {
      giftId: String(data.giftId ?? id),
      mountainId: String(data.mountainId ?? mountainId),
      senderName: String(data.senderName ?? 'Friend'),
      isAnonymous: Boolean(data.isAnonymous),
      giftType: String(data.giftType ?? 'present_classic'),
      giftAssetPath: String(data.giftAssetPath ?? 'assets/models/gifts/present_classic.glb'),
      accentColorHex: String(data.accentColorHex ?? '#DC2626'),
      messageCategory: String(data.messageCategory ?? 'Christmas Greeting'),
      message: String(data.message ?? ''),
      isOpened: Boolean(data.isOpened),
      isArchived: Boolean(data.isArchived),
      position: (data.position as GiftItem['position']) ?? { x: 0, y: 0.1, z: 1.1, rotationY: 0, scale: 1 },
      createdAt: String(data.createdAt ?? new Date().toISOString()),
    }
  }

  private friendlyAuthError(err: unknown): string {
    const code = (err as { code?: string })?.code ?? ''
    switch (code) {
      case 'auth/email-already-in-use':
        return 'An account with this email already exists. Please log in instead.'
      case 'auth/invalid-email':
        return 'Please enter a valid email address.'
      case 'auth/weak-password':
        return 'Password must be at least 6 characters long.'
      case 'auth/user-not-found':
      case 'auth/wrong-password':
      case 'auth/invalid-credential':
        return 'Incorrect email or password. Please check and try again.'
      case 'auth/too-many-requests':
        return 'Too many attempts right now. Please wait a moment.'
      case 'auth/network-request-failed':
        return 'Network error while connecting to Firebase. Check your internet connection.'
      default:
        return (err as Error)?.message || 'Authentication failed. Please try again.'
    }
  }
}

export const mountainRepository: IMountainWorldRepository = new FirebaseMountainRepository()
