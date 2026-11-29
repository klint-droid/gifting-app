import * as THREE from 'three'
import { ClayMaterialFactory } from './materials'

export class SnowfallSystem {
  private readonly count = 240
  private readonly velocities: { vy: number; drift: number }[] = []
  private readonly points: THREE.Points
  private readonly material: THREE.PointsMaterial

  constructor(scene: THREE.Scene) {
    const pos = new Float32Array(this.count * 3)
    for (let i = 0; i < this.count; i += 1) {
      pos[i * 3] = (Math.random() - 0.5) * 14
      pos[i * 3 + 1] = Math.random() * 8
      pos[i * 3 + 2] = (Math.random() - 0.5) * 12
      this.velocities.push({ vy: 0.55 + Math.random() * 0.65, drift: Math.random() * Math.PI * 2 })
    }
    const geo = new THREE.BufferGeometry()
    geo.setAttribute('position', new THREE.BufferAttribute(pos, 3))
    this.material = new THREE.PointsMaterial({
      size: 0.13,
      map: ClayMaterialFactory.makeCircleSprite('rgba(255,255,255,0.95)', 'rgba(255,255,255,0)'),
      transparent: true,
      opacity: 0.88,
      depthWrite: false,
    })
    this.points = new THREE.Points(geo, this.material)
    scene.add(this.points)
  }

  setIntensity(intensity: number): void {
    this.points.visible = intensity > 0.02
    this.material.opacity = Math.min(0.92, 0.25 + intensity * 0.72)
  }

  update(dt: number, elapsed: number): void {
    if (!this.points.visible) return
    const posAttr = this.points.geometry.attributes.position as THREE.BufferAttribute
    const arr = posAttr.array as Float32Array
    for (let i = 0; i < this.count; i += 1) {
      const v = this.velocities[i]
      arr[i * 3 + 1] -= v.vy * dt
      arr[i * 3] += Math.sin(elapsed * 0.8 + v.drift) * dt * 0.24
      if (arr[i * 3 + 1] < -0.2) arr[i * 3 + 1] = 7.6
    }
    posAttr.needsUpdate = true
  }
}

export class SparkleSystem {
  private readonly count = 48
  private readonly points: THREE.Points
  private readonly material: THREE.PointsMaterial

  constructor(scene: THREE.Scene) {
    const pos = new Float32Array(this.count * 3)
    for (let i = 0; i < this.count; i += 1) {
      const a = Math.random() * Math.PI * 2
      const r = 0.6 + Math.random() * 3.4
      pos[i * 3] = Math.cos(a) * r
      pos[i * 3 + 1] = 0.2 + Math.random() * 3.2
      pos[i * 3 + 2] = Math.sin(a) * r
    }
    const geo = new THREE.BufferGeometry()
    geo.setAttribute('position', new THREE.BufferAttribute(pos, 3))
    this.material = new THREE.PointsMaterial({
      size: 0.17,
      map: ClayMaterialFactory.makeCircleSprite('rgba(253,224,71,0.95)', 'rgba(251,191,36,0)'),
      transparent: true,
      opacity: 0.8,
      depthWrite: false,
      blending: THREE.AdditiveBlending,
    })
    this.points = new THREE.Points(geo, this.material)
    scene.add(this.points)
  }

  update(dt: number, elapsed: number): void {
    const attr = this.points.geometry.attributes.position as THREE.BufferAttribute
    const arr = attr.array as Float32Array
    for (let i = 0; i < this.count; i += 1) {
      arr[i * 3 + 1] += dt * 0.28
      if (arr[i * 3 + 1] > 3.6) arr[i * 3 + 1] = 0.15
    }
    attr.needsUpdate = true
    this.material.opacity = 0.52 + Math.sin(elapsed * 3.2) * 0.25
  }
}

export class ConfettiBurstSystem {
  private readonly fxGroup = new THREE.Group()
  private readonly burstGeo = new THREE.SphereGeometry(0.052, 8, 8)
  private readonly particles: { mesh: THREE.Mesh; vx: number; vy: number; vz: number; life: number }[] = []

  constructor(scene: THREE.Scene) {
    scene.add(this.fxGroup)
  }

  spawn(origin: THREE.Vector3): void {
    const palette = ['#EF4444', '#FACC15', '#10B981', '#38BDF8', '#EC4899']
    for (let i = 0; i < 28; i += 1) {
      const col = palette[i % palette.length]
      const mesh = new THREE.Mesh(
        this.burstGeo,
        ClayMaterialFactory.create(col, { emissive: col, emissiveIntensity: 0.35, roughness: 0.25 }),
      )
      mesh.position.copy(origin)
      const ang = Math.random() * Math.PI * 2
      const spd = 1.2 + Math.random() * 2.2
      this.fxGroup.add(mesh)
      this.particles.push({
        mesh,
        vx: Math.cos(ang) * spd,
        vy: 2.6 + Math.random() * 2.4,
        vz: Math.sin(ang) * spd,
        life: 1.35,
      })
    }
  }

  update(dt: number): void {
    for (let i = this.particles.length - 1; i >= 0; i -= 1) {
      const p = this.particles[i]
      p.life -= dt
      if (p.life <= 0) {
        this.fxGroup.remove(p.mesh)
        this.particles.splice(i, 1)
        continue
      }
      p.vy -= 6.8 * dt
      p.mesh.position.x += p.vx * dt
      p.mesh.position.y += p.vy * dt
      p.mesh.position.z += p.vz * dt
      p.mesh.scale.setScalar(Math.max(0.01, p.life))
    }
  }
}
