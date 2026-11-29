import { useState } from 'react'
import { LogOut } from 'lucide-react'
import type { AppUser } from '../../domain/models'
import { ModalShell } from './ModalShell'

interface AccountModalProps {
  user: AppUser
  emailNotificationsEnabled: boolean
  onClose: () => void
  onSaveAccount: (newName: string, emailNotificationsEnabled: boolean) => Promise<void>
  onSignOut: () => void
}

export function AccountModal({
  user,
  emailNotificationsEnabled,
  onClose,
  onSaveAccount,
  onSignOut,
}: AccountModalProps) {
  const [draftName, setDraftName] = useState(user.displayName)
  const [notifyEmail, setNotifyEmail] = useState(emailNotificationsEnabled)
  const [saving, setSaving] = useState(false)
  const [msg, setMsg] = useState('')
  const [isError, setIsError] = useState(false)

  async function handleSubmit(e: React.FormEvent) {
    e.preventDefault()
    if (!draftName.trim()) return
    setSaving(true)
    setMsg('')
    setIsError(false)
    try {
      await onSaveAccount(draftName.trim(), notifyEmail)
      setMsg('Account preferences saved!')
    } catch (err) {
      setMsg((err as Error).message)
      setIsError(true)
    } finally {
      setSaving(false)
    }
  }

  return (
    <ModalShell kicker="SAVED PROFILE" title={user.displayName} onClose={onClose}>
      <p className="modal-desc">{user.email}</p>
      <form onSubmit={handleSubmit} className="auth-form">
        <label>
          Display name
          <input value={draftName} onChange={(e) => setDraftName(e.target.value)} maxLength={60} />
        </label>
        <label className="checkbox-row">
          <input
            type="checkbox"
            checked={notifyEmail}
            onChange={(e) => setNotifyEmail(e.target.checked)}
          />
          <span>Email me when friends send new gifts</span>
        </label>
        {msg && <div className={isError ? 'form-alert error' : 'form-alert success'}>{msg}</div>}
        <button type="submit" className="primary-button full-width" disabled={saving}>
          {saving ? 'Saving…' : 'Save Account Preferences'}
        </button>
      </form>
      <button type="button" className="secondary-button full-width logout-btn" onClick={onSignOut}>
        <LogOut size={16} /> Log out
      </button>
    </ModalShell>
  )
}
