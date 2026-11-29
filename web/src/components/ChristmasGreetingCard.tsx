import type { CSSProperties } from 'react'
import { WorldCatalog } from '../domain/catalog'

interface ChristmasGreetingCardProps {
  layoutId?: string | null
  giftType: string
  accentColorHex: string
  senderName: string
  isAnonymous: boolean
  message: string
  sealedReason?: string | null
  preview?: boolean
}

export function ChristmasGreetingCard({
  layoutId,
  giftType,
  accentColorHex,
  senderName,
  isAnonymous,
  message,
  sealedReason,
  preview = false,
}: ChristmasGreetingCardProps) {
  const layout = WorldCatalog.cardLayoutById(layoutId)
  const giftMeta = WorldCatalog.giftById(giftType)
  const senderLabel = isAnonymous ? 'Secret Santa' : senderName.trim() || 'Friend'

  return (
    <div
      className={`xmas-card theme-${layout.id}${preview ? ' preview' : ''}`}
      style={{ '--wrap-accent': accentColorHex || layout.swatchHex } as CSSProperties}
    >
      <div className="xmas-card-garland" aria-hidden="true" />
      <div className="xmas-card-inner">
        <div className="xmas-card-top">
          <div className="xmas-card-gift-pill">
            <span className="xmas-gift-icon" style={{ background: accentColorHex || layout.swatchHex }}>
              {sealedReason ? '🔒' : giftMeta.emoji}
            </span>
            <div>
              <small>{layout.headline}</small>
              <strong>{giftMeta.name}</strong>
            </div>
          </div>

          <div className="xmas-stamp" aria-hidden="true">
            <span>{layout.emoji}</span>
            <small>{layout.stamp}</small>
          </div>
        </div>

        <div className="xmas-card-body">
          <span className="xmas-corner-decor top-left" aria-hidden="true">
            ❄️
          </span>
          <span className="xmas-corner-decor bottom-right" aria-hidden="true">
            ✨
          </span>

          {sealedReason ? (
            <p className="xmas-card-sealed">{sealedReason}</p>
          ) : (
            <blockquote className="xmas-card-quote">
              “{message.trim() || 'Wishing you magic, joy, and cozy winter nights!'}”
            </blockquote>
          )}
        </div>

        <div className="xmas-card-footer">
          <span className="xmas-wishes-label">Warm holiday wishes,</span>
          <strong className="xmas-signature">— {senderLabel}</strong>
        </div>
      </div>
    </div>
  )
}
