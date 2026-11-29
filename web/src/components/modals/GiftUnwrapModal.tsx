import type { GiftItem } from '../../domain/models'
import { ChristmasGreetingCard } from '../ChristmasGreetingCard'
import { ModalShell } from './ModalShell'

interface GiftUnwrapModalProps {
  gift: GiftItem
  ownerDisplayName: string
  isOwner: boolean
  giftsLocked: boolean
  unlockDateLabel: string
  onOpenUnlockSettings?: () => void
  onClose: () => void
  onArchive: (gift: GiftItem) => void
}

export function GiftUnwrapModal({
  gift,
  ownerDisplayName,
  isOwner,
  giftsLocked,
  unlockDateLabel,
  onOpenUnlockSettings,
  onClose,
  onArchive,
}: GiftUnwrapModalProps) {
  const senderLabel = gift.isAnonymous ? 'Secret Santa' : gift.senderName
  const kicker = giftsLocked
    ? `🔒 SEALED UNTIL ${unlockDateLabel.toUpperCase()}`
    : isOwner
      ? '🎄 UNWRAPPED CHRISTMAS CARD'
      : '🎁 WRAPPED HOLIDAY GIFT'

  const sealedReason = giftsLocked
    ? `Sealed until ${unlockDateLabel}! Your gift from ${senderLabel} stays safely wrapped under the tree until unlock day.`
    : !isOwner
      ? `Wrapped exclusively for ${ownerDisplayName}! Only the mountain owner can unwrap and read the message inside.`
      : null

  return (
    <ModalShell kicker={kicker} title={`From ${senderLabel}`} onClose={onClose}>
      <ChristmasGreetingCard
        layoutId={gift.messageCategory}
        giftType={gift.giftType}
        accentColorHex={gift.accentColorHex}
        senderName={gift.senderName}
        isAnonymous={gift.isAnonymous}
        message={gift.message}
        sealedReason={sealedReason}
      />
      <div className="share-actions xmas-modal-actions">
        {isOwner && giftsLocked && onOpenUnlockSettings && (
          <button type="button" className="secondary-button" onClick={onOpenUnlockSettings}>
            Change Unlock Date
          </button>
        )}
        {isOwner && !giftsLocked && (
          <button type="button" className="secondary-button" onClick={() => onArchive(gift)}>
            Archive
          </button>
        )}
        <button type="button" className="primary-button" onClick={onClose}>
          Close
        </button>
      </div>
    </ModalShell>
  )
}
