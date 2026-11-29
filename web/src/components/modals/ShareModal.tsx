import { useState } from 'react'
import { Copy, Eye, Gift } from 'lucide-react'
import { ModalShell } from './ModalShell'

interface ShareModalProps {
  shareUrl: string
  onClose: () => void
  onPreviewVisitor: () => void
  onDropGift: () => void
}

export function ShareModal({
  shareUrl,
  onClose,
  onPreviewVisitor,
  onDropGift,
}: ShareModalProps) {
  const [copied, setCopied] = useState(false)

  function copyShareLink() {
    void navigator.clipboard?.writeText(shareUrl)
    setCopied(true)
    window.setTimeout(() => setCopied(false), 2200)
  }

  return (
    <ModalShell kicker="INVITE FRIENDS" title="Share Your Gift Mountain" onClose={onClose}>
      <p className="modal-desc">
        Friends open this link without creating an account and leave 3D gifts directly on your mountain.
      </p>
      <div className="share-link-box">
        <code>{shareUrl}</code>
        <button type="button" className="primary-button compact" onClick={copyShareLink}>
          <Copy size={15} /> {copied ? 'Copied!' : 'Copy'}
        </button>
      </div>
      <div className="share-actions">
        <button type="button" className="secondary-button" onClick={onPreviewVisitor}>
          <Eye size={16} /> Preview Visitor View
        </button>
        <button type="button" className="primary-button" onClick={onDropGift}>
          <Gift size={17} /> Drop a Gift Here
        </button>
      </div>
    </ModalShell>
  )
}
