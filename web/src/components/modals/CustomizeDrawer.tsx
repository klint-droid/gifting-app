import type { CSSProperties } from 'react'
import { X } from 'lucide-react'
import { ACCESSORIES, BODY_COLORS, CHARACTERS, ENVIRONMENTS, OUTFITS } from '../../domain/catalog'
import type { CharacterCustomization, EnvironmentSettings } from '../../domain/models'
import { UnlockSchedulePicker } from '../UnlockSchedulePicker'

interface CustomizeDrawerProps {
  draftCust: CharacterCustomization
  draftEnv: EnvironmentSettings
  draftTitle: string
  draftSlug: string
  draftUnlockAt: string | null
  saving: boolean
  error: string
  onChangeCust: (next: CharacterCustomization) => void
  onChangeEnv: (next: EnvironmentSettings) => void
  onChangeTitle: (title: string) => void
  onChangeSlug: (slug: string) => void
  onChangeUnlockAt: (unlockAt: string | null) => void
  onSubmit: (e: React.FormEvent) => void
  onClose: () => void
}

export function CustomizeDrawer({
  draftCust,
  draftEnv,
  draftTitle,
  draftSlug,
  draftUnlockAt,
  saving,
  error,
  onChangeCust,
  onChangeEnv,
  onChangeTitle,
  onChangeSlug,
  onChangeUnlockAt,
  onSubmit,
  onClose,
}: CustomizeDrawerProps) {
  function toggleAccessory(accId: string) {
    const equipped = draftCust.accessoryIds.includes(accId)
    const isHat = accId.includes('hat') || accId.includes('beanie') || accId.includes('crown')
    const next = equipped
      ? draftCust.accessoryIds.filter((id) => id !== accId)
      : [
          ...draftCust.accessoryIds.filter((id) => {
            if (!isHat) return true
            return !id.includes('hat') && !id.includes('beanie') && !id.includes('crown')
          }),
          accId,
        ]
    onChangeCust({ ...draftCust, accessoryIds: next })
  }

  return (
    <div className="drawer-backdrop" onClick={(e) => e.target === e.currentTarget && onClose()}>
      <aside className="customize-drawer" aria-label="Customize 3D character and world">
        <div className="modal-header">
          <div>
            <p className="modal-kicker">LIVE 3D STUDIO</p>
            <h2>Customize Assets</h2>
          </div>
          <button type="button" className="modal-close" onClick={onClose} aria-label="Close studio">
            <X size={20} />
          </button>
        </div>

        <form onSubmit={onSubmit} className="customize-form">
          <div className="customize-section">
            <label className="field-label">3D Character</label>
            <div className="mini-asset-grid">
              {CHARACTERS.map((c) => (
                <button
                  type="button"
                  key={c.id}
                  className={draftCust.characterId === c.id ? 'asset-tile active' : 'asset-tile'}
                  style={{ '--char-tint': c.defaultColorHex } as CSSProperties}
                  onClick={() => onChangeCust({ ...draftCust, characterId: c.id, bodyColorHex: c.defaultColorHex })}
                >
                  <span className="asset-emoji">{c.emoji}</span>
                  <span>{c.name}</span>
                </button>
              ))}
            </div>
          </div>

          <div className="customize-section">
            <label className="field-label">Body Color</label>
            <div className="swatch-row">
              {BODY_COLORS.map((hex) => (
                <button
                  type="button"
                  key={hex}
                  className={draftCust.bodyColorHex === hex ? 'color-swatch active' : 'color-swatch'}
                  style={{ background: hex }}
                  onClick={() => onChangeCust({ ...draftCust, bodyColorHex: hex })}
                  aria-label={`Color ${hex}`}
                />
              ))}
            </div>
          </div>

          <div className="customize-section">
            <label className="field-label">Outfit</label>
            <div className="chip-grid">
              <button
                type="button"
                className={draftCust.outfitId === null ? 'select-chip active' : 'select-chip'}
                onClick={() => onChangeCust({ ...draftCust, outfitId: null })}
              >
                None
              </button>
              {OUTFITS.map((o) => (
                <button
                  type="button"
                  key={o.id}
                  className={draftCust.outfitId === o.id ? 'select-chip active' : 'select-chip'}
                  onClick={() => onChangeCust({ ...draftCust, outfitId: o.id })}
                >
                  <span>{o.emoji}</span>
                  <span>{o.name}</span>
                </button>
              ))}
            </div>
          </div>

          <div className="customize-section">
            <label className="field-label">Hats &amp; Accessories</label>
            <div className="chip-grid">
              {ACCESSORIES.map((acc) => (
                <button
                  type="button"
                  key={acc.id}
                  className={draftCust.accessoryIds.includes(acc.id) ? 'select-chip active' : 'select-chip'}
                  onClick={() => toggleAccessory(acc.id)}
                >
                  <span>{acc.emoji}</span>
                  <span>{acc.name}</span>
                </button>
              ))}
            </div>
          </div>

          <div className="customize-section">
            <label className="field-label">3D World Theme</label>
            <div className="chip-grid">
              {ENVIRONMENTS.map((env) => (
                <button
                  type="button"
                  key={env.id}
                  className={draftEnv.environmentId === env.id ? 'select-chip active' : 'select-chip'}
                  onClick={() => onChangeEnv({ ...draftEnv, environmentId: env.id })}
                >
                  <span>{env.name}</span>
                </button>
              ))}
            </div>
          </div>

          <div className="customize-section">
            <label className="field-label">Gift Unlock Schedule</label>
            <UnlockSchedulePicker value={draftUnlockAt} onChange={onChangeUnlockAt} compact />
          </div>

          <div className="customize-row-2">
            <label>
              Mountain Title
              <input value={draftTitle} onChange={(e) => onChangeTitle(e.target.value)} maxLength={80} />
            </label>
            <label>
              Sharing Handle (/m/…)
              <input value={draftSlug} onChange={(e) => onChangeSlug(e.target.value)} maxLength={60} />
            </label>
          </div>

          {error && <div className="form-alert error">{error}</div>}

          <button type="submit" className="primary-button full-width" disabled={saving}>
            {saving ? 'Saving to your profile…' : 'Save 3D World & Character'}
          </button>
        </form>
      </aside>
    </div>
  )
}
