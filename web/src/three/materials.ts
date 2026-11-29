import * as THREE from 'three'

export interface MaterialOptions {
  roughness?: number
  metalness?: number
  emissive?: string
  emissiveIntensity?: number
  transparent?: boolean
  opacity?: number
}

export class ClayMaterialFactory {
  static create(hexOrInt: string | number, opts?: MaterialOptions): THREE.MeshStandardMaterial {
    return new THREE.MeshStandardMaterial({
      color: new THREE.Color(hexOrInt),
      roughness: opts?.roughness ?? 0.5,
      metalness: opts?.metalness ?? 0.04,
      emissive: opts?.emissive ? new THREE.Color(opts.emissive) : new THREE.Color(0x000000),
      emissiveIntensity: opts?.emissiveIntensity ?? 0,
      transparent: Boolean(opts?.transparent),
      opacity: opts?.opacity ?? 1,
    })
  }

  static makeCircleSprite(innerRgba: string, outerRgba: string): THREE.CanvasTexture {
    const canvas = document.createElement('canvas')
    canvas.width = 64
    canvas.height = 64
    const ctx = canvas.getContext('2d')!
    const gradient = ctx.createRadialGradient(32, 32, 2, 32, 32, 30)
    gradient.addColorStop(0, innerRgba)
    gradient.addColorStop(0.55, innerRgba)
    gradient.addColorStop(1, outerRgba)
    ctx.fillStyle = gradient
    ctx.fillRect(0, 0, 64, 64)
    const tex = new THREE.CanvasTexture(canvas)
    tex.needsUpdate = true
    return tex
  }

  static makeSkyTexture(topHex: string, bottomHex: string): THREE.CanvasTexture {
    const canvas = document.createElement('canvas')
    canvas.width = 16
    canvas.height = 256
    const ctx = canvas.getContext('2d')!
    const grad = ctx.createLinearGradient(0, 0, 0, 256)
    grad.addColorStop(0, topHex)
    grad.addColorStop(0.7, bottomHex)
    grad.addColorStop(1, bottomHex)
    ctx.fillStyle = grad
    ctx.fillRect(0, 0, 16, 256)
    const tex = new THREE.CanvasTexture(canvas)
    tex.colorSpace = THREE.SRGBColorSpace
    return tex
  }

  static makeStarGeometry(outerR: number, innerR: number, depth: number): THREE.ExtrudeGeometry {
    const shape = new THREE.Shape()
    const pts = 5
    for (let i = 0; i < pts * 2; i += 1) {
      const r = i % 2 === 0 ? outerR : innerR
      const a = (i * Math.PI) / pts - Math.PI / 2
      const x = Math.cos(a) * r
      const y = -Math.sin(a) * r
      if (i === 0) shape.moveTo(x, y)
      else shape.lineTo(x, y)
    }
    shape.closePath()
    const geo = new THREE.ExtrudeGeometry(shape, {
      depth,
      bevelEnabled: true,
      bevelThickness: depth * 0.35,
      bevelSize: depth * 0.28,
      bevelSegments: 3,
    })
    geo.center()
    return geo
  }
}
