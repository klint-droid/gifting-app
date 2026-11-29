import { lazy, Suspense, useState, type CSSProperties } from 'react'
import { ArrowLeft, ArrowRight, Check } from 'lucide-react'
import { CHARACTERS, GiftUnlockPolicy, WorldCatalog } from '../domain/catalog'
import type { AppUser, CharacterCustomization, GiftMountain } from '../domain/models'
import type { IMountainWorldRepository } from '../domain/repository'
import { Brand } from '../components/Brand'
import { SnowOverlay } from '../components/SnowOverlay'
import { UnlockSchedulePicker } from '../components/UnlockSchedulePicker'

const WinterMountainScene = lazy(() => import('../components/WinterMountainScene'))

interface CharacterSetupPageProps {
  mountain: GiftMountain
  user: AppUser
  repository: IMountainWorldRepository
  onSaved: (updated: GiftMountain) => void
}

export function CharacterSetupPage({
  mountain,
  user,
  repository,
  onSaved,
}: CharacterSetupPageProps) {
  const [step, setStep] = useState<'character' | 'unlock'>('character')
  const [selectedCharId, setSelectedCharId] = useState(mountain.characterCustomization.characterId || 'bean')
  const [selectedColor, setSelectedColor] = useState(mountain.characterCustomization.bodyColorHex || '#38BDF8')
  const [giftUnlockAt, setGiftUnlockAt] = useState<string | null>(
    mountain.privacySettings.giftUnlockAt ?? GiftUnlockPolicy.nextChristmasIso(),
  )
  const [saving, setSaving] = useState(false)
  const [error, setError] = useState('')

  const selectedChar = WorldCatalog.characterById(selectedCharId)
  const previewCust: CharacterCustomization = {
    ...mountain.characterCustomization,
    characterId: selectedChar.id,
    bodyColorHex: selectedColor,
  }

  async function saveAndEnter(customUnlockAt?: string | null) {
    setSaving(true)
    setError('')
    try {
      const updated = await repository.saveMountain(
        {
          ...mountain,
          characterCustomization: previewCust,
          privacySettings: {
            ...mountain.privacySettings,
            giftUnlockAt: customUnlockAt !== undefined ? customUnlockAt : giftUnlockAt,
          },
        },
        user,
      )
      repository.markSetupCompleted(user.userId)
      onSaved(updated)
    } catch (err) {
      setError((err as Error).message)
      setSaving(false)
    }
  }

  return (
    <main className="character-screen">
      <SnowOverlay />
      <header className="character-header">
        <Brand />
        <span className="setup-step-pill">{step === 'character' ? 'STEP 1 OF 2 • BUDDY' : 'STEP 2 OF 2 • GIFT UNLOCK'}</span>
        <button type="button" className="skip-button" onClick={() => void saveAndEnter(null)} disabled={saving}>
          Skip
        </button>
      </header>

      <section className="character-content">
        <div className="character-intro">
          <h1>{step === 'character' ? 'Choose your 3D character' : 'When should your gifts unlock?'}</h1>
          <span>
            {step === 'character'
              ? 'Pick your holiday buddy — saved automatically whenever you log back in.'
              : 'Choose whether friends’ gifts stay sealed until Dec 25 (or a custom day) or open right away.'}
          </span>
        </div>

        <div className="character-layout">
          <div className="character-preview-3d">
            <Suspense fallback={<div className="winter-scene winter-scene-loading">Loading 3D character…</div>}>
              <WinterMountainScene
                character={previewCust}
                environment={mountain.environmentSettings}
                gifts={[]}
                giftUnlockAt={giftUnlockAt}
                reaction={step === 'unlock' ? 'celebrate' : 'wave'}
                mode="world"
                showControls={false}
              />
            </Suspense>
            <div className="preview-name">
              <div className="preview-emoji">{selectedChar.emoji}</div>
              <div>
                <strong>{selectedChar.name}</strong>
                <span>
                  {step === 'unlock'
                    ? giftUnlockAt
                      ? `Unlocks ${GiftUnlockPolicy.formatFullDate(giftUnlockAt)}`
                      : 'Gifts unlock immediately'
                    : selectedChar.role}
                </span>
              </div>
              <Check size={17} />
            </div>
          </div>

          {step === 'character' ? (
            <div className="character-picker">
              <div className="picker-heading">
                <span>CHARACTERS</span>
                <small>{CHARACTERS.length} 3D buddies</small>
              </div>
              <div className="character-grid">
                {CHARACTERS.map((character) => (
                  <button
                    type="button"
                    key={character.id}
                    className={selectedChar.id === character.id ? 'character-card active' : 'character-card'}
                    style={{ '--char-tint': character.defaultColorHex } as CSSProperties}
                    onClick={() => {
                      setSelectedCharId(character.id)
                      setSelectedColor(character.defaultColorHex)
                    }}
                  >
                    {selectedChar.id === character.id && (
                      <span className="selected-check">
                        <Check size={12} />
                      </span>
                    )}
                    <span className="character-emoji">{character.emoji}</span>
                    <strong>{character.name}</strong>
                  </button>
                ))}
              </div>
              {error && <div className="form-alert error">{error}</div>}
            </div>
          ) : (
            <div className="character-picker">
              <div className="picker-heading">
                <span>GIFT UNLOCK TIMING</span>
                <small>Changeable anytime in Customize</small>
              </div>
              <UnlockSchedulePicker value={giftUnlockAt} onChange={setGiftUnlockAt} />
              {error && <div className="form-alert error">{error}</div>}
            </div>
          )}
        </div>

        <div className="character-footer">
          {step === 'character' ? (
            <button type="button" className="primary-button" onClick={() => setStep('unlock')}>
              Next: Gift Unlock Date
              <ArrowRight size={18} />
            </button>
          ) : (
            <div className="character-footer-actions">
              <button
                type="button"
                className="secondary-button"
                onClick={() => setStep('character')}
                disabled={saving}
              >
                <ArrowLeft size={16} /> Back
              </button>
              <button
                type="button"
                className="primary-button"
                onClick={() => void saveAndEnter()}
                disabled={saving}
              >
                {saving ? 'Saving profile…' : `Finish & Enter with ${selectedChar.name}`}
                <ArrowRight size={18} />
              </button>
            </div>
          )}
        </div>
      </section>
    </main>
  )
}
