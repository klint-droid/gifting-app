import { useState } from 'react'
import { CARD_LAYOUTS, GIFT_TYPES, GIFT_WRAP_COLORS } from '../../domain/catalog'
import { ChristmasGreetingCard } from '../ChristmasGreetingCard'
import { ModalShell } from './ModalShell'

interface SendGiftModalProps {
  onClose: () => void
  onSubmit: (payload: {
    giftType: string
    accentColorHex: string
    cardLayoutId: string
    senderName: string
    isAnonymous: boolean
    message: string
  }) => Promise<void>
}

export function SendGiftModal({ onClose, onSubmit }: SendGiftModalProps) {
  const [giftType, setGiftType] = useState(GIFT_TYPES[0].id)
  const [giftColor, setGiftColor] = useState(GIFT_TYPES[0].defaultColorHex)
  const [cardLayoutId, setCardLayoutId] = useState(CARD_LAYOUTS[0].id)
  const [senderName, setSenderName] = useState('')
  const [isAnonymous, setIsAnonymous] = useState(false)
  const [message, setMessage] = useState('')
  const [sending, setSending] = useState(false)

  async function handleSubmit(e: React.FormEvent) {
    e.preventDefault()
    if (!message.trim()) return
    setSending(true)
    try {
      await onSubmit({
        giftType,
        accentColorHex: giftColor,
        cardLayoutId,
        senderName,
        isAnonymous,
        message,
      })
    } finally {
      setSending(false)
    }
  }

  return (
    <ModalShell kicker="LEAVE A PRESENT" title="Place a 3D Gift" disableClose={sending} onClose={onClose}>
      <form onSubmit={handleSubmit} className="auth-form">
        <div className="customize-section">
          <span className="field-label">3D Gift Box</span>
          <div className="chip-grid">
            {GIFT_TYPES.map((g) => (
              <button
                type="button"
                key={g.id}
                className={giftType === g.id ? 'select-chip active' : 'select-chip'}
                onClick={() => {
                  setGiftType(g.id)
                  setGiftColor(g.defaultColorHex)
                }}
              >
                <span>{g.emoji}</span>
                <span>{g.name}</span>
              </button>
            ))}
          </div>
        </div>

        <div className="swatch-row">
          {GIFT_WRAP_COLORS.map((hex) => (
            <button
              type="button"
              key={hex}
              className={giftColor === hex ? 'color-swatch active' : 'color-swatch'}
              style={{ background: hex }}
              onClick={() => setGiftColor(hex)}
              aria-label={`Wrap color ${hex}`}
            />
          ))}
        </div>

        <div className="customize-section">
          <span className="field-label">Christmas Card Layout</span>
          <div className="card-layout-strip">
            {CARD_LAYOUTS.map((layout) => (
              <button
                type="button"
                key={layout.id}
                className={cardLayoutId === layout.id ? 'layout-option-pill active' : 'layout-option-pill'}
                onClick={() => setCardLayoutId(layout.id)}
              >
                <span>{layout.emoji}</span>
                <span>{layout.name}</span>
              </button>
            ))}
          </div>
        </div>

        <ChristmasGreetingCard
          layoutId={cardLayoutId}
          giftType={giftType}
          accentColorHex={giftColor}
          senderName={senderName}
          isAnonymous={isAnonymous}
          message={message}
          preview
        />

        <label>
          Your message
          <textarea
            required
            rows={3}
            maxLength={320}
            value={message}
            onChange={(e) => setMessage(e.target.value)}
            placeholder="Write a warm holiday note..."
          />
        </label>
        <label className="checkbox-row">
          <input
            type="checkbox"
            checked={isAnonymous}
            onChange={(e) => setIsAnonymous(e.target.checked)}
          />
          <span>Send anonymously as Secret Santa</span>
        </label>
        {!isAnonymous && (
          <label>
            Your name
            <input
              value={senderName}
              onChange={(e) => setSenderName(e.target.value)}
              placeholder="e.g. Maya"
            />
          </label>
        )}
        <button type="submit" className="primary-button full-width" disabled={sending}>
          {sending ? 'Placing 3D gift…' : 'Place Gift on Mountain'}
        </button>
      </form>
    </ModalShell>
  )
}
