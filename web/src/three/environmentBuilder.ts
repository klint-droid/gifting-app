import * as THREE from 'three'
import type { EnvironmentPreset, EnvironmentSettings } from '../domain/models'
import { ClayMaterialFactory } from './materials'

export interface BuiltEnvironment {
  treeStars: THREE.Mesh[]
  ridgeSnowman: THREE.Group | null
}

const TREE_SLOTS: readonly { x: number; z: number; s: number }[] = [
  { x: -2.55, z: 0.32, s: 1.02 },
  { x: 2.38, z: 0.25, s: 0.98 },
  { x: -2.15, z: -1.55, s: 0.88 },
  { x: 2.05, z: -1.48, s: 0.9 },
  { x: 0.15, z: -2.35, s: 1.08 },
  { x: -3.05, z: -0.75, s: 0.78 },
  { x: 2.98, z: -0.68, s: 0.8 },
  { x: -1.15, z: -2.25, s: 0.84 },
  { x: 1.22, z: -2.2, s: 0.85 },
]

export class EnvironmentBuilder {
  buildInto(
    target: THREE.Group,
    settings: EnvironmentSettings,
    preset: EnvironmentPreset,
    giftCount: number,
  ): BuiltEnvironment {
    target.clear()
    const treeStars: THREE.Mesh[] = []

    const isGreenBase = preset.snowTintHex === '#2F5E24'
    const baseMat = ClayMaterialFactory.create(preset.snowTintHex, { roughness: 0.48 })
    const rimMat = ClayMaterialFactory.create(isGreenBase ? '#244A1B' : '#DCEBF2', { roughness: 0.58 })

    const pedestalBase = new THREE.Mesh(new THREE.CylinderGeometry(4.25, 4.05, 0.42, 48), rimMat)
    pedestalBase.position.y = -0.26
    pedestalBase.receiveShadow = true
    target.add(pedestalBase)

    const topDisc = new THREE.Mesh(new THREE.CylinderGeometry(4.18, 4.22, 0.18, 48), baseMat)
    topDisc.position.y = -0.04
    topDisc.receiveShadow = true
    target.add(topDisc)

    if (!isGreenBase) {
      target.add(this.buildSnowMountainPeak(baseMat, giftCount))
    } else {
      const heroTree = this.buildDecoratedTree(preset.pineTintHex, preset.glowColorHex, 1.48)
      heroTree.position.set(-1.18, 0.04, -0.55)
      target.add(heroTree)
      if (heroTree.userData.star) treeStars.push(heroTree.userData.star as THREE.Mesh)
    }

    let ridgeSnowman: THREE.Group | null = null
    if (settings.santaHostEnabled !== false) {
      ridgeSnowman = this.buildRidgeSnowman()
      ridgeSnowman.position.set(1.38, isGreenBase ? 0.04 : 0.35, -0.55)
      ridgeSnowman.rotation.y = -0.25
      ridgeSnowman.scale.setScalar(0.88)
      target.add(ridgeSnowman)
    }

    if (settings.showCabin !== false) {
      const cabin = this.buildCozyCabin()
      cabin.position.set(-2.05, 0.04, -0.92)
      cabin.rotation.y = 0.34
      cabin.scale.setScalar(0.92)
      target.add(cabin)
    }

    const treeCount = Math.max(2, Math.min(9, settings.treeDensity ?? 5))
    for (let i = 0; i < treeCount && i < TREE_SLOTS.length; i += 1) {
      const tp = TREE_SLOTS[i]
      const tree = this.buildDecoratedTree(preset.pineTintHex, preset.glowColorHex, tp.s)
      tree.position.set(tp.x, 0.02, tp.z)
      tree.rotation.y = i * 0.9
      target.add(tree)
      if (tree.userData.star) treeStars.push(tree.userData.star as THREE.Mesh)
    }

    return { treeStars, ridgeSnowman }
  }

  private buildSnowMountainPeak(baseMat: THREE.Material, giftCount: number): THREE.Group {
    const giftBoost = Math.min(0.45, giftCount * 0.025)
    const mtnGroup = new THREE.Group()
    mtnGroup.position.set(-0.15, 0, -0.35)

    const slopeLower = new THREE.Mesh(new THREE.ConeGeometry(2.05, 1.45 + giftBoost, 36), baseMat)
    slopeLower.position.y = (1.45 + giftBoost) * 0.46
    slopeLower.castShadow = true
    slopeLower.receiveShadow = true
    mtnGroup.add(slopeLower)

    const slopeUpper = new THREE.Mesh(new THREE.ConeGeometry(1.18, 1.35 + giftBoost, 32), baseMat)
    slopeUpper.position.y = 0.96 + giftBoost * 0.8
    slopeUpper.castShadow = true
    slopeUpper.receiveShadow = true
    mtnGroup.add(slopeUpper)

    const summitCap = new THREE.Mesh(
      new THREE.SphereGeometry(0.46, 28, 22),
      ClayMaterialFactory.create('#FFFFFF', { roughness: 0.4 }),
    )
    summitCap.scale.set(1.18, 0.68, 1.12)
    summitCap.position.y = 1.56 + giftBoost * 1.15
    summitCap.castShadow = true
    mtnGroup.add(summitCap)
    return mtnGroup
  }

  private buildDecoratedTree(pineHex: string, glowHex: string, scale: number): THREE.Group {
    const tree = new THREE.Group()
    const trunk = new THREE.Mesh(
      new THREE.CylinderGeometry(0.14, 0.2, 0.48, 16),
      ClayMaterialFactory.create('#6D4C3D', { roughness: 0.78 }),
    )
    trunk.position.y = 0.24
    trunk.castShadow = true
    tree.add(trunk)

    const foliageMat = ClayMaterialFactory.create(pineHex, { roughness: 0.52 })
    const tiers = [
      { r: 0.84, h: 0.9, y: 0.74 },
      { r: 0.66, h: 0.82, y: 1.28 },
      { r: 0.46, h: 0.72, y: 1.78 },
    ]
    tiers.forEach((t) => {
      const cone = new THREE.Mesh(new THREE.ConeGeometry(t.r, t.h, 30), foliageMat)
      cone.position.y = t.y
      cone.castShadow = true
      cone.receiveShadow = true
      tree.add(cone)
    })

    const curvePts: THREE.Vector3[] = []
    for (let i = 0; i <= 48; i += 1) {
      const u = i / 48
      const ang = u * Math.PI * 2 * 3.2
      const rad = (1 - u * 0.76) * 0.78 + 0.06
      curvePts.push(new THREE.Vector3(Math.cos(ang) * rad, 0.42 + u * 1.48, Math.sin(ang) * rad))
    }
    const garland = new THREE.Mesh(
      new THREE.TubeGeometry(new THREE.CatmullRomCurve3(curvePts), 44, 0.025, 8, false),
      ClayMaterialFactory.create('#FACC15', {
        roughness: 0.26,
        metalness: 0.35,
        emissive: '#F59E0B',
        emissiveIntensity: 0.25,
      }),
    )
    tree.add(garland)

    const ornColors = ['#EF4444', '#FBBF24', '#38BDF8', '#EC4899', '#F97316']
    const ornGeo = new THREE.SphereGeometry(0.072, 16, 14)
    for (let i = 0; i < 12; i += 1) {
      const u = (i + 0.5) / 12.5
      const ang = i * 2.15
      const rad = (1 - u * 0.72) * 0.76 + 0.05
      const color = ornColors[i % ornColors.length]
      const orn = new THREE.Mesh(
        ornGeo,
        ClayMaterialFactory.create(color, {
          roughness: 0.22,
          metalness: 0.25,
          emissive: color,
          emissiveIntensity: 0.14,
        }),
      )
      orn.position.set(Math.cos(ang) * rad, 0.46 + u * 1.38, Math.sin(ang) * rad)
      tree.add(orn)
    }

    const caneRedMat = ClayMaterialFactory.create('#EF4444', { roughness: 0.32 })
    const caneWhiteMat = ClayMaterialFactory.create('#FFFFFF', { roughness: 0.32 })
    for (let c = 0; c < 4; c += 1) {
      const caneGroup = new THREE.Group()
      caneGroup.add(new THREE.Mesh(new THREE.CylinderGeometry(0.022, 0.022, 0.22, 10), caneWhiteMat))
      for (let s = -1; s <= 1; s += 1) {
        const stripe = new THREE.Mesh(new THREE.CylinderGeometry(0.024, 0.024, 0.038, 10), caneRedMat)
        stripe.position.y = s * 0.062
        caneGroup.add(stripe)
      }
      const hook = new THREE.Mesh(new THREE.TorusGeometry(0.042, 0.022, 8, 14, Math.PI), caneRedMat)
      hook.position.set(0.042, 0.11, 0)
      caneGroup.add(hook)

      const u = 0.22 + c * 0.18
      const ang = c * 1.65 + 0.5
      const rad = (1 - u * 0.72) * 0.76 + 0.06
      caneGroup.position.set(Math.cos(ang) * rad, 0.48 + u * 1.3, Math.sin(ang) * rad)
      caneGroup.rotation.y = -ang
      caneGroup.rotation.z = 0.15
      tree.add(caneGroup)
    }

    const star = new THREE.Mesh(
      ClayMaterialFactory.makeStarGeometry(0.22, 0.1, 0.075),
      ClayMaterialFactory.create(glowHex, {
        roughness: 0.24,
        metalness: 0.35,
        emissive: glowHex,
        emissiveIntensity: 0.45,
      }),
    )
    star.position.y = 2.26
    tree.add(star)
    tree.userData.star = star

    tree.scale.setScalar(scale)
    return tree
  }

  private buildCozyCabin(): THREE.Group {
    const cabin = new THREE.Group()
    const walls = new THREE.Mesh(
      new THREE.BoxGeometry(1.08, 0.82, 0.96),
      ClayMaterialFactory.create('#8C6D53', { roughness: 0.68 }),
    )
    walls.position.y = 0.41
    walls.castShadow = true
    walls.receiveShadow = true
    cabin.add(walls)

    const roof = new THREE.Mesh(
      new THREE.ConeGeometry(0.92, 0.68, 4),
      ClayMaterialFactory.create('#FFFFFF', { roughness: 0.45 }),
    )
    roof.position.y = 1.12
    roof.rotation.y = Math.PI / 4
    roof.castShadow = true
    cabin.add(roof)

    const winMat = ClayMaterialFactory.create('#FEF3C7', {
      roughness: 0.2,
      emissive: '#FDE68A',
      emissiveIntensity: 0.85,
    })
    ;[-0.24, 0.24].forEach((wx) => {
      const win = new THREE.Mesh(new THREE.BoxGeometry(0.24, 0.24, 0.05), winMat)
      win.position.set(wx, 0.44, 0.48)
      cabin.add(win)
    })

    const chim = new THREE.Mesh(
      new THREE.BoxGeometry(0.18, 0.38, 0.18),
      ClayMaterialFactory.create('#7C5844', { roughness: 0.72 }),
    )
    chim.position.set(0.28, 1.24, -0.16)
    cabin.add(chim)
    return cabin
  }

  private buildRidgeSnowman(): THREE.Group {
    const sm = new THREE.Group()
    const snowMat = ClayMaterialFactory.create('#FFFFFF', { roughness: 0.42 })
    const coalMat = ClayMaterialFactory.create('#1E293B', { roughness: 0.22 })
    const cheekMat = ClayMaterialFactory.create('#FDA4AF', { roughness: 0.55 })
    const scarfMat = ClayMaterialFactory.create('#DC2626', { roughness: 0.48 })

    const b1 = new THREE.Mesh(new THREE.SphereGeometry(0.52, 28, 22), snowMat)
    b1.position.y = 0.44
    b1.scale.set(1.06, 0.92, 1.06)
    b1.castShadow = true
    sm.add(b1)

    const b2 = new THREE.Mesh(new THREE.SphereGeometry(0.4, 28, 22), snowMat)
    b2.position.y = 1.08
    b2.castShadow = true
    sm.add(b2)

    const head = new THREE.Mesh(new THREE.SphereGeometry(0.34, 28, 22), snowMat)
    head.position.y = 1.66
    head.castShadow = true
    sm.add(head)

    ;[-0.11, 0.11].forEach((ex) => {
      const eye = new THREE.Mesh(new THREE.SphereGeometry(0.042, 14, 12), coalMat)
      eye.position.set(ex, 1.71, 0.31)
      sm.add(eye)
    })
    ;[-0.2, 0.2].forEach((cx) => {
      const ch = new THREE.Mesh(new THREE.SphereGeometry(0.06, 12, 10), cheekMat)
      ch.scale.set(1.15, 0.8, 0.5)
      ch.position.set(cx, 1.62, 0.29)
      sm.add(ch)
    })

    const nose = new THREE.Mesh(
      new THREE.ConeGeometry(0.052, 0.22, 14),
      ClayMaterialFactory.create('#F97316', { roughness: 0.4 }),
    )
    nose.rotation.x = Math.PI / 2
    nose.position.set(0, 1.65, 0.4)
    sm.add(nose)

    const scarfRing = new THREE.Mesh(new THREE.TorusGeometry(0.32, 0.08, 14, 24), scarfMat)
    scarfRing.rotation.x = Math.PI / 2
    scarfRing.position.y = 1.36
    sm.add(scarfRing)

    const brim = new THREE.Mesh(new THREE.TorusGeometry(0.3, 0.065, 12, 24), snowMat)
    brim.rotation.x = Math.PI / 2
    brim.position.y = 1.92
    sm.add(brim)

    const hatCone = new THREE.Mesh(new THREE.ConeGeometry(0.29, 0.5, 20), scarfMat)
    hatCone.position.y = 2.18
    sm.add(hatCone)

    const pom = new THREE.Mesh(new THREE.SphereGeometry(0.07, 12, 12), snowMat)
    pom.position.y = 2.45
    sm.add(pom)

    const twigMat = ClayMaterialFactory.create('#5C3A21', { roughness: 0.8 })
    const armR = new THREE.Group()
    armR.position.set(0.38, 1.18, 0)
    const stickR = new THREE.Mesh(new THREE.CylinderGeometry(0.024, 0.03, 0.56, 10), twigMat)
    stickR.position.set(0.24, 0.14, 0)
    stickR.rotation.z = -1.05
    armR.add(stickR)
    sm.add(armR)

    const armL = new THREE.Group()
    armL.position.set(-0.38, 1.18, 0)
    const stickL = new THREE.Mesh(new THREE.CylinderGeometry(0.024, 0.03, 0.56, 10), twigMat)
    stickL.position.set(-0.24, 0.14, 0)
    stickL.rotation.z = 1.05
    armL.add(stickL)
    sm.add(armL)

    sm.userData.armR = armR
    return sm
  }
}
