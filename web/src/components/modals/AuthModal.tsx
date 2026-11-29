import { useState } from 'react'
import { ArrowRight, Eye, EyeOff } from 'lucide-react'
import {
  EmailAlreadyRegisteredError,
  type IMountainWorldRepository,
  type LoadedSession,
} from '../../domain/repository'
import { ModalShell } from './ModalShell'

export type AuthMode = 'login' | 'register'

interface AuthModalProps {
  initialMode: AuthMode
  repository: IMountainWorldRepository
  onClose: () => void
  onAuthenticated: (session: LoadedSession) => void
}

export function AuthModal({
  initialMode,
  repository,
  onClose,
  onAuthenticated,
}: AuthModalProps) {
  const [mode, setMode] = useState<AuthMode>(initialMode)
  const [displayName, setDisplayName] = useState('')
  const [email, setEmail] = useState('')
  const [password, setPassword] = useState('')
  const [showPassword, setShowPassword] = useState(false)
  const [busy, setBusy] = useState(false)
  const [error, setError] = useState('')
  const [info, setInfo] = useState('')
  const [duplicateEmailFound, setDuplicateEmailFound] = useState(false)

  async function handleEmailBlur() {
    if (mode !== 'register' || !email.trim()) return
    const exists = await repository.isEmailRegistered(email)
    if (exists) {
      setDuplicateEmailFound(true)
      setError(`An account with "${email.trim().toLowerCase()}" already exists. Please log in instead.`)
    }
  }

  async function handleSubmit(e: React.FormEvent) {
    e.preventDefault()
    setError('')
    setInfo('')
    setDuplicateEmailFound(false)
    setBusy(true)
    try {
      const session =
        mode === 'register'
          ? await repository.signUp({ displayName, email, password })
          : await repository.signIn({ email, password })
      onAuthenticated(session)
    } catch (err) {
      if (err instanceof EmailAlreadyRegisteredError) {
        setDuplicateEmailFound(true)
      }
      setError((err as Error).message)
      setBusy(false)
    }
  }

  async function handleForgot() {
    setError('')
    setInfo('')
    try {
      await repository.sendPasswordReset(email)
      setInfo(`Password reset link sent to ${email.trim().toLowerCase()}.`)
    } catch (err) {
      setError((err as Error).message)
    }
  }

  function switchToLogin() {
    setMode('login')
    setDuplicateEmailFound(false)
    setError('')
    setInfo('Enter your password to log in with this existing account.')
  }

  return (
    <ModalShell
      kicker={mode === 'register' ? 'Start your winter world' : 'Welcome back'}
      title={mode === 'register' ? 'Create account' : 'Log in'}
      ariaLabel={mode === 'register' ? 'Create your Gift Mountain account' : 'Log in to Gift Mountain'}
      disableClose={busy}
      onClose={onClose}
    >
      <div className="auth-tabs">
        <button
          type="button"
          className={mode === 'login' ? 'active' : ''}
          onClick={() => {
            setMode('login')
            setDuplicateEmailFound(false)
            setError('')
            setInfo('')
          }}
        >
          Log in
        </button>
        <button
          type="button"
          className={mode === 'register' ? 'active' : ''}
          onClick={() => {
            setMode('register')
            setDuplicateEmailFound(false)
            setError('')
            setInfo('')
          }}
        >
          Create account
        </button>
      </div>

      {error && (
        <div className="form-alert error">
          <div>{error}</div>
          {duplicateEmailFound && mode === 'register' && (
            <div className="duplicate-email-actions">
              <button type="button" className="duplicate-action-btn" onClick={switchToLogin}>
                Switch to Log in
              </button>
              <button type="button" className="duplicate-action-btn secondary" onClick={() => void handleForgot()}>
                Reset password
              </button>
            </div>
          )}
        </div>
      )}
      {info && <div className="form-alert success">{info}</div>}

      <form onSubmit={handleSubmit} className="auth-form">
        {mode === 'register' && (
          <label>
            Display name
            <input
              required
              value={displayName}
              onChange={(e) => setDisplayName(e.target.value)}
              placeholder="How friends will see you"
              maxLength={60}
            />
          </label>
        )}
        <label>
          Email address
          <input
            required
            type="email"
            value={email}
            onChange={(e) => {
              setEmail(e.target.value)
              if (duplicateEmailFound) {
                setDuplicateEmailFound(false)
                setError('')
              }
            }}
            onBlur={() => void handleEmailBlur()}
            placeholder="you@example.com"
          />
        </label>
        <label>
          Password
          <div className="password-field">
            <input
              required
              minLength={6}
              type={showPassword ? 'text' : 'password'}
              value={password}
              onChange={(e) => setPassword(e.target.value)}
              placeholder="At least 6 characters"
            />
            <button
              type="button"
              onClick={() => setShowPassword((prev) => !prev)}
              aria-label={showPassword ? 'Hide password' : 'Show password'}
            >
              {showPassword ? <EyeOff size={16} /> : <Eye size={16} />}
            </button>
          </div>
        </label>

        <button className="primary-button full-width" type="submit" disabled={busy}>
          {busy
            ? mode === 'register'
              ? 'Creating your 3D world…'
              : 'Signing in…'
            : mode === 'register'
              ? 'Create my mountain'
              : 'Log in'}
          <ArrowRight size={17} />
        </button>

        {mode === 'login' && (
          <button type="button" className="link-button" onClick={handleForgot} disabled={busy}>
            Forgot password? Send reset email
          </button>
        )}
      </form>
    </ModalShell>
  )
}
