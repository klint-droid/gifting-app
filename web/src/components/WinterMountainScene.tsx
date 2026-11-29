import { useEffect, useRef, useState } from 'react'
import type {
  CharacterCustomization,
  CharacterReaction,
  EnvironmentSettings,
  GiftItem,
} from '../domain/models'
import { WinterSceneEngine } from '../three/WinterSceneEngine'

export interface WinterMountainSceneProps {
  character: CharacterCustomization
  environment: EnvironmentSettings
  gifts: readonly GiftItem[]
  giftUnlockAt?: string | null
  reaction?: CharacterReaction
  reactionNonce?: number
  interactive?: boolean
  showControls?: boolean
  mode?: 'landing' | 'world'
  onCharacterClick?: () => void
  onGiftClick?: (gift: GiftItem) => void
}

export default function WinterMountainScene({
  character,
  environment,
  gifts,
  giftUnlockAt = null,
  reaction = 'idle',
  reactionNonce = 0,
  interactive = true,
  showControls = true,
  mode = 'world',
  onCharacterClick,
  onGiftClick,
}: WinterMountainSceneProps) {
  const containerRef = useRef<HTMLDivElement>(null)
  const engineRef = useRef<WinterSceneEngine | null>(null)
  const [sceneError, setSceneError] = useState('')

  useEffect(() => {
    const container = containerRef.current
    if (!container) return

    let engine: WinterSceneEngine
    try {
      engine = new WinterSceneEngine(container, {
        mode,
        interactive,
        callbacks: { onCharacterClick, onGiftClick },
      })
    } catch {
      setSceneError('3D graphics are unavailable in this browser.')
      return
    }

    engineRef.current = engine
    setSceneError('')

    return () => {
      engineRef.current = null
      engine.dispose()
    }
  }, [interactive, mode])

  useEffect(() => {
    engineRef.current?.setCallbacks({ onCharacterClick, onGiftClick })
  }, [onCharacterClick, onGiftClick])

  useEffect(() => {
    engineRef.current?.syncWorld(character, environment, gifts, giftUnlockAt)
  }, [
    character.characterId,
    character.bodyColorHex,
    character.outfitId,
    character.accessoryIds.join(','),
    environment.environmentId,
    environment.snowIntensity,
    environment.treeDensity,
    environment.santaHostEnabled,
    environment.showCabin,
    giftUnlockAt ?? '',
    gifts.map((g) => `${g.giftId}:${g.isOpened}:${g.isArchived}`).join(','),
  ])

  useEffect(() => {
    if (reaction !== 'idle') {
      engineRef.current?.triggerReaction(reaction)
    }
  }, [reaction, reactionNonce])

  return (
    <div
      ref={containerRef}
      className="winter-scene"
      role="img"
      aria-label="Interactive 3D Gift Mountain world with moving holiday character, decorated tree, and snowfall"
    >
      {sceneError && (
        <span className="winter-scene-error" role="status">
          {sceneError}
        </span>
      )}
      {showControls && interactive && !sceneError && (
        <div className="scene-camera-controls" aria-label="3D camera controls">
          <button type="button" onClick={() => engineRef.current?.zoom(-0.6)} title="Zoom in">
            +
          </button>
          <button type="button" onClick={() => engineRef.current?.zoom(0.6)} title="Zoom out">
            −
          </button>
          <button type="button" onClick={() => engineRef.current?.resetCamera()} title="Reset camera">
            ⟲
          </button>
        </div>
      )}
    </div>
  )
}
