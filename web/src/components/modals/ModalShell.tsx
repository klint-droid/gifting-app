import { useEffect, type ReactNode } from 'react'
import { X } from 'lucide-react'

interface ModalShellProps {
  kicker: string
  title: string
  ariaLabel?: string
  disableClose?: boolean
  onClose: () => void
  children: ReactNode
}

export function ModalShell({
  kicker,
  title,
  ariaLabel,
  disableClose = false,
  onClose,
  children,
}: ModalShellProps) {
  useEffect(() => {
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape' && !disableClose) onClose()
    }
    window.addEventListener('keydown', onKey)
    return () => window.removeEventListener('keydown', onKey)
  }, [disableClose, onClose])

  return (
    <div
      className="modal-backdrop"
      role="dialog"
      aria-modal="true"
      aria-label={ariaLabel ?? title}
      onClick={(e) => {
        if (e.target === e.currentTarget && !disableClose) onClose()
      }}
    >
      <div className="modal-card">
        <div className="modal-header">
          <div>
            <p className="modal-kicker">{kicker}</p>
            <h2>{title}</h2>
          </div>
          <button
            type="button"
            className="modal-close"
            onClick={onClose}
            disabled={disableClose}
            aria-label={`Close ${title}`}
          >
            <X size={20} />
          </button>
        </div>
        {children}
      </div>
    </div>
  )
}
