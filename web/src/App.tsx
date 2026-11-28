import {
  Bell,
  Gift,
  House,
  Palette,
  Share2,
  ShoppingBag,
  Smile,
  Sparkles,
  UserRound,
  WandSparkles,
} from 'lucide-react'
import { createElement, type CSSProperties } from 'react'

const snowflakes = Array.from({ length: 34 }, (_, index) => index)
const gifts = [
  { sender: 'Maya', type: 'Classic present', emoji: '🎁', color: '#e84a4a' },
  { sender: 'Leo', type: 'Snow globe', emoji: '🔮', color: '#63a7c7' },
  { sender: 'Sofia', type: 'Golden gift', emoji: '✨', color: '#e7af42' },
]

function App() {
  return (
    <main className="app-shell">
      <div className="snow" aria-hidden="true">
        {snowflakes.map((flake) => (
          <span
            key={flake}
            style={{
              '--flake': flake,
              '--left': `${(flake * 29) % 100}%`,
              '--delay': `${-(flake % 12) * 0.6}s`,
              '--duration': `${9 + (flake % 7)}s`,
            } as CSSProperties}
          />
        ))}
      </div>

      <header className="topbar">
        <div className="brand">
          <img className="brand-mark" src="/app-icon.png" alt="Gift Mountain" />
          <strong>Gift Mountain</strong>
        </div>

        <nav className="desktop-nav" aria-label="Main navigation">
          <button className="nav-item active"><House size={17} />Mountain</button>
          <button className="nav-item"><Gift size={17} />Gifts</button>
          <button className="nav-item"><Smile size={17} />Character</button>
          <button className="nav-item"><Palette size={17} />Customize</button>
        </nav>

        <div className="top-actions">
          <button className="icon-button" aria-label="Notifications"><Bell size={19} /></button>
          <button className="profile-button" aria-label="Profile">
            <UserRound size={18} />
          </button>
        </div>
      </header>

      <section className="mountain-stage" aria-label="Klint's Gift Mountain">
        <aside className="status-card">
          <p className="eyebrow">YOUR MOUNTAIN</p>
          <h1>Klint&apos;s<br />Gift Mountain</h1>
          <div className="status-divider" />
          <div className="metric-row">
            <strong>12</strong>
            <span>gifts received</span>
          </div>
          <div className="metric-row">
            <strong className="gold">5</strong>
            <span>unopened gifts</span>
          </div>
          <div className="live-status"><i /> Mountain is live</div>
        </aside>

        <div className="scene-wrap">
          <div className="mountain-glow" />
          {createElement('model-viewer', {
            src: '/assets/models/characters/snowman.glb',
            alt: "A cheerful snowman in Klint's winter world",
            'camera-controls': true,
            'auto-rotate': true,
            'disable-zoom': true,
            exposure: '1.12',
            'shadow-intensity': '1',
            'camera-orbit': '0deg 72deg 4.2m',
          })}

          <div className="gift-pile" aria-label="Gift mountain preview">
            <span className="present present-red" />
            <span className="present present-blue" />
            <span className="present present-gold" />
          </div>
        </div>

        <aside className="quick-panel">
          <p className="eyebrow">QUICK ACTIONS</p>
          <button className="quick-action primary">
            <span className="action-icon"><Gift size={20} /></span>
            <span><strong>Open Gifts</strong><small>5 waiting</small></span>
          </button>
          <button className="quick-action">
            <span className="action-icon"><WandSparkles size={20} /></span>
            <span><strong>Customize</strong><small>Make it yours</small></span>
          </button>
          <button className="quick-action">
            <span className="action-icon"><Share2 size={20} /></span>
            <span><strong>Share Mountain</strong><small>Invite friends</small></span>
          </button>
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

      <div className="sparkle sparkle-one"><Sparkles size={18} /></div>
      <div className="sparkle sparkle-two"><Sparkles size={14} /></div>
    </main>
  )
}

export default App
