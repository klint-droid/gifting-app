import { GiftUnlockPolicy, WorldCatalog } from '../domain/catalog'
import type { GiftItem, GiftMountain } from '../domain/models'

class FreeEmailNotifier {
  private readonly webhookUrl: string

  constructor() {
    const raw = import.meta.env.VITE_GIFT_NOTIFY_WEBHOOK_URL
    this.webhookUrl = typeof raw === 'string' ? raw.trim() : ''
  }

  get isConfigured(): boolean {
    return this.webhookUrl.startsWith('https://')
  }

  syncOwnerSubscription(params: {
    mountainId: string
    ownerName: string
    email: string
    enabled: boolean
  }): void {
    if (!this.isConfigured || !params.email.includes('@')) return
    this.post({
      action: 'registerOwner',
      mountainId: params.mountainId,
      ownerName: params.ownerName,
      email: params.email.trim().toLowerCase(),
      enabled: params.enabled,
    })
  }

  notifyGiftSent(params: { mountain: GiftMountain; gift: GiftItem }): void {
    if (!this.isConfigured) return
    if (params.mountain.privacySettings.emailNotificationsEnabled === false) return

    const giftMeta = WorldCatalog.giftById(params.gift.giftType)
    const senderName = params.gift.isAnonymous ? 'Secret Santa' : params.gift.senderName
    const unlockAt = params.mountain.privacySettings.giftUnlockAt ?? null
    const sealedUntil = GiftUnlockPolicy.isLocked(unlockAt)
      ? GiftUnlockPolicy.formatFullDate(unlockAt)
      : ''
    const rawMessage = params.gift.message.trim()
    const messagePreview = rawMessage.length > 140 ? `${rawMessage.slice(0, 139)}…` : rawMessage

    this.post({
      action: 'notifyGift',
      mountainId: params.mountain.mountainId,
      mountainTitle: params.mountain.title,
      mountainUrl: `${window.location.origin}/#/m/${params.mountain.uniqueSlug}`,
      senderName,
      giftName: giftMeta.name,
      sealedUntil,
      messagePreview,
    })
  }

  private post(payload: Record<string, unknown>): void {
    try {
      void fetch(this.webhookUrl, {
        method: 'POST',
        mode: 'no-cors',
        keepalive: true,
        headers: { 'Content-Type': 'text/plain;charset=utf-8' },
        body: JSON.stringify(payload),
      }).catch(() => {})
    } catch {
      // Never block UI flow if notification webhook fails
    }
  }
}

export const freeEmailNotifier = new FreeEmailNotifier()
