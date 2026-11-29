import { createElement, useState, type CSSProperties } from 'react'
import {
  ArrowLeft,
  ArrowRight,
  Bell,
  Check,
  ChevronRight,
  Download,
  Gift,
  House,
  Menu,
  Palette,
  Share2,
  ShoppingBag,
  Smile,
  Sparkles,
  Star,
  UserRound,
  WandSparkles,
  X,
} from 'lucide-react'

type Screen = 'landing' | 'auth' | 'character' | 'app'
type AuthMode = 'login' | 'register'

const characters = [
  { id: 'santa', name: 'Jolly Santa', role: 'The gift giver', emoji: '🎅', model: '/assets/models/characters/santa.glb', color: '#e9a2a2' },
  { id: 'snowman', name: 'Frosty', role: 'Winter buddy', emoji: '⛄', model: '/assets/models/characters/snowman.glb', color: '#9dc9d6' },
  { id: 'elf', name: 'Jingle', role: 'Workshop elf', emoji: '🧝', model: '/assets/models/characters/elf.glb', color: '#92c59d' },
  { id: 'penguin', name: 'Pippin', role: 'Snow explorer', emoji: '🐧', model: '/assets/models/characters/penguin.glb', color: '#9eb6ca' },
  { id: 'reindeer', name: 'Rudolph', role: 'The trailblazer', emoji: '🦌', model: '/assets/models/characters/reindeer.glb', color: '#dab18f' },
  { id: 'bear', name: 'Cocoa', role: 'Cozy companion', emoji: '🐻', model: '/assets/models/characters/bear.glb', color: '#d9c8aa' },
  { id: 'human', name: 'Noel', role: 'Holiday explorer', emoji: '🧣', model: '/assets/models/characters/human.glb', color: '#9db8d7' },
  { id: 'gingerbread', name: 'Gingy', role: 'Sweet mascot', emoji: '🍪', model: '/assets/models/characters/gingerbread.glb', color: '#cba17d' },
]

const snowflakes = Array.from({ length: 28 }, (_, index) => index)

function ModelViewer({
  src,
  className = '',
  interactive = true,
}: {
  src: string
  className?: string
  interactive?: boolean
}) {
  return createElement('model-viewer', {
    className,
    src,
    alt: 'Interactive 3D holiday character',
    'camera-controls': interactive ? '' : undefined,
    'auto-rotate': interactive ? '' : undefined,
    exposure: '1.08',
    'shadow-intensity': '1',
    'camera-orbit': interactive ? '0deg 72deg 4.3m' : '0deg 72deg 3.2m',
  })
}

function Snow() {
  return (
    <div className="snow" aria-hidden="true">
      {snowflakes.map((flake) => (
        <span
          key={flake}
          style={{
            '--left': `${(flake * 37) % 100}%`,
            '--delay': `${-(flake % 11) * 0.8}s`,
            '--duration': `${9 + (flake % 7)}s`,
          } as CSSProperties}
        />
      ))}
    </div>
  )
}

function Brand({ onClick }: { onClick?: () => void }) {
  return (
    <button className="brand" onClick={onClick} aria-label="Gift Mountain home">
      <img src="/app-icon.png" alt="" />
      <span>Gift Mountain</span>
    </button>
  )
}

function Landing({ goAuth }: { goAuth: (mode: AuthMode) => void }) {
  const [menuOpen, setMenuOpen] = useState(false)

  return (
    <main className="landing-screen">
      <Snow />
      <header className="landing-nav">
        <Brand />
        <nav className={menuOpen ? 'landing-links open' : 'landing-links'} aria-label="Landing navigation">
          <a href="#home">Home</a>
          <a href="#how">How it works</a>
        </nav>
        <div className="landing-actions">
          <button className="text-button" onClick={() => goAuth('login')}>Log in</button>
          <a className="apk-button" href="https://github.com/klint-droid/gifting-app/raw/refs/heads/main/downloads/gift-mountain.apk" download>
            <Download size={15} /> <span>Download APK</span>
          </a>
          <button className="primary-button compact" onClick={() => goAuth('register')}>Get started <ArrowRight size={16} /></button>
          <button className="menu-button" onClick={() => setMenuOpen(!menuOpen)} aria-label="Toggle menu">
            {menuOpen ? <X size={20} /> : <Menu size={20} />}
          </button>
        </div>
      </header>

      <section className="hero" id="home">
        <div className="hero-copy">
          <div className="hero-kicker"><Sparkles size={15} /> A world of winter magic</div>
          <h1>Your Christmas.<br /><span>Your character.</span><br />Your Gift Mountain.</h1>
          <p>Create a personalized 3D Christmas world, invite friends, and collect virtual gifts with messages they'll remember.</p>
          <div className="hero-buttons">
            <button className="primary-button" onClick={() => goAuth('register')}>Create my mountain <ArrowRight size={18} /></button>
            <button className="secondary-button" onClick={() => goAuth('register')}>Explore demo</button>
          </div>
          <a className="apk-hero-link" href="https://github.com/klint-droid/gifting-app/raw/refs/heads/main/downloads/gift-mountain.apk" download>
            <Download size={15} /> Android app available — download APK
          </a>
          <div className="social-proof">
            <div className="proof-avatars"><span>🧝</span><span>🐻</span><span>🎅</span></div>
            <div><strong>12,000+ magical moments</strong><small>shared this season</small></div>
          </div>
        </div>

        <div className="hero-art">
          <div className="hero-orbit orbit-one"><Star size={14} /></div>
          <div className="hero-orbit orbit-two"><Sparkles size={14} /></div>
          <div className="hero-character">
            <ModelViewer src="/assets/models/characters/santa.glb" />
          </div>
          <div className="gift-platform">
            <div className="gift-box red"><i /><b /></div>
            <div className="gift-box teal"><i /><b /></div>
            <div className="gift-box gold"><i /><b /></div>
          </div>
        </div>
      </section>

      <section className="steps-strip" id="how">
        <article><span>01</span><div><strong>Choose a character</strong><small>Make the world feel like you</small></div></article>
        <ChevronRight size={18} />
        <article><span>02</span><div><strong>Build your mountain</strong><small>Personalize every snowy detail</small></div></article>
        <ChevronRight size={18} />
        <article><span>03</span><div><strong>Share the magic</strong><small>Friends leave gifts and wishes</small></div></article>
      </section>
    </main>
  )
}

function AuthScreen({ initialMode, onSuccess, onBack }: { initialMode: AuthMode; onSuccess: () => void; onBack: () => void }) {
  const [mode, setMode] = useState<AuthMode>(initialMode)
  const [showPassword, setShowPassword] = useState(false)

  function submit(event: React.FormEvent) {
    event.preventDefault()
    onSuccess()
  }

  return (
    <main className="auth-screen">
      <button className="back-button" onClick={onBack}><ArrowLeft size={18} /> Back</button>
      <section className="auth-art">
        <Brand />
        <div className="auth-art-copy">
          <div className="auth-snowman"><ModelViewer src="/assets/models/characters/snowman.glb" /></div>
          <h2>Your own little<br />Christmas world.</h2>
          <p>Build it once. Fill it with memories all season long.</p>
        </div>
        <div className="auth-stars"><Sparkles size={18} /><Star size={12} /><Sparkles size={14} /></div>
      </section>

      <section className="auth-panel">
        <div className="auth-card">
          <div className="auth-mobile-brand"><Brand /></div>
          <p className="auth-kicker">{mode === 'register' ? 'Start your journey' : 'Welcome back'}</p>
          <h1>{mode === 'register' ? 'Create your account' : 'Log in to your mountain'}</h1>
          <p className="auth-description">
            {mode === 'register' ? 'A personalized holiday world is only a few steps away.' : 'Continue creating and sharing your Christmas memories.'}
          </p>

          <div className="auth-tabs">
            <button className={mode === 'login' ? 'active' : ''} onClick={() => setMode('login')}>Log in</button>
            <button className={mode === 'register' ? 'active' : ''} onClick={() => setMode('register')}>Create account</button>
          </div>

          <form onSubmit={submit}>
            {mode === 'register' && (
              <label>Display name<input required placeholder="How friends will see you" /></label>
            )}
            <label>Email address<input required type="email" placeholder="you@example.com" /></label>
            <label>Password
              <div className="password-field">
                <input required type={showPassword ? 'text' : 'password'} placeholder="At least 8 characters" />
                <button type="button" onClick={() => setShowPassword(!showPassword)}>{showPassword ? 'Hide' : 'Show'}</button>
              </div>
            </label>
            {mode === 'register' && (
              <label className="checkbox-row">
                <input type="checkbox" required />
                <span>I agree to the Terms and Privacy Policy</span>
              </label>
            )}
            <button className="auth-submit" type="submit">
              {mode === 'register' ? 'Create account' : 'Log in'} <ArrowRight size={17} />
            </button>
          </form>

          <div className="auth-divider"><span>or continue with</span></div>
          <div className="social-auth">
            <button type="button"><b>G</b> Google</button>
            <button type="button"><b>●</b> Apple</button>
          </div>
        </div>
      </section>
    </main>
  )
}

function CharacterScreen({ onBack, onContinue }: { onBack: () => void; onContinue: (characterId: string) => void }) {
  const [selected, setSelected] = useState(characters[0])

  return (
    <main className="character-screen">
      <Snow />
      <header className="character-header">
        <button className="back-button light" onClick={onBack}><ArrowLeft size={18} /> Back</button>
        <div className="character-progress"><i /><i /><i className="muted" /></div>
        <button className="skip-button" onClick={() => onContinue(selected.id)}>Skip for now</button>
      </header>

      <section className="character-content">
        <div className="character-intro">
          <p>STEP 1 OF 3</p>
          <h1>Choose your character</h1>
          <span>Pick the holiday friend who will stand beside your Gift Mountain.</span>
        </div>

        <div className="character-layout">
          <div className="character-preview">
            <div className="preview-aura" />
            <ModelViewer key={selected.id} src={selected.model} className="selected-model" />
            <div className="preview-name">
              <div className="preview-emoji">{selected.emoji}</div>
              <div><strong>{selected.name}</strong><span>{selected.role}</span></div>
              <Check size={17} />
            </div>
          </div>

          <div className="character-picker">
            <div className="picker-heading"><span>CHARACTERS</span><small>{characters.length} available</small></div>
            <div className="character-grid">
              {characters.map((character) => (
                <button
                  key={character.id}
                  className={selected.id === character.id ? 'character-card active' : 'character-card'}
                  onClick={() => setSelected(character)}
                  style={{ '--character-color': character.color } as CSSProperties}
                >
                  {selected.id === character.id && <span className="selected-check"><Check size={12} /></span>}
                  <span className="character-emoji">{character.emoji}</span>
                  <strong>{character.name}</strong>
                </button>
              ))}
            </div>
          </div>
        </div>

        <div className="character-footer">
          <button className="primary-button" onClick={() => onContinue(selected.id)}>Choose {selected.name} <ArrowRight size={18} /></button>
        </div>
      </section>
    </main>
  )
}

function Dashboard({ onHome, characterId }: { onHome: () => void; characterId: string }) {
  const character = characters.find((item) => item.id === characterId) ?? characters[0]
  const gifts = [
    { sender: 'Maya', type: 'Classic present', emoji: '🎁', color: '#e84a4a' },
    { sender: 'Leo', type: 'Snow globe', emoji: '🔮', color: '#63a7c7' },
    { sender: 'Sofia', type: 'Golden gift', emoji: '✨', color: '#e7af42' },
  ]

  return (
    <main className="dashboard-screen">
      <Snow />
      <header className="topbar">
        <Brand onClick={onHome} />
        <nav className="desktop-nav" aria-label="Main navigation">
          <button className="nav-item active"><House size={17} />Mountain</button>
          <button className="nav-item"><Gift size={17} />Gifts</button>
          <button className="nav-item"><Smile size={17} />Character</button>
          <button className="nav-item"><Palette size={17} />Customize</button>
        </nav>
        <div className="top-actions">
          <button className="icon-button" aria-label="Notifications"><Bell size={19} /></button>
          <button className="profile-button" aria-label="Profile"><UserRound size={18} /></button>
        </div>
      </header>

      <section className="mountain-stage">
        <aside className="status-card">
          <p className="eyebrow">YOUR MOUNTAIN</p>
          <h1>Klint&apos;s<br />Gift Mountain</h1>
          <div className="status-divider" />
          <div className="metric-row"><strong>12</strong><span>gifts received</span></div>
          <div className="metric-row"><strong className="gold">5</strong><span>unopened gifts</span></div>
          <div className="live-status"><i /> Mountain is live</div>
        </aside>

        <div className="scene-wrap">
          <img
            className="scene-artwork"
            src="/images/gift-mountain-winter-scene.png"
            alt="Snowy Gift Mountain with a snowman and presents on both sides"
          />
          <ModelViewer
            src={character.model}
            className="foreground-character"
            interactive={false}
          />
        </div>

        <aside className="quick-panel">
          <p className="eyebrow">QUICK ACTIONS</p>
          <button className="quick-action primary"><span className="action-icon"><Gift size={20} /></span><span><strong>Open Gifts</strong><small>5 waiting</small></span></button>
          <button className="quick-action"><span className="action-icon"><WandSparkles size={20} /></span><span><strong>Customize</strong><small>Make it yours</small></span></button>
          <button className="quick-action"><span className="action-icon"><Share2 size={20} /></span><span><strong>Share Mountain</strong><small>Invite friends</small></span></button>
        </aside>

        <div className="recent-gifts">
          {gifts.map((gift) => (
            <button className="gift-chip" key={gift.sender}>
              <span className="gift-avatar" style={{ background: gift.color }}>{gift.emoji}</span>
              <span><small>From {gift.sender}</small><strong>{gift.type}</strong></span>
            </button>
          ))}
        </div>
      </section>

      <footer className="bottom-nav" aria-label="Mobile navigation">
        <button className="bottom-item active"><House size={20} /><span>Mountain</span></button>
        <button className="bottom-item"><Gift size={20} /><span>Gifts</span></button>
        <button className="bottom-item"><Smile size={20} /><span>Character</span></button>
        <button className="bottom-item"><ShoppingBag size={20} /><span>Settings</span></button>
      </footer>
    </main>
  )
}

function App() {
  const [screen, setScreen] = useState<Screen>('landing')
  const [authMode, setAuthMode] = useState<AuthMode>('register')
  const [selectedCharacterId, setSelectedCharacterId] = useState(characters[0].id)

  function openAuth(mode: AuthMode) {
    setAuthMode(mode)
    setScreen('auth')
  }

  return (
    <>
      {screen === 'landing' && <Landing goAuth={openAuth} />}
      {screen === 'auth' && <AuthScreen initialMode={authMode} onBack={() => setScreen('landing')} onSuccess={() => setScreen('character')} />}
      {screen === 'character' && <CharacterScreen onBack={() => setScreen('auth')} onContinue={(characterId) => { setSelectedCharacterId(characterId); setScreen('app') }} />}
      {screen === 'app' && <Dashboard onHome={() => setScreen('landing')} characterId={selectedCharacterId} />}
    </>
  )
}

export default App
