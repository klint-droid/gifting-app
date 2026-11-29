import { lazy, Suspense, useState } from 'react'
import { ArrowRight, LogIn, Menu, Sparkles, X } from 'lucide-react'
import { LANDING_CHARACTER, LANDING_ENVIRONMENT, REACTIONS } from '../domain/catalog'
import type { CharacterReaction } from '../domain/models'
import { Brand } from '../components/Brand'
import { SnowOverlay } from '../components/SnowOverlay'
import type { AuthMode } from '../components/modals/AuthModal'

const WinterMountainScene = lazy(() => import('../components/WinterMountainScene'))

export function LandingPage({ onOpenAuth }: { onOpenAuth: (mode: AuthMode) => void }) {
  const [menuOpen, setMenuOpen] = useState(false)
  const [reaction, setReaction] = useState<CharacterReaction>('wave')
  const [reactionNonce, setReactionNonce] = useState(0)

  const triggerReaction = (r: CharacterReaction) => {
    setReaction(r)
    setReactionNonce((n) => n + 1)
  }

  return (
    <main className="landing-screen">
      <SnowOverlay />
      <header className="landing-nav">
        <Brand />
        <nav className={menuOpen ? 'landing-links open' : 'landing-links'} aria-label="Landing navigation">
          <a href="#home" onClick={() => setMenuOpen(false)}>
            Home
          </a>
          <a href="#how" onClick={() => setMenuOpen(false)}>
            How it works
          </a>
          <button
            type="button"
            className="mobile-menu-action"
            onClick={() => {
              setMenuOpen(false)
              onOpenAuth('login')
            }}
          >
            Log in
          </button>
          <button
            type="button"
            className="mobile-menu-action primary"
            onClick={() => {
              setMenuOpen(false)
              onOpenAuth('register')
            }}
          >
            Create my mountain
          </button>
        </nav>
        <div className="landing-actions">
          <button type="button" className="text-button" onClick={() => onOpenAuth('login')}>
            <LogIn size={16} /> Log in
          </button>
          <button type="button" className="primary-button compact" onClick={() => onOpenAuth('register')}>
            Get started <ArrowRight size={16} />
          </button>
          <button
            type="button"
            className="menu-button"
            onClick={() => setMenuOpen(!menuOpen)}
            aria-label="Toggle menu"
          >
            {menuOpen ? <X size={20} /> : <Menu size={20} />}
          </button>
        </div>
      </header>

      <section className="hero" id="home">
        <div className="hero-copy">
          <div className="hero-kicker">
            <Sparkles size={15} /> Live 3D Winter World
          </div>
          <h1>
            Your Christmas.
            <br />
            <span>Your character.</span>
            <br />
            Your Gift Mountain.
          </h1>
          <p>
            Build an interactive 3D holiday diorama with a living character, snowy effects, and a
            personal sharing link where friends leave virtual presents.
          </p>
          <div className="hero-buttons">
            <button type="button" className="primary-button" onClick={() => onOpenAuth('register')}>
              Create my mountain <ArrowRight size={18} />
            </button>
            <button type="button" className="secondary-button" onClick={() => onOpenAuth('login')}>
              Log in
            </button>
          </div>

          <div className="landing-reaction-hint">
            <span>Tap the 3D buddy or try an action:</span>
            <div className="mini-reaction-row">
              {REACTIONS.slice(0, 4).map((r) => (
                <button
                  type="button"
                  key={r.id}
                  className="mini-pill"
                  onClick={() => triggerReaction(r.id)}
                >
                  {r.emoji} {r.label}
                </button>
              ))}
            </div>
          </div>
        </div>

        <div className="hero-3d-stage">
          <Suspense fallback={<div className="winter-scene winter-scene-loading">Loading 3D world…</div>}>
            <WinterMountainScene
              character={LANDING_CHARACTER}
              environment={LANDING_ENVIRONMENT}
              gifts={[]}
              reaction={reaction}
              reactionNonce={reactionNonce}
              mode="landing"
              showControls={false}
              onCharacterClick={() => triggerReaction('celebrate')}
            />
          </Suspense>
          <span className="drag-hint">Drag to rotate • Tap buddy to celebrate</span>
        </div>
      </section>

      <section className="steps-strip" id="how">
        <article>
          <span>01</span>
          <div>
            <strong>Pick your 3D buddy</strong>
            <small>Saved permanently to your account</small>
          </div>
        </article>
        <article>
          <span>02</span>
          <div>
            <strong>Customize your 3D world</strong>
            <small>Outfits, hats, themes &amp; snow</small>
          </div>
        </article>
        <article>
          <span>03</span>
          <div>
            <strong>Collect real friend gifts</strong>
            <small>Every gift lands on your mountain</small>
          </div>
        </article>
      </section>
    </main>
  )
}
