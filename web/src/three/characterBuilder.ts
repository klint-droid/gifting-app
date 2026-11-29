import * as THREE from 'three'
import type { CharacterCustomization } from '../domain/models'
import { ClayMaterialFactory } from './materials'

export interface HeroRig {
  mover: THREE.Group
  torsoGroup: THREE.Group
  headGroup: THREE.Group
  armL: THREE.Group
  armR: THREE.Group
  legL: THREE.Mesh
  legR: THREE.Mesh
  eyeL: THREE.Mesh
  eyeR: THREE.Mesh
}

type OutfitAttacher = (torsoGroup: THREE.Group, whiteMat: THREE.Material) => void
type AccessoryAttacher = (
  headGroup: THREE.Group,
  torsoGroup: THREE.Group,
  hatYOffset: number,
  charId: string,
  whiteMat: THREE.Material,
) => void

const OUTFIT_BUILDERS: Record<string, OutfitAttacher> = {
  outfit_scarf: (torso) => {
    const scMat = ClayMaterialFactory.create('#E11D48', { roughness: 0.48 })
    const ring = new THREE.Mesh(new THREE.TorusGeometry(0.25, 0.065, 14, 26), scMat)
    ring.rotation.x = Math.PI / 2
    ring.position.y = 0.66
    torso.add(ring)
    const tail = new THREE.Mesh(new THREE.BoxGeometry(0.1, 0.28, 0.05), scMat)
    tail.position.set(0.12, 0.52, 0.28)
    tail.rotation.z = -0.15
    torso.add(tail)
  },
  outfit_sweater: (torso, whiteMat) => {
    const sw = new THREE.Mesh(
      new THREE.CylinderGeometry(0.34, 0.37, 0.32, 24),
      ClayMaterialFactory.create('#DC2626', { roughness: 0.62 }),
    )
    sw.position.y = 0.46
    torso.add(sw)
    const stripe = new THREE.Mesh(new THREE.TorusGeometry(0.355, 0.025, 10, 26), whiteMat)
    stripe.rotation.x = Math.PI / 2
    stripe.position.y = 0.48
    torso.add(stripe)
  },
  outfit_puffer: (torso) => {
    const pfMat = ClayMaterialFactory.create('#0284C7', { roughness: 0.35, metalness: 0.1 })
    ;[0.52, 0.39].forEach((py) => {
      const ring = new THREE.Mesh(new THREE.TorusGeometry(0.32, 0.072, 14, 26), pfMat)
      ring.rotation.x = Math.PI / 2
      ring.position.y = py
      torso.add(ring)
    })
  },
  outfit_santa_coat: (torso, whiteMat) => {
    const trim = new THREE.Mesh(new THREE.BoxGeometry(0.08, 0.38, 0.06), whiteMat)
    trim.position.set(0, 0.44, 0.35)
    torso.add(trim)
  },
  outfit_elf_tunic: (torso) => {
    const collar = new THREE.Mesh(
      new THREE.TorusGeometry(0.25, 0.048, 12, 24),
      ClayMaterialFactory.create('#16A34A', { roughness: 0.5 }),
    )
    collar.rotation.x = Math.PI / 2
    collar.position.y = 0.65
    torso.add(collar)
  },
}

const ACCESSORY_BUILDERS: Record<string, AccessoryAttacher> = {
  acc_beanie: (head, _torso, hatY) => {
    const beanieDome = new THREE.Mesh(
      new THREE.SphereGeometry(0.31, 24, 18, 0, Math.PI * 2, 0, Math.PI * 0.55),
      ClayMaterialFactory.create('#7C3AED', { roughness: 0.68 }),
    )
    beanieDome.position.y = hatY - 0.02
    head.add(beanieDome)

    const cuff = new THREE.Mesh(
      new THREE.TorusGeometry(0.295, 0.062, 14, 28),
      ClayMaterialFactory.create('#FDBA74', { roughness: 0.65 }),
    )
    cuff.rotation.x = Math.PI / 2
    cuff.position.y = hatY
    head.add(cuff)

    const pom = new THREE.Mesh(
      new THREE.SphereGeometry(0.075, 14, 14),
      ClayMaterialFactory.create('#EC4899', { roughness: 0.72 }),
    )
    pom.position.y = hatY + 0.31
    head.add(pom)
  },
  acc_santa_hat: (head, _torso, hatY, _charId, whiteMat) => {
    const brim = new THREE.Mesh(new THREE.TorusGeometry(0.28, 0.06, 14, 26), whiteMat)
    brim.rotation.x = Math.PI / 2
    brim.position.y = hatY
    head.add(brim)
    const cone = new THREE.Mesh(
      new THREE.ConeGeometry(0.27, 0.44, 22),
      ClayMaterialFactory.create('#DC2626', { roughness: 0.48 }),
    )
    cone.position.set(0.03, hatY + 0.22, -0.02)
    cone.rotation.z = -0.18
    head.add(cone)
    const pom = new THREE.Mesh(new THREE.SphereGeometry(0.068, 14, 14), whiteMat)
    pom.position.set(0.09, hatY + 0.43, -0.03)
    head.add(pom)
  },
  acc_elf_hat: (head, _torso, hatY) => {
    const band = new THREE.Mesh(
      new THREE.TorusGeometry(0.28, 0.052, 12, 26),
      ClayMaterialFactory.create('#DC2626', { roughness: 0.5 }),
    )
    band.rotation.x = Math.PI / 2
    band.position.y = hatY
    head.add(band)
    const cone = new THREE.Mesh(
      new THREE.ConeGeometry(0.26, 0.46, 22),
      ClayMaterialFactory.create('#16A34A', { roughness: 0.5 }),
    )
    cone.position.set(-0.03, hatY + 0.23, 0)
    cone.rotation.z = 0.16
    head.add(cone)
    const bell = new THREE.Mesh(
      new THREE.SphereGeometry(0.058, 14, 14),
      ClayMaterialFactory.create('#FACC15', { roughness: 0.2, metalness: 0.6 }),
    )
    bell.position.set(-0.08, hatY + 0.45, 0)
    head.add(bell)
  },
  acc_antlers: (head, _torso, hatY) => {
    const antMat = ClayMaterialFactory.create('#78350F', { roughness: 0.68 })
    ;[-0.17, 0.17].forEach((ax) => {
      const branch = new THREE.Mesh(new THREE.CylinderGeometry(0.024, 0.032, 0.3, 10), antMat)
      branch.position.set(ax, hatY + 0.16, 0)
      branch.rotation.z = ax < 0 ? 0.32 : -0.32
      head.add(branch)
    })
  },
  acc_glasses: (head, _torso, _hatY, charId) => {
    const glMat = ClayMaterialFactory.create('#EAB308', { roughness: 0.2, metalness: 0.75 })
    const gy = charId === 'bean' ? -0.13 : 0.03
    const gz = charId === 'bean' ? 0.35 : 0.305
    ;[-0.105, 0.105].forEach((gx) => {
      const rim = new THREE.Mesh(new THREE.TorusGeometry(0.068, 0.013, 10, 22), glMat)
      rim.position.set(gx, gy, gz)
      head.add(rim)
    })
  },
  acc_star_crown: (head, _torso, hatY) => {
    const crMat = ClayMaterialFactory.create('#FACC15', {
      roughness: 0.22,
      metalness: 0.65,
      emissive: '#F59E0B',
      emissiveIntensity: 0.25,
    })
    const band = new THREE.Mesh(new THREE.TorusGeometry(0.21, 0.025, 10, 24), crMat)
    band.rotation.x = Math.PI / 2
    band.position.y = hatY + 0.06
    head.add(band)
    const st = new THREE.Mesh(ClayMaterialFactory.makeStarGeometry(0.1, 0.045, 0.03), crMat)
    st.position.set(0, hatY + 0.16, 0.16)
    head.add(st)
  },
  acc_backpack: (_head, torso) => {
    const pack = new THREE.Mesh(
      new THREE.BoxGeometry(0.32, 0.34, 0.18),
      ClayMaterialFactory.create('#B91C1C', { roughness: 0.58 }),
    )
    pack.position.set(0, 0.46, -0.3)
    torso.add(pack)
  },
}

export class CharacterBuilder {
  build(cust: CharacterCustomization): { group: THREE.Group; rig: HeroRig } {
    const charId = cust.characterId || 'bean'
    const bodyMat = ClayMaterialFactory.create(cust.bodyColorHex || '#38BDF8', { roughness: 0.44 })
    const whiteMat = ClayMaterialFactory.create('#FFFFFF', { roughness: 0.45 })
    const darkEyeMat = ClayMaterialFactory.create('#1E293B', { roughness: 0.15 })
    const shineMat = ClayMaterialFactory.create('#FFFFFF', {
      roughness: 0.1,
      emissive: '#FFFFFF',
      emissiveIntensity: 0.3,
    })
    const cheekMat = ClayMaterialFactory.create('#FDA4AF', { roughness: 0.55 })
    const skinMat = ClayMaterialFactory.create('#FFE4D6', { roughness: 0.52 })
    const bootMat = ClayMaterialFactory.create('#27272A', { roughness: 0.58 })

    const root = new THREE.Group()
    const mover = new THREE.Group()
    root.add(mover)

    const legL = this.createBoot(bootMat, -0.14)
    const legR = this.createBoot(bootMat, 0.14)
    mover.add(legL, legR)

    const torsoGroup = new THREE.Group()
    const headGroup = new THREE.Group()
    headGroup.position.set(0, 0.86, 0)
    torsoGroup.add(headGroup)
    mover.add(torsoGroup)

    const { eyeL, eyeR } =
      charId === 'bean'
        ? this.buildBeanBody(torsoGroup, headGroup, bodyMat, darkEyeMat)
        : this.buildChibiBody(charId, torsoGroup, headGroup, bodyMat, whiteMat, skinMat, darkEyeMat, shineMat, cheekMat)

    const { armL, armR } = this.buildArms(charId, torsoGroup, bodyMat, whiteMat)

    if (cust.outfitId && OUTFIT_BUILDERS[cust.outfitId]) {
      OUTFIT_BUILDERS[cust.outfitId](torsoGroup, whiteMat)
    }

    const hatYOffset = charId === 'bean' ? -0.02 : 0.22
    for (const accId of cust.accessoryIds ?? []) {
      ACCESSORY_BUILDERS[accId]?.(headGroup, torsoGroup, hatYOffset, charId, whiteMat)
    }

    return {
      group: root,
      rig: { mover, torsoGroup, headGroup, armL, armR, legL, legR, eyeL, eyeR },
    }
  }

  private createBoot(bootMat: THREE.Material, x: number): THREE.Mesh {
    const boot = new THREE.Mesh(new THREE.SphereGeometry(0.115, 18, 16), bootMat)
    boot.scale.set(0.95, 0.68, 1.28)
    boot.position.set(x, 0.08, 0.03)
    boot.castShadow = true
    return boot
  }

  private buildBeanBody(
    torsoGroup: THREE.Group,
    headGroup: THREE.Group,
    bodyMat: THREE.Material,
    darkEyeMat: THREE.Material,
  ): { eyeL: THREE.Mesh; eyeR: THREE.Mesh } {
    const pill = new THREE.Mesh(new THREE.CapsuleGeometry(0.34, 0.36, 20, 32), bodyMat)
    pill.position.y = 0.56
    pill.castShadow = true
    pill.receiveShadow = true
    torsoGroup.add(pill)

    const facePlate = new THREE.Mesh(
      new THREE.SphereGeometry(0.23, 24, 20),
      ClayMaterialFactory.create('#FFE8DC', { roughness: 0.45 }),
    )
    facePlate.scale.set(1.05, 0.88, 0.42)
    facePlate.position.set(0, -0.14, 0.27)
    headGroup.add(facePlate)

    const pillEyeGeo = new THREE.CapsuleGeometry(0.028, 0.055, 8, 12)
    const eyeL = new THREE.Mesh(pillEyeGeo, darkEyeMat)
    eyeL.position.set(-0.075, -0.13, 0.35)
    const eyeR = new THREE.Mesh(pillEyeGeo, darkEyeMat)
    eyeR.position.set(0.075, -0.13, 0.35)
    headGroup.add(eyeL, eyeR)
    return { eyeL, eyeR }
  }

  private buildChibiBody(
    charId: string,
    torsoGroup: THREE.Group,
    headGroup: THREE.Group,
    bodyMat: THREE.Material,
    whiteMat: THREE.Material,
    skinMat: THREE.Material,
    darkEyeMat: THREE.Material,
    shineMat: THREE.Material,
    cheekMat: THREE.Material,
  ): { eyeL: THREE.Mesh; eyeR: THREE.Mesh } {
    const belly = new THREE.Mesh(new THREE.SphereGeometry(0.36, 32, 26), bodyMat)
    belly.position.y = 0.44
    belly.scale.set(1.06, 1.05, 0.98)
    belly.castShadow = true
    belly.receiveShadow = true
    torsoGroup.add(belly)

    this.addChibiTorsoDetails(charId, torsoGroup, whiteMat)

    const headMatUsed = charId === 'santa' || charId === 'elf' ? skinMat : bodyMat
    const headSphere = new THREE.Mesh(new THREE.SphereGeometry(0.32, 32, 26), headMatUsed)
    headSphere.scale.set(1.06, 0.98, 1)
    headSphere.castShadow = true
    headGroup.add(headSphere)

    this.addChibiHeadDetails(charId, headGroup, bodyMat, whiteMat, skinMat)

    const eyeGeo = new THREE.SphereGeometry(0.046, 16, 14)
    const createEye = (x: number) => {
      const eye = new THREE.Mesh(eyeGeo, darkEyeMat)
      eye.scale.set(0.95, 1.18, 0.65)
      eye.position.set(x, 0.03, 0.295)
      const hl = new THREE.Mesh(new THREE.SphereGeometry(0.016, 10, 10), shineMat)
      hl.position.set(0.015, 0.02, 0.035)
      eye.add(hl)
      headGroup.add(eye)
      return eye
    }
    const eyeL = createEye(-0.105)
    const eyeR = createEye(0.105)

    ;[-0.18, 0.18].forEach((cx) => {
      const ch = new THREE.Mesh(new THREE.SphereGeometry(0.052, 14, 12), cheekMat)
      ch.scale.set(1.2, 0.78, 0.45)
      ch.position.set(cx, -0.045, 0.275)
      headGroup.add(ch)
    })

    return { eyeL, eyeR }
  }

  private addChibiTorsoDetails(charId: string, torsoGroup: THREE.Group, whiteMat: THREE.Material): void {
    if (charId === 'santa') {
      const coatTrim = new THREE.Mesh(new THREE.TorusGeometry(0.33, 0.052, 14, 28), whiteMat)
      coatTrim.rotation.x = Math.PI / 2
      coatTrim.position.y = 0.18
      torsoGroup.add(coatTrim)

      const belt = new THREE.Mesh(
        new THREE.TorusGeometry(0.355, 0.036, 12, 28),
        ClayMaterialFactory.create('#4A2C2A', { roughness: 0.5 }),
      )
      belt.rotation.x = Math.PI / 2
      belt.position.y = 0.36
      torsoGroup.add(belt)

      const buckle = new THREE.Mesh(
        new THREE.BoxGeometry(0.13, 0.1, 0.05),
        ClayMaterialFactory.create('#EAB308', { roughness: 0.25, metalness: 0.45 }),
      )
      buckle.position.set(0, 0.36, 0.37)
      torsoGroup.add(buckle)
    } else if (charId === 'penguin' || charId === 'bear' || charId === 'reindeer') {
      const patch = new THREE.Mesh(
        new THREE.SphereGeometry(0.26, 22, 18),
        ClayMaterialFactory.create('#FFFDF9', { roughness: 0.5 }),
      )
      patch.scale.set(0.95, 1.05, 0.55)
      patch.position.set(0, 0.43, 0.24)
      torsoGroup.add(patch)
    } else if (charId === 'gingerbread') {
      ;[0.52, 0.37].forEach((gy, gi) => {
        const gum = new THREE.Mesh(
          new THREE.SphereGeometry(0.048, 14, 12),
          ClayMaterialFactory.create(gi === 0 ? '#EF4444' : '#10B981', { roughness: 0.28 }),
        )
        gum.position.set(0, gy, 0.35)
        torsoGroup.add(gum)
      })
    }
  }

  private addChibiHeadDetails(
    charId: string,
    headGroup: THREE.Group,
    bodyMat: THREE.Material,
    whiteMat: THREE.Material,
    skinMat: THREE.Material,
  ): void {
    if (charId === 'santa') {
      const beard = new THREE.Mesh(new THREE.SphereGeometry(0.26, 24, 20), whiteMat)
      beard.scale.set(1.22, 0.85, 0.82)
      beard.position.set(0, -0.11, 0.16)
      headGroup.add(beard)
      ;[-0.08, 0.08].forEach((mx) => {
        const stache = new THREE.Mesh(new THREE.SphereGeometry(0.085, 16, 14), whiteMat)
        stache.scale.set(1.35, 0.68, 0.75)
        stache.position.set(mx, -0.05, 0.29)
        stache.rotation.z = mx < 0 ? 0.18 : -0.18
        headGroup.add(stache)
      })
    } else if (charId === 'elf') {
      ;[-0.34, 0.34].forEach((ex) => {
        const ear = new THREE.Mesh(new THREE.ConeGeometry(0.075, 0.2, 12), skinMat)
        ear.position.set(ex, 0, 0)
        ear.rotation.z = ex < 0 ? 1.15 : -1.15
        headGroup.add(ear)
      })
    } else if (charId === 'snowman') {
      const carrot = new THREE.Mesh(
        new THREE.ConeGeometry(0.048, 0.18, 14),
        ClayMaterialFactory.create('#F97316', { roughness: 0.4 }),
      )
      carrot.rotation.x = Math.PI / 2
      carrot.position.set(0, -0.02, 0.36)
      headGroup.add(carrot)
    } else if (charId === 'penguin') {
      const beak = new THREE.Mesh(
        new THREE.ConeGeometry(0.065, 0.14, 14),
        ClayMaterialFactory.create('#F59E0B', { roughness: 0.4 }),
      )
      beak.rotation.x = Math.PI / 2
      beak.position.set(0, -0.04, 0.34)
      headGroup.add(beak)
    } else if (charId === 'reindeer') {
      const rNose = new THREE.Mesh(
        new THREE.SphereGeometry(0.058, 16, 14),
        ClayMaterialFactory.create('#EF4444', { emissive: '#EF4444', emissiveIntensity: 0.45, roughness: 0.2 }),
      )
      rNose.position.set(0, -0.03, 0.34)
      headGroup.add(rNose)
      const antMat = ClayMaterialFactory.create('#6D4C3D', { roughness: 0.7 })
      ;[-0.16, 0.16].forEach((ax) => {
        const a1 = new THREE.Mesh(new THREE.CylinderGeometry(0.024, 0.032, 0.26, 10), antMat)
        a1.position.set(ax, 0.34, -0.02)
        a1.rotation.z = ax < 0 ? 0.28 : -0.28
        headGroup.add(a1)
      })
    } else if (charId === 'bear') {
      ;[-0.22, 0.22].forEach((bx) => {
        const ear = new THREE.Mesh(new THREE.SphereGeometry(0.095, 16, 14), bodyMat)
        ear.position.set(bx, 0.26, 0)
        headGroup.add(ear)
      })
      const snout = new THREE.Mesh(
        new THREE.SphereGeometry(0.11, 16, 14),
        ClayMaterialFactory.create('#FFFDF9', { roughness: 0.5 }),
      )
      snout.scale.set(1.15, 0.85, 0.7)
      snout.position.set(0, -0.05, 0.28)
      headGroup.add(snout)
    }
  }

  private buildArms(
    charId: string,
    torsoGroup: THREE.Group,
    bodyMat: THREE.Material,
    whiteMat: THREE.Material,
  ): { armL: THREE.Group; armR: THREE.Group } {
    const armL = new THREE.Group()
    armL.position.set(-0.33, 0.56, 0.02)
    const armMeshL = new THREE.Mesh(new THREE.CapsuleGeometry(0.085, 0.18, 12, 18), bodyMat)
    armMeshL.position.set(-0.06, -0.1, 0.04)
    armMeshL.rotation.z = 0.42
    armMeshL.castShadow = true
    armL.add(armMeshL)
    torsoGroup.add(armL)

    const armR = new THREE.Group()
    armR.position.set(0.33, 0.56, 0.02)
    const armMeshR = new THREE.Mesh(new THREE.CapsuleGeometry(0.085, 0.18, 12, 18), bodyMat)
    armMeshR.position.set(0.06, -0.1, 0.04)
    armMeshR.rotation.z = -0.42
    armMeshR.castShadow = true
    armR.add(armMeshR)

    if (charId === 'bean') {
      const stick = new THREE.Mesh(new THREE.CylinderGeometry(0.015, 0.015, 0.36, 8), whiteMat)
      stick.position.set(0.14, 0.02, 0.18)
      stick.rotation.z = -0.25
      armR.add(stick)
      const lolli = new THREE.Mesh(
        new THREE.CylinderGeometry(0.1, 0.1, 0.04, 20),
        ClayMaterialFactory.create('#A7F3D0', { emissive: '#6EE7B7', emissiveIntensity: 0.75, roughness: 0.2 }),
      )
      lolli.rotation.x = Math.PI / 2
      lolli.position.set(0.19, 0.2, 0.18)
      armR.add(lolli)
    }

    torsoGroup.add(armR)
    return { armL, armR }
  }
}
