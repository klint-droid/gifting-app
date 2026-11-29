import * as THREE from 'three'
import { GiftUnlockPolicy, WorldCatalog } from '../domain/catalog'
import type { GiftItem } from '../domain/models'
import { ClayMaterialFactory } from './materials'

interface GiftStyleContext {
  group: THREE.Group
  wrapMat: THREE.Material
  goldMat: THREE.Material
  whiteMat: THREE.Material
  colorHex: string
}

type GiftShapeStrategy = (ctx: GiftStyleContext) => void

function addInfinityBow(group: THREE.Group, topY: number, size: number, ribbonMat: THREE.Material): void {
  ;[-1, 1].forEach((side) => {
    const loop = new THREE.Mesh(new THREE.TorusGeometry(size * 0.22, size * 0.048, 12, 22), ribbonMat)
    loop.rotation.x = Math.PI / 2
    loop.rotation.z = side * 0.35
    loop.position.set(side * size * 0.17, topY + 0.025, 0)
    group.add(loop)
  })
  const knot = new THREE.Mesh(new THREE.SphereGeometry(size * 0.065, 12, 12), ribbonMat)
  knot.position.set(0, topY + 0.025, 0)
  group.add(knot)
}

const GIFT_SHAPES: Record<string, GiftShapeStrategy> = {
  candy_box: ({ group, wrapMat, goldMat, whiteMat }) => {
    const cyl = new THREE.Mesh(new THREE.CylinderGeometry(0.27, 0.26, 0.4, 24), wrapMat)
    cyl.position.y = 0.2
    cyl.castShadow = true
    group.add(cyl)
    const lid = new THREE.Mesh(new THREE.CylinderGeometry(0.285, 0.285, 0.08, 24), whiteMat)
    lid.position.y = 0.4
    group.add(lid)
    addInfinityBow(group, 0.44, 0.5, goldMat)
  },
  snow_globe: ({ group }) => {
    const base = new THREE.Mesh(
      new THREE.CylinderGeometry(0.24, 0.28, 0.14, 22),
      ClayMaterialFactory.create('#6D4C3D', { roughness: 0.55 }),
    )
    base.position.y = 0.07
    base.castShadow = true
    group.add(base)
    const miniPine = new THREE.Mesh(
      new THREE.ConeGeometry(0.11, 0.24, 16),
      ClayMaterialFactory.create('#16A34A', { roughness: 0.5 }),
    )
    miniPine.position.y = 0.26
    group.add(miniPine)
    const dome = new THREE.Mesh(
      new THREE.SphereGeometry(0.25, 24, 20),
      ClayMaterialFactory.create('#BAE6FD', { roughness: 0.08, metalness: 0.1, transparent: true, opacity: 0.48 }),
    )
    dome.position.y = 0.32
    group.add(dome)
  },
  teddy_bear: ({ group, colorHex }) => {
    const bearMat = ClayMaterialFactory.create(colorHex, { roughness: 0.65 })
    const bBody = new THREE.Mesh(new THREE.SphereGeometry(0.2, 20, 18), bearMat)
    bBody.position.y = 0.2
    bBody.castShadow = true
    group.add(bBody)
    const bHead = new THREE.Mesh(new THREE.SphereGeometry(0.16, 20, 18), bearMat)
    bHead.position.y = 0.45
    group.add(bHead)
    ;[-0.12, 0.12].forEach((ex) => {
      const ear = new THREE.Mesh(new THREE.SphereGeometry(0.06, 12, 12), bearMat)
      ear.position.set(ex, 0.58, 0)
      group.add(ear)
    })
  },
  present_tall: ({ group, wrapMat, goldMat }) => {
    const b1 = new THREE.Mesh(new THREE.BoxGeometry(0.5, 0.36, 0.5), wrapMat)
    b1.position.y = 0.18
    b1.castShadow = true
    group.add(b1)
    const b2 = new THREE.Mesh(
      new THREE.BoxGeometry(0.36, 0.28, 0.36),
      ClayMaterialFactory.create('#DC2626', { roughness: 0.4 }),
    )
    b2.position.y = 0.5
    b2.rotation.y = 0.32
    b2.castShadow = true
    group.add(b2)
    addInfinityBow(group, 0.64, 0.42, goldMat)
  },
  lantern_gift: ({ group, wrapMat }) => {
    const core = new THREE.Mesh(
      new THREE.CylinderGeometry(0.14, 0.14, 0.32, 16),
      ClayMaterialFactory.create('#FEF08A', { emissive: '#F59E0B', emissiveIntensity: 0.9, roughness: 0.2 }),
    )
    core.position.y = 0.24
    group.add(core)
    const cap = new THREE.Mesh(new THREE.ConeGeometry(0.24, 0.16, 6), wrapMat)
    cap.position.y = 0.46
    group.add(cap)
  },
  golden_star_box: ({ group, wrapMat, goldMat }) => {
    const chest = new THREE.Mesh(new THREE.BoxGeometry(0.54, 0.4, 0.48), wrapMat)
    chest.position.y = 0.2
    chest.castShadow = true
    group.add(chest)
    const r1 = new THREE.Mesh(new THREE.BoxGeometry(0.56, 0.42, 0.09), goldMat)
    r1.position.y = 0.2
    group.add(r1)
    const r2 = new THREE.Mesh(new THREE.BoxGeometry(0.09, 0.42, 0.5), goldMat)
    r2.position.y = 0.2
    group.add(r2)
    const star = new THREE.Mesh(
      ClayMaterialFactory.makeStarGeometry(0.15, 0.068, 0.05),
      ClayMaterialFactory.create('#FACC15', { emissive: '#F59E0B', emissiveIntensity: 0.45, roughness: 0.2 }),
    )
    star.position.y = 0.55
    group.add(star)
  },
}

const SCENIC_SLOTS: readonly { x: number; y: number; z: number; r: number }[] = [
  { x: -1.58, y: 0.05, z: 1.42, r: 0.22 },
  { x: 1.52, y: 0.05, z: 1.38, r: -0.28 },
  { x: -2.02, y: 0.05, z: 0.92, r: 0.45 },
  { x: 2.02, y: 0.05, z: 0.9, r: -0.48 },
  { x: 0.92, y: 0.1, z: 1.15, r: 0.15 },
  { x: -1.08, y: 0.1, z: 0.92, r: -0.22 },
]

const GIFT_LABEL_HEIGHT: Record<string, number> = {
  present_tall: 0.9,
  teddy_bear: 0.82,
  golden_star_box: 0.8,
  snow_globe: 0.78,
  candy_box: 0.72,
  lantern_gift: 0.74,
}

export class GiftMeshBuilder {
  private readonly ownedTextures: THREE.Texture[] = []
  private readonly ownedMaterials: THREE.Material[] = []

  disposeLabels(): void {
    this.ownedTextures.forEach((tex) => tex.dispose())
    this.ownedMaterials.forEach((mat) => mat.dispose())
    this.ownedTextures.length = 0
    this.ownedMaterials.length = 0
  }

  populateGroup(
    target: THREE.Group,
    gifts: readonly GiftItem[],
    giftUnlockAt?: string | null,
  ): THREE.Group[] {
    this.disposeLabels()
    target.clear()
    const meshes: THREE.Group[] = []
    const visible = gifts.filter((g) => !g.isArchived)
    const isLocked = GiftUnlockPolicy.isLocked(giftUnlockAt)

    visible.forEach((gift, idx) => {
      const mesh = this.buildSingleGift(gift, isLocked, giftUnlockAt)
      if (idx < SCENIC_SLOTS.length) {
        const sl = SCENIC_SLOTS[idx]
        mesh.position.set(sl.x, sl.y, sl.z)
        mesh.rotation.y = sl.r
      } else {
        mesh.position.set(gift.position.x, Math.max(0.05, gift.position.y * 0.65), gift.position.z)
        mesh.rotation.y = gift.position.rotationY || 0
      }
      mesh.scale.setScalar(gift.position.scale || 1)
      mesh.userData.baseY = mesh.position.y
      mesh.userData.phase = idx * 0.85
      target.add(mesh)
      meshes.push(mesh)
    })

    return meshes
  }

  private buildSingleGift(
    gift: GiftItem,
    isLocked: boolean,
    giftUnlockAt?: string | null,
  ): THREE.Group {
    const group = new THREE.Group()
    const colorHex = gift.accentColorHex || '#DC2626'
    const wrapMat = ClayMaterialFactory.create(colorHex, { roughness: 0.4, metalness: 0.06 })
    const goldMat = ClayMaterialFactory.create('#FACC15', { roughness: 0.25, metalness: 0.42 })
    const whiteMat = ClayMaterialFactory.create('#FFFFFF', { roughness: 0.35 })

    const strategy = GIFT_SHAPES[gift.giftType]
    if (strategy) {
      strategy({ group, wrapMat, goldMat, whiteMat, colorHex })
    } else {
      this.buildClassicBox(group, wrapMat, colorHex.toUpperCase() === '#EAB308' ? whiteMat : goldMat)
    }

    if (!gift.isOpened || isLocked) {
      const halo = new THREE.Mesh(
        new THREE.RingGeometry(0.3, 0.39, 28),
        new THREE.MeshBasicMaterial({
          color: 0xfbbf24,
          side: THREE.DoubleSide,
          transparent: true,
          opacity: 0.58,
        }),
      )
      halo.rotation.x = -Math.PI / 2
      halo.position.y = 0.02
      group.add(halo)
      group.userData.halo = halo
    }

    const labelSprite = this.buildTopLabelSprite(gift, isLocked, giftUnlockAt)
    if (labelSprite) {
      labelSprite.position.set(0, GIFT_LABEL_HEIGHT[gift.giftType] ?? 0.72, 0)
      group.add(labelSprite)
    }

    group.userData.gift = gift
    return group
  }

  private buildTopLabelSprite(
    gift: GiftItem,
    isLocked: boolean,
    giftUnlockAt?: string | null,
  ): THREE.Sprite | null {
    const canvas = document.createElement('canvas')
    canvas.width = 420
    canvas.height = 116
    const ctx = canvas.getContext('2d')
    if (!ctx) return null

    const giftMeta = WorldCatalog.giftById(gift.giftType)
    const sender = gift.isAnonymous ? 'Secret Santa' : gift.senderName.trim() || 'Friend'
    const topLine = `From ${sender.length > 15 ? `${sender.slice(0, 14)}…` : sender}`
    const bottomLine = isLocked ? `🔒 Unlocks ${GiftUnlockPolicy.formatShortDate(giftUnlockAt)}` : giftMeta.name

    ctx.save()
    ctx.shadowColor = 'rgba(10, 25, 47, 0.24)'
    ctx.shadowBlur = 14
    ctx.shadowOffsetY = 5
    this.drawRoundedRect(ctx, 14, 10, 392, 86, 26)
    ctx.fillStyle = 'rgba(248, 251, 253, 0.96)'
    ctx.fill()
    ctx.restore()

    ctx.strokeStyle = 'rgba(255, 255, 255, 0.95)'
    ctx.lineWidth = 2
    this.drawRoundedRect(ctx, 14, 10, 392, 86, 26)
    ctx.stroke()

    this.drawRoundedRect(ctx, 27, 21, 64, 64, 18)
    ctx.fillStyle = gift.accentColorHex || '#16A34A'
    ctx.fill()

    ctx.textAlign = 'center'
    ctx.textBaseline = 'middle'
    ctx.font = '32px "Segoe UI Emoji", "Apple Color Emoji", sans-serif'
    ctx.fillText(isLocked ? '🔒' : giftMeta.emoji, 59, 54)

    ctx.textAlign = 'left'
    ctx.textBaseline = 'alphabetic'
    ctx.fillStyle = '#64748B'
    ctx.font = '600 20px "Segoe UI", system-ui, sans-serif'
    ctx.fillText(topLine, 106, 47)

    ctx.fillStyle = '#17394C'
    ctx.font = '800 24px "Segoe UI", system-ui, sans-serif'
    ctx.fillText(bottomLine, 106, 76)

    const texture = new THREE.CanvasTexture(canvas)
    texture.colorSpace = THREE.SRGBColorSpace
    texture.needsUpdate = true
    const material = new THREE.SpriteMaterial({
      map: texture,
      transparent: true,
      depthWrite: false,
      depthTest: false,
    })
    this.ownedTextures.push(texture)
    this.ownedMaterials.push(material)

    const sprite = new THREE.Sprite(material)
    sprite.center.set(0.5, 0)
    sprite.scale.set(0.95, 0.262, 1)
    sprite.renderOrder = 12
    return sprite
  }

  private drawRoundedRect(
    ctx: CanvasRenderingContext2D,
    x: number,
    y: number,
    w: number,
    h: number,
    r: number,
  ): void {
    ctx.beginPath()
    ctx.moveTo(x + r, y)
    ctx.lineTo(x + w - r, y)
    ctx.quadraticCurveTo(x + w, y, x + w, y + r)
    ctx.lineTo(x + w, y + h - r)
    ctx.quadraticCurveTo(x + w, y + h, x + w - r, y + h)
    ctx.lineTo(x + r, y + h)
    ctx.quadraticCurveTo(x, y + h, x, y + h - r)
    ctx.lineTo(x, y + r)
    ctx.quadraticCurveTo(x, y, x + r, y)
    ctx.closePath()
  }

  private buildClassicBox(group: THREE.Group, wrapMat: THREE.Material, ribMat: THREE.Material): void {
    const box = new THREE.Mesh(new THREE.BoxGeometry(0.52, 0.4, 0.52), wrapMat)
    box.position.y = 0.2
    box.castShadow = true
    box.receiveShadow = true
    group.add(box)

    const lid = new THREE.Mesh(new THREE.BoxGeometry(0.56, 0.1, 0.56), wrapMat)
    lid.position.y = 0.41
    lid.castShadow = true
    group.add(lid)

    const r1 = new THREE.Mesh(new THREE.BoxGeometry(0.575, 0.47, 0.085), ribMat)
    r1.position.y = 0.235
    group.add(r1)

    const r2 = new THREE.Mesh(new THREE.BoxGeometry(0.085, 0.47, 0.575), ribMat)
    r2.position.y = 0.235
    group.add(r2)

    addInfinityBow(group, 0.46, 0.54, ribMat)
  }
}
