import { Calendar, Lock, Sparkles } from 'lucide-react'
import { GiftUnlockPolicy } from '../domain/catalog'

interface UnlockSchedulePickerProps {
  value: string | null | undefined
  onChange: (nextUnlockAt: string | null) => void
  compact?: boolean
}

export function UnlockSchedulePicker({
  value,
  onChange,
  compact = false,
}: UnlockSchedulePickerProps) {
  const christmasIso = GiftUnlockPolicy.nextChristmasIso()
  const christmasYear = christmasIso.slice(0, 4)
  const dateInputVal = GiftUnlockPolicy.toDateInputValue(value)
  const mode: 'now' | 'christmas' | 'custom' = !value
    ? 'now'
    : value.slice(0, 10) === christmasIso.slice(0, 10)
      ? 'christmas'
      : 'custom'

  return (
    <div className={compact ? 'unlock-picker compact' : 'unlock-picker'}>
      <div className="unlock-options-grid">
        <button
          type="button"
          className={mode === 'christmas' ? 'unlock-option-card active' : 'unlock-option-card'}
          onClick={() => onChange(christmasIso)}
        >
          <span className="unlock-option-icon xmas">
            <Lock size={17} />
          </span>
          <div>
            <strong>🎄 Christmas Day (Dec 25)</strong>
            <small>Keep all gifts sealed until Dec 25, {christmasYear}</small>
          </div>
        </button>

        <button
          type="button"
          className={mode === 'now' ? 'unlock-option-card active' : 'unlock-option-card'}
          onClick={() => onChange(null)}
        >
          <span className="unlock-option-icon now">
            <Sparkles size={17} />
          </span>
          <div>
            <strong>✨ Unlock Now (Anytime)</strong>
            <small>Unwrap each gift as soon as a friend leaves it</small>
          </div>
        </button>

        <button
          type="button"
          className={mode === 'custom' ? 'unlock-option-card active' : 'unlock-option-card'}
          onClick={() => onChange(GiftUnlockPolicy.fromDateInputValue(dateInputVal))}
        >
          <span className="unlock-option-icon custom">
            <Calendar size={17} />
          </span>
          <div>
            <strong>📅 Custom Date</strong>
            <small>
              {mode === 'custom'
                ? `Unlocks on ${GiftUnlockPolicy.formatFullDate(value)}`
                : 'Pick your own special reveal date'}
            </small>
          </div>
        </button>
      </div>

      {mode === 'custom' && (
        <label className="unlock-date-field">
          <span>Choose unlock date</span>
          <input
            type="date"
            value={dateInputVal}
            onChange={(e) => onChange(GiftUnlockPolicy.fromDateInputValue(e.target.value))}
          />
        </label>
      )}
    </div>
  )
}
