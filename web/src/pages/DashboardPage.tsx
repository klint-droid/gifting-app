import { lazy, Suspense, useEffect, useMemo, useState } from 'react'
import { Eye, Gift, LogIn, Mountain, Palette, Share2, Smile, Sparkles, UserRound } from 'lucide-react'
import { REACTIONS, SlugFormatter, GiftUnlockPolicy } from '../domain/catalog'
import type {
  AppUser,
  CharacterCustomization,
  CharacterReaction,
  EnvironmentSettings,
  GiftItem,
  GiftMountain,
} from '../domain/models'
import type { IMountainWorldRepository } from '../domain/repository'
import { AccountModal } from '../components/modals/AccountModal'
import type { AuthMode } from '../components/modals/AuthModal'
import { CustomizeDrawer } from '../components/modals/CustomizeDrawer'
import { GiftsInboxModal } from '../components/modals/GiftsInboxModal'
import { GiftUnwrapModal } from '../components/modals/GiftUnwrapModal'
import { SendGiftModal } from '../components/modals/SendGiftModal'
import { ShareModal } from '../components/modals/ShareModal'

const WinterMountainScene = lazy(() => import('../components/WinterMountainScene'))

type ActiveModal = null | 'actions' | 'gifts' | 'customize' | 'share' | 'account' | 'send-gift'

interface DashboardPageProps {
  user: AppUser | null
  mountain: GiftMountain
  gifts: readonly GiftItem[]
  repository: IMountainWorldRepository
  initialVisitorPreview?: boolean
  onOpenAuth: (mode: AuthMode) => void
  onReturnToMyMountain?: () => void
  onMountainUpdated: (m: GiftMountain) => void
  onSignOut: () => void
}

export function DashboardPage({
  user,
  mountain,
  gifts,
  repository,
  initialVisitorPreview = false,
  onOpenAuth,
  onReturnToMyMountain,
  onMountainUpdated,
  onSignOut,
}: DashboardPageProps) {
  const [activeModal, setActiveModal] = useState<ActiveModal>(null)
  const [activeGift, setActiveGift] = useState<GiftItem | null>(null)
  const [previewAsVisitor, setPreviewAsVisitor] = useState(initialVisitorPreview)
  const [reaction, setReaction] = useState<CharacterReaction>('wave')
  const [reactionNonce, setReactionNonce] = useState(0)

  const [draftCust, setDraftCust] = useState<CharacterCustomization>(mountain.characterCustomization)
  const [draftEnv, setDraftEnv] = useState<EnvironmentSettings>(mountain.environmentSettings)
  const [draftTitle, setDraftTitle] = useState(mountain.title)
  const [draftSlug, setDraftSlug] = useState(mountain.uniqueSlug)
  const [draftUnlockAt, setDraftUnlockAt] = useState<string | null>(
    mountain.privacySettings.giftUnlockAt ?? null,
  )
  const [savingCustomize, setSavingCustomize] = useState(false)
  const [customizeError, setCustomizeError] = useState('')

  useEffect(() => {
    setDraftCust(mountain.characterCustomization)
    setDraftEnv(mountain.environmentSettings)
    setDraftTitle(mountain.title)
    setDraftSlug(mountain.uniqueSlug)
    setDraftUnlockAt(mountain.privacySettings.giftUnlockAt ?? null)
  }, [mountain])

  const canManage = Boolean(user && (user.userId === mountain.ownerId || user.role === 'admin'))
  const isOwner = canManage && !previewAsVisitor
  const visibleGifts = useMemo(() => gifts.filter((g) => !g.isArchived), [gifts])
  const unopenedCount = useMemo(() => visibleGifts.filter((g) => !g.isOpened).length, [visibleGifts])
  const liveChar = activeModal === 'customize' ? draftCust : mountain.characterCustomization
  const liveEnv = activeModal === 'customize' ? draftEnv : mountain.environmentSettings
  const liveUnlockAt =
    activeModal === 'customize' ? draftUnlockAt : (mountain.privacySettings.giftUnlockAt ?? null)
  const giftsLocked = GiftUnlockPolicy.isLocked(liveUnlockAt)
  const unlockDateLabel = GiftUnlockPolicy.formatFullDate(liveUnlockAt)
  const shareUrl = `${window.location.origin}/#/m/${mountain.uniqueSlug}`

  const triggerReaction = (next: CharacterReaction) => {
    setReaction(next)
    setReactionNonce((n) => n + 1)
  }

  async function handleSaveCustomize(e: React.FormEvent) {
    e.preventDefault()
    if (!user) return
    setSavingCustomize(true)
    setCustomizeError('')
    try {
      const saved = await repository.saveMountain(
        {
          ...mountain,
          title: draftTitle.trim() || `${user.displayName}'s Gift Mountain`,
          uniqueSlug: SlugFormatter.sanitize(draftSlug),
          characterCustomization: draftCust,
          environmentSettings: draftEnv,
          privacySettings: {
            ...mountain.privacySettings,
            giftUnlockAt: draftUnlockAt,
          },
        },
        user,
      )
      onMountainUpdated(saved)
      setActiveModal(null)
      triggerReaction('celebrate')
    } catch (err) {
      setCustomizeError((err as Error).message)
    } finally {
      setSavingCustomize(false)
    }
  }

  async function handleOpenGift(gift: GiftItem) {
    setActiveGift(gift)
    triggerReaction(giftsLocked ? 'wave' : 'openGift')
    if (isOwner && !giftsLocked && !gift.isOpened) {
      await repository.markGiftOpened(mountain.mountainId, gift.giftId)
    }
  }

  async function handleSaveAccount(newName: string, emailNotificationsEnabled: boolean) {
    if (!user) return
    const saved = await repository.saveMountain(
      {
        ...mountain,
        ownerDisplayName: newName,
        title: `${newName}'s Gift Mountain`,
        privacySettings: {
          ...mountain.privacySettings,
          emailNotificationsEnabled,
        },
      },
      { ...user, displayName: newName },
    )
    onMountainUpdated(saved)
  }

  async function handleSendGift(payload: {
    giftType: string
    accentColorHex: string
    cardLayoutId: string
    senderName: string
    isAnonymous: boolean
    message: string
  }) {
    await repository.sendGift({
      mountain,
      existingGifts: gifts,
      ...payload,
    })
    setActiveModal(null)
    triggerReaction('celebrate')
  }

  return (
    <main className="dashboard-screen full-assets-mode">
      <div className="scene-wrap full-stage">
        <Suspense fallback={<div className="winter-scene winter-scene-loading">Loading your 3D world…</div>}>
          <WinterMountainScene
            character={liveChar}
            environment={liveEnv}
            gifts={visibleGifts}
            giftUnlockAt={liveUnlockAt}
            reaction={reaction}
            reactionNonce={reactionNonce}
            mode="world"
            onCharacterClick={() => triggerReaction('celebrate')}
            onGiftClick={(g) => void handleOpenGift(g)}
          />
        </Suspense>
      </div>

      <div className="hud-top-row">
        <button
          type="button"
          className="hud-world-pill"
          onClick={() => setActiveModal(null)}
          title="Your live 3D Gift Mountain"
        >
          <img src="/app-icon.png" alt="" />
          <div>
            <strong>{mountain.title}</strong>
            <small>
              <i className="live-dot" />
              {visibleGifts.length} {visibleGifts.length === 1 ? 'gift' : 'gifts'}
              {isOwner && !giftsLocked && unopenedCount > 0 ? ` • ${unopenedCount} new` : ''}
              {giftsLocked ? ` • 🔒 Unlocks ${GiftUnlockPolicy.formatShortDate(liveUnlockAt)}` : ''}
            </small>
          </div>
        </button>

        <div className="hud-right-actions">
          {canManage && (
            <button
              type="button"
              className={previewAsVisitor ? 'view-toggle-pill visitor' : 'view-toggle-pill'}
              onClick={() => {
                setPreviewAsVisitor((v) => !v)
                setActiveModal(null)
                triggerReaction('wave')
              }}
            >
              <Eye size={15} />
              <span>{previewAsVisitor ? 'Visitor View' : 'Owner View'}</span>
            </button>
          )}
          {user ? (
            <button
              type="button"
              className="account-pill"
              onClick={() => setActiveModal(activeModal === 'account' ? null : 'account')}
              aria-label="Account profile"
            >
              <UserRound size={16} />
              <span>{user.displayName}</span>
            </button>
          ) : (
            <button type="button" className="account-pill" onClick={() => onOpenAuth('login')}>
              <LogIn size={16} />
              <span>Log in</span>
            </button>
          )}
        </div>
      </div>

      {activeModal === 'actions' && (
        <div className="actions-popover" role="group" aria-label="Character actions">
          {REACTIONS.map((item) => (
            <button
              type="button"
              key={item.id}
              className={reaction === item.id ? 'reaction-pill active' : 'reaction-pill'}
              onClick={() => triggerReaction(item.id)}
            >
              <span>{item.emoji}</span>
              <span>{item.label}</span>
            </button>
          ))}
        </div>
      )}

      <nav className="mac-dock" aria-label="Main navigation dock">
        <button
          type="button"
          className={activeModal === null ? 'dock-item active' : 'dock-item'}
          onClick={() => setActiveModal(null)}
        >
          <span className="dock-icon mountain-icon">
            <Mountain size={20} />
          </span>
          <span className="dock-label">Mountain</span>
          <span className="dock-dot" />
        </button>

        <button
          type="button"
          className={activeModal === 'actions' ? 'dock-item active' : 'dock-item'}
          onClick={() => setActiveModal(activeModal === 'actions' ? null : 'actions')}
        >
          <span className="dock-icon actions-icon">
            <Smile size={20} />
          </span>
          <span className="dock-label">Actions</span>
          <span className="dock-dot" />
        </button>

        {isOwner ? (
          <>
            <button
              type="button"
              className={activeModal === 'gifts' ? 'dock-item active' : 'dock-item'}
              onClick={() => setActiveModal(activeModal === 'gifts' ? null : 'gifts')}
            >
              <span className="dock-icon gifts-icon">
                <Gift size={20} />
                {unopenedCount > 0 && <em className="dock-badge">{unopenedCount}</em>}
              </span>
              <span className="dock-label">Gifts</span>
              <span className="dock-dot" />
            </button>

            <button
              type="button"
              className={activeModal === 'customize' ? 'dock-item active' : 'dock-item'}
              onClick={() => setActiveModal(activeModal === 'customize' ? null : 'customize')}
            >
              <span className="dock-icon customize-icon">
                <Palette size={20} />
              </span>
              <span className="dock-label">Customize</span>
              <span className="dock-dot" />
            </button>

            <button
              type="button"
              className={activeModal === 'share' ? 'dock-item active' : 'dock-item'}
              onClick={() => setActiveModal(activeModal === 'share' ? null : 'share')}
            >
              <span className="dock-icon share-icon">
                <Share2 size={20} />
              </span>
              <span className="dock-label">Share</span>
              <span className="dock-dot" />
            </button>
          </>
        ) : (
          <>
            <button
              type="button"
              className={activeModal === 'send-gift' ? 'dock-item active' : 'dock-item'}
              onClick={() => setActiveModal(activeModal === 'send-gift' ? null : 'send-gift')}
            >
              <span className="dock-icon gifts-icon">
                <Gift size={20} />
              </span>
              <span className="dock-label">Send Gift</span>
              <span className="dock-dot" />
            </button>

            <button
              type="button"
              className={activeModal === 'gifts' ? 'dock-item active' : 'dock-item'}
              onClick={() => setActiveModal(activeModal === 'gifts' ? null : 'gifts')}
            >
              <span className="dock-icon share-icon">
                <Sparkles size={20} />
                {visibleGifts.length > 0 && <em className="dock-badge">{visibleGifts.length}</em>}
              </span>
              <span className="dock-label">Gifts</span>
              <span className="dock-dot" />
            </button>

            <button
              type="button"
              className="dock-item"
              onClick={() => {
                if (canManage) setPreviewAsVisitor(false)
                else if (user && onReturnToMyMountain) onReturnToMyMountain()
                else onOpenAuth('register')
              }}
            >
              <span className="dock-icon customize-icon">
                <UserRound size={20} />
              </span>
              <span className="dock-label">{user ? 'My World' : 'Build Mine'}</span>
              <span className="dock-dot" />
            </button>
          </>
        )}
      </nav>

      {activeModal === 'gifts' && (
        <GiftsInboxModal
          mountain={mountain}
          gifts={visibleGifts}
          isOwner={isOwner}
          giftsLocked={giftsLocked}
          unlockDateLabel={unlockDateLabel}
          onClose={() => setActiveModal(null)}
          onOpenGift={(g) => void handleOpenGift(g)}
          onDeleteGift={(giftId) => void repository.deleteGift(mountain.mountainId, giftId)}
          onGoShare={() => setActiveModal('share')}
          onGoSendGift={() => setActiveModal('send-gift')}
        />
      )}

      {activeModal === 'customize' && (
        <CustomizeDrawer
          draftCust={draftCust}
          draftEnv={draftEnv}
          draftTitle={draftTitle}
          draftSlug={draftSlug}
          draftUnlockAt={draftUnlockAt}
          saving={savingCustomize}
          error={customizeError}
          onChangeCust={setDraftCust}
          onChangeEnv={setDraftEnv}
          onChangeTitle={setDraftTitle}
          onChangeSlug={setDraftSlug}
          onChangeUnlockAt={setDraftUnlockAt}
          onSubmit={handleSaveCustomize}
          onClose={() => setActiveModal(null)}
        />
      )}

      {activeModal === 'share' && (
        <ShareModal
          shareUrl={shareUrl}
          onClose={() => setActiveModal(null)}
          onPreviewVisitor={() => {
            setPreviewAsVisitor(true)
            setActiveModal(null)
            triggerReaction('wave')
          }}
          onDropGift={() => setActiveModal('send-gift')}
        />
      )}

      {activeModal === 'send-gift' && (
        <SendGiftModal onClose={() => setActiveModal(null)} onSubmit={handleSendGift} />
      )}

      {activeModal === 'account' && user && (
        <AccountModal
          user={user}
          emailNotificationsEnabled={mountain.privacySettings.emailNotificationsEnabled !== false}
          onClose={() => setActiveModal(null)}
          onSaveAccount={handleSaveAccount}
          onSignOut={onSignOut}
        />
      )}

      {activeGift && (
        <GiftUnwrapModal
          gift={activeGift}
          ownerDisplayName={mountain.ownerDisplayName}
          isOwner={isOwner}
          giftsLocked={giftsLocked}
          unlockDateLabel={unlockDateLabel}
          onOpenUnlockSettings={() => {
            setActiveGift(null)
            setActiveModal('customize')
          }}
          onClose={() => setActiveGift(null)}
          onArchive={async (gift) => {
            await repository.toggleGiftArchived(mountain.mountainId, gift.giftId, !gift.isArchived)
            setActiveGift(null)
          }}
        />
      )}
    </main>
  )
}
