import { useEffect, useState } from 'react'
import { AuthModal, type AuthMode } from './components/modals/AuthModal'
import { SlugFormatter } from './domain/catalog'
import type { AppUser, GiftItem, GiftMountain } from './domain/models'
import type { LoadedSession } from './domain/repository'
import { CharacterSetupPage } from './pages/CharacterSetupPage'
import { DashboardPage } from './pages/DashboardPage'
import { LandingPage } from './pages/LandingPage'
import { mountainRepository } from './services/firebaseRepository'

type Screen = 'landing' | 'character' | 'app' | 'visitor'

export default function App() {
  const [routeSlug, setRouteSlug] = useState<string | null>(() => SlugFormatter.routeSlugFromLocation())
  const [screen, setScreen] = useState<Screen>('landing')
  const [authModalMode, setAuthModalMode] = useState<AuthMode | null>(null)
  const [booting, setBooting] = useState(true)
  const [sessionUser, setSessionUser] = useState<AppUser | null>(null)
  const [ownMountain, setOwnMountain] = useState<GiftMountain | null>(null)
  const [visitedMountain, setVisitedMountain] = useState<GiftMountain | null>(null)
  const [gifts, setGifts] = useState<GiftItem[]>([])

  useEffect(() => {
    const syncRoute = () => setRouteSlug(SlugFormatter.routeSlugFromLocation())
    window.addEventListener('hashchange', syncRoute)
    window.addEventListener('popstate', syncRoute)
    return () => {
      window.removeEventListener('hashchange', syncRoute)
      window.removeEventListener('popstate', syncRoute)
    }
  }, [])

  useEffect(() => {
    return mountainRepository.observeAuthSession((loaded) => {
      if (loaded) {
        setSessionUser(loaded.user)
        setOwnMountain(loaded.mountain)
        if (!SlugFormatter.routeSlugFromLocation()) {
          setScreen(loaded.needsCharacterSetup ? 'character' : 'app')
        }
      } else {
        setSessionUser(null)
        setOwnMountain(null)
        if (!SlugFormatter.routeSlugFromLocation()) {
          setGifts([])
          setScreen('landing')
        }
      }
      setBooting(false)
    })
  }, [])

  useEffect(() => {
    if (!routeSlug) {
      setVisitedMountain(null)
      return
    }
    setBooting(true)
    return mountainRepository.subscribeMountainBySlug(routeSlug, (mtn) => {
      setVisitedMountain(mtn)
      setScreen(mtn ? 'visitor' : 'landing')
      setBooting(false)
    })
  }, [routeSlug])

  const activeMountain = routeSlug ? visitedMountain : ownMountain

  useEffect(() => {
    if (!activeMountain) return
    return mountainRepository.subscribeGifts(activeMountain.mountainId, setGifts)
  }, [activeMountain?.mountainId])

  function handleAuthenticated(loaded: LoadedSession) {
    setSessionUser(loaded.user)
    setOwnMountain(loaded.mountain)
    setAuthModalMode(null)
    if (routeSlug) {
      window.history.replaceState(null, '', '/')
      setRouteSlug(null)
    }
    setScreen(loaded.needsCharacterSetup ? 'character' : 'app')
  }

  async function handleSignOut() {
    await mountainRepository.signOut()
    setSessionUser(null)
    setOwnMountain(null)
    if (!routeSlug) {
      setGifts([])
      setScreen('landing')
    }
  }

  if (booting) {
    return (
      <main className="boot-screen">
        <div className="boot-card">
          <img src="/app-icon.png" alt="Gift Mountain" />
          <strong>Preparing your 3D Gift Mountain…</strong>
        </div>
      </main>
    )
  }

  return (
    <>
      {screen === 'landing' && <LandingPage onOpenAuth={setAuthModalMode} />}
      {screen === 'character' && sessionUser && ownMountain && (
        <CharacterSetupPage
          user={sessionUser}
          mountain={ownMountain}
          repository={mountainRepository}
          onSaved={(updated) => {
            setOwnMountain(updated)
            setScreen('app')
          }}
        />
      )}
      {(screen === 'app' || screen === 'visitor') && activeMountain && (
        <DashboardPage
          user={sessionUser}
          mountain={activeMountain}
          gifts={gifts}
          repository={mountainRepository}
          initialVisitorPreview={screen === 'visitor'}
          onOpenAuth={setAuthModalMode}
          onReturnToMyMountain={() => {
            window.history.replaceState(null, '', '/')
            setRouteSlug(null)
            setScreen('app')
          }}
          onMountainUpdated={(updated) => {
            setOwnMountain(updated)
            setSessionUser((prev) =>
              prev
                ? { ...prev, displayName: updated.ownerDisplayName, mountainSlug: updated.uniqueSlug }
                : prev,
            )
          }}
          onSignOut={() => void handleSignOut()}
        />
      )}

      {authModalMode && (
        <AuthModal
          initialMode={authModalMode}
          repository={mountainRepository}
          onClose={() => setAuthModalMode(null)}
          onAuthenticated={handleAuthenticated}
        />
      )}
    </>
  )
}
