/**
 * Gift Mountain — 100% Free Gift Email Notifier (Google Apps Script)
 * Works on Firebase Spark (Free) Plan — no credit card or Blaze billing needed.
 *
 * Setup (takes ~2 minutes):
 * 1. Go to https://script.google.com -> "New project"
 * 2. Paste this entire file and save.
 * 3. Click "Deploy" -> "New deployment" -> Type: "Web app"
 *    - Execute as: "Me"
 *    - Who has access: "Anyone"
 * 4. Copy the Web App URL and put it in web/.env.local as:
 *    VITE_GIFT_NOTIFY_WEBHOOK_URL=https://script.google.com/macros/s/YOUR_ID/exec
 */

function doPost(e) {
  try {
    var raw = e && e.postData && e.postData.contents ? e.postData.contents : '{}';
    var data = JSON.parse(raw);
    var props = PropertiesService.getScriptProperties();

    if (data.action === 'registerOwner') {
      if (!data.mountainId || !data.email) {
        return jsonResponse({ ok: false, error: 'Missing mountainId or email' });
      }
      props.setProperty(
        'owner_' + String(data.mountainId),
        JSON.stringify({
          email: String(data.email).trim(),
          enabled: data.enabled !== false,
          ownerName: String(data.ownerName || 'Explorer').slice(0, 80),
        }),
      );
      return jsonResponse({ ok: true, registered: true });
    }

    if (data.action === 'notifyGift') {
      if (!data.mountainId) {
        return jsonResponse({ ok: false, error: 'Missing mountainId' });
      }
      var storedRaw = props.getProperty('owner_' + String(data.mountainId));
      if (!storedRaw) {
        return jsonResponse({ ok: false, error: 'Owner not subscribed' });
      }
      var owner = JSON.parse(storedRaw);
      if (!owner.enabled || !owner.email) {
        return jsonResponse({ ok: true, skipped: true });
      }

      var sender = escapeHtml(String(data.senderName || 'Friend'));
      var giftName = escapeHtml(String(data.giftName || '3D Christmas Gift'));
      var mountainTitle = escapeHtml(String(data.mountainTitle || 'Gift Mountain'));
      var mountainUrl = escapeHtml(String(data.mountainUrl || 'https://gifting-app-a790f.web.app'));
      var sealedUntil = data.sealedUntil ? escapeHtml(String(data.sealedUntil)) : '';
      var preview = escapeHtml(String(data.messagePreview || 'Warm holiday wishes!'));

      var messageSection = sealedUntil
        ? '<p style="margin:0;">This gift is sealed until <strong>' + sealedUntil + '</strong>.</p>'
        : '<p style="margin:0;">&ldquo;' + preview + '&rdquo;</p>';

      var htmlBody =
        '<div style="font-family:Segoe UI,Arial,sans-serif;background:#eef6fa;padding:28px 16px;">' +
        '<div style="max-width:520px;margin:0 auto;background:#ffffff;border-radius:20px;overflow:hidden;border:1px solid #d7e6ec;">' +
        '<div style="background:linear-gradient(135deg,#b91c1c,#dc2626);padding:22px 24px;color:#ffffff;">' +
        '<div style="font-size:12px;font-weight:700;letter-spacing:1.2px;opacity:.9;">GIFT MOUNTAIN ALERT</div>' +
        '<h1 style="margin:6px 0 0;font-size:22px;font-family:Georgia,serif;">A new 3D gift arrived!</h1>' +
        '</div>' +
        '<div style="padding:24px;color:#17394c;line-height:1.55;font-size:15px;">' +
        '<p style="margin:0 0 12px;"><strong>' + sender + '</strong> placed a <strong>' + giftName + '</strong> on <strong>' + mountainTitle + '</strong>.</p>' +
        '<div style="padding:14px 16px;background:#f7fbfc;border-radius:12px;border:1px dashed #c5dbe2;margin:14px 0 20px;">' +
        messageSection +
        '</div>' +
        '<a href="' + mountainUrl + '" style="display:inline-block;padding:12px 20px;background:#e1534d;color:#ffffff;text-decoration:none;border-radius:12px;font-weight:700;">Open My Gift Mountain</a>' +
        '</div></div></div>';

      MailApp.sendEmail({
        to: owner.email,
        subject: '🎄 ' + String(data.senderName || 'Someone') + ' left a ' + String(data.giftName || '3D gift') + ' on your Gift Mountain!',
        body:
          String(data.senderName || 'Someone') +
          ' sent you a ' +
          String(data.giftName || '3D gift') +
          ' on ' +
          String(data.mountainTitle || 'Gift Mountain') +
          '. Open it here: ' +
          String(data.mountainUrl || ''),
        htmlBody: htmlBody,
      });

      return jsonResponse({ ok: true, sent: true });
    }

    return jsonResponse({ ok: false, error: 'Unknown action' });
  } catch (err) {
    return jsonResponse({ ok: false, error: String(err) });
  }
}

function escapeHtml(text) {
  return String(text)
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#39;');
}

function jsonResponse(obj) {
  return ContentService.createTextOutput(JSON.stringify(obj)).setMimeType(ContentService.MimeType.JSON);
}
