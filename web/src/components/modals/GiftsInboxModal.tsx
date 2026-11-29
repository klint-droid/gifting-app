import { Gift, Share2, Trash2 } from 'lucide-react'
import { WorldCatalog } from '../../domain/catalog'
import type { GiftItem, GiftMountain } from '../../domain/models'
import { ModalShell } from './ModalShell'

interface GiftsInboxModalProps {
  mountain: GiftMountain
  gifts: readonly GiftItem[]
  isOwner: boolean
  giftsLocked: boolean
  unlockDateLabel: string
  onClose: () => void
  onOpenGift: (gift: GiftItem) => void
  onDeleteGift: (giftId: string) => void
  onGoShare: () => void
  onGoSendGift: () => void
}

export function GiftsInboxModal({
  mountain,
  gifts,
  isOwner,
  giftsLocked,
  unlockDateLabel,
  onClose,
  onOpenGift,
  onDeleteGift,
  onGoShare,
  onGoSendGift,
}: GiftsInboxModalProps) {
  return (
    <ModalShell
      kicker={isOwner ? 'GIFT INBOX' : 'MOUNTAIN GIFTS'}
      title={isOwner ? `Received Gifts (${gifts.length})` : `Gifts for ${mountain.ownerDisplayName} (${gifts.length})`}
      onClose={onClose}
    >
      {giftsLocked && (
        <div className="unlock-status-banner">
          🔒 Sealed until <strong>{unlockDateLabel}</strong> — messages open automatically on unlock day.
        </div>
      )}
      {gifts.length === 0 ? (
        <div className="empty-state">
          <div className="empty-emoji">🎁</div>
          <h3>No gifts on this mountain yet</h3>
          <p>
            {isOwner
              ? 'Share your personal link with friends so they can place real 3D gifts and notes on your mountain.'
              : `Be the first to drop a 3D gift and warm message on ${mountain.ownerDisplayName}'s mountain!`}
          </p>
          <div className="empty-actions">
            {isOwner ? (
              <>
                <button type="button" className="primary-button" onClick={onGoShare}>
                  <Share2 size={17} /> Share my link
                </button>
                <button type="button" className="secondary-button" onClick={onGoSendGift}>
                  Drop a gift note
                </button>
              </>
            ) : (
              <button type="button" className="primary-button" onClick={onGoSendGift}>
                <Gift size={17} /> Send a 3D Gift
              </button>
            )}
          </div>
        </div>
      ) : (
        <div className="gift-list">
          {gifts.map((gift) => {
            const gInfo = WorldCatalog.giftById(gift.giftType)
            return (
              <div className="gift-row" key={gift.giftId}>
                <button type="button" className="gift-row-main" onClick={() => onOpenGift(gift)}>
                  <span className="gift-avatar" style={{ background: gift.accentColorHex }}>
                    {gInfo.emoji}
                  </span>
                  <div>
                    <strong>
                      From {gift.isAnonymous ? 'Secret Santa' : gift.senderName}
                      {isOwner && !gift.isOpened && <span className="new-tag">NEW</span>}
                    </strong>
                    <small>
                      {giftsLocked
                        ? `${gInfo.name} • 🔒 Unlocks ${unlockDateLabel}`
                        : isOwner
                          ? gift.isOpened
                            ? gift.message
                            : `${gInfo.name} • Tap to unwrap`
                          : `${gInfo.name} • Wrapped for ${mountain.ownerDisplayName}`}
                    </small>
                  </div>
                </button>
                {isOwner && (
                  <button
                    type="button"
                    className="icon-btn-danger"
                    title="Remove gift"
                    onClick={() => onDeleteGift(gift.giftId)}
                  >
                    <Trash2 size={16} />
                  </button>
                )}
              </div>
            )
          })}
        </div>
      )}
    </ModalShell>
  )
}
